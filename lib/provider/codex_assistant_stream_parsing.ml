(* Assistant stream parsing: 1:1 semantic transcription of
   upstream utils/stream-parser (lib, stream_text,
   inline_hidden_tag, citation, tagged_line_parser,
   proposed_plan, assistant_text, utf8_stream) at 52baeae.
   Copy-style reuse: Codex_encoding_utilities UTF-8 decode is
   executed for char walks and whitespace trimming; no
   ocaml_opencode_lib link; sqrequest engine unchanged behind
   these parsers. Embedded upstream constants (tag literals,
   panic and error wording) copied 1:1. Transcription only:
   no network/login/dialogue verification. *)

module U = Codex_encoding_utilities

(* ================================================================== *)
(* stream_text.rs: chunk + parser trait shape                         *)
(* ================================================================== *)

type 'a stream_text_chunk = {
  visible_text : string;
  extracted : 'a list;
}

let stream_text_chunk_default = { visible_text = ""; extracted = [] }

let stream_text_chunk_is_empty chunk =
  chunk.visible_text = "" && chunk.extracted = []

(* StreamTextParser trait as a record of closures over parser
   state; push_str feeds one chunk, finish flushes at
   end-of-stream (or end-of-item). *)
type 'a stream_text_parser = {
  push_str : string -> 'a stream_text_chunk;
  finish : unit -> 'a stream_text_chunk;
}

(* Literal substring search (str::find), byte offsets. *)
let find_substring haystack needle =
  let hn = String.length haystack and nn = String.length needle in
  if nn = 0 then Some 0
  else begin
    let rec go i =
      if i + nn > hn then None
      else if String.sub haystack i nn = needle then Some i
      else go (i + 1)
    in
    go 0
  end

let starts_with_at s offset prefix =
  let n = String.length s and m = String.length prefix in
  offset + m <= n && String.sub s offset m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  m <= n && String.sub s (n - m) m = suffix

(* is_char_boundary over a valid UTF-8 needle: a boundary byte
   is not a continuation byte (0x80..0xBF). *)
let is_char_boundary s i =
  i = 0 || i = String.length s
  || (i > 0 && i < String.length s
      && (Char.code s.[i] land 0xc0) <> 0x80)

(* longest_suffix_prefix_len: longest proper prefix of needle
   that is a suffix of s, at a needle char boundary. *)
let longest_suffix_prefix_len s needle =
  let max_k = min (String.length s) (String.length needle - 1) in
  let rec go k =
    if k < 1 then 0
    else if
      is_char_boundary needle k
      && ends_with s (String.sub needle 0 k)
    then k
    else go (k - 1)
  in
  go max_k

(* ================================================================== *)
(* inline_hidden_tag.rs: generic hidden inline tags                   *)
(* ================================================================== *)

type 'a extracted_inline_tag = { tag : 'a; content : string }

type 'a inline_tag_spec = {
  spec_tag : 'a;
  open_delimiter : string;
  close_delimiter : string;
}

type 'a active_inline_tag = {
  active_tag : 'a;
  active_close : string;
  mutable active_content : string;
}

type 'a inline_hidden_tag_parser = {
  specs : 'a inline_tag_spec list;
  mutable pending : string;
  mutable active : 'a active_inline_tag option;
}

(* Constructor assertions carry upstream panic wording. *)
let inline_hidden_tag_parser_new specs =
  if specs = [] then
    invalid_arg "InlineHiddenTagParser requires at least one tag spec";
  List.iter
    (fun spec ->
      if spec.open_delimiter = "" then
        invalid_arg
          "InlineHiddenTagParser requires non-empty open delimiters";
      if spec.close_delimiter = "" then
        invalid_arg
          "InlineHiddenTagParser requires non-empty close delimiters")
    specs;
  { specs; pending = ""; active = None }

(* find_next_open: earliest open; ties broken by longest open,
   then lowest spec index. Returns (pos, spec_index). *)
let inline_find_next_open parser pending =
  let best = ref None in
  List.iteri
    (fun idx spec ->
      match find_substring pending spec.open_delimiter with
      | None -> ()
      | Some pos ->
          let len = String.length spec.open_delimiter in
          let better =
            match !best with
            | None -> true
            | Some (bpos, blen, bidx) ->
                pos < bpos
                || (pos = bpos && (len > blen || (len = blen && idx < bidx)))
          in
          if better then best := Some (pos, len, idx))
    parser.specs;
  match !best with None -> None | Some (pos, _, idx) -> Some (pos, idx)

let inline_max_open_prefix_suffix_len parser pending =
  List.fold_left
    (fun acc spec ->
      max acc (longest_suffix_prefix_len pending spec.open_delimiter))
    0 parser.specs

(* Matching is literal and non-nested. While a tag is active
   only its close delimiter is sought; a suffix that could
   still grow into the close (or an open) is held in pending. *)
let inline_push_str parser chunk =
  parser.pending <- parser.pending ^ chunk;
  let visible = Buffer.create 64 in
  let extracted = ref [] in
  let consumed = ref 0 in
  let pending_from () =
    String.sub parser.pending !consumed
      (String.length parser.pending - !consumed)
  in
  let rec loop () =
    let pending = pending_from () in
    match parser.active with
    | Some active -> begin
        match find_substring pending active.active_close with
        | Some close_idx ->
            parser.active <- None;
            active.active_content <-
              active.active_content ^ String.sub pending 0 close_idx;
            extracted :=
              { tag = active.active_tag; content = active.active_content }
              :: !extracted;
            consumed :=
              !consumed + close_idx + String.length active.active_close;
            loop ()
        | None ->
            let keep =
              longest_suffix_prefix_len pending active.active_close
            in
            let take = max 0 (String.length pending - keep) in
            if take > 0 then begin
              active.active_content <-
                active.active_content ^ String.sub pending 0 take;
              consumed := !consumed + take
            end
      end
    | None -> begin
        match inline_find_next_open parser pending with
        | Some (open_idx, spec_idx) ->
            if open_idx > 0 then
              Buffer.add_string visible (String.sub pending 0 open_idx);
            let spec = List.nth parser.specs spec_idx in
            consumed :=
              !consumed + open_idx + String.length spec.open_delimiter;
            parser.active <-
              Some
                {
                  active_tag = spec.spec_tag;
                  active_close = spec.close_delimiter;
                  active_content = "";
                };
            loop ()
        | None ->
            let keep = inline_max_open_prefix_suffix_len parser pending in
            let take = max 0 (String.length pending - keep) in
            if take > 0 then
              Buffer.add_string visible (String.sub pending 0 take);
            consumed := !consumed + take
      end
  in
  loop ();
  (* Compact once per chunk rather than shifting the tail after
     every delimiter. *)
  parser.pending <-
    String.sub parser.pending !consumed
      (String.length parser.pending - !consumed);
  { visible_text = Buffer.contents visible; extracted = List.rev !extracted }

(* EOF auto-closes an open tag: buffered content (including
   pending) is extracted; otherwise pending is visible. *)
let inline_finish parser =
  match parser.active with
  | Some active ->
      parser.active <- None;
      if parser.pending <> "" then begin
        active.active_content <- active.active_content ^ parser.pending;
        parser.pending <- ""
      end;
      {
        visible_text = "";
        extracted =
          [ { tag = active.active_tag; content = active.active_content } ];
      }
  | None ->
      let visible_text = parser.pending in
      parser.pending <- "";
      { visible_text; extracted = [] }

let inline_hidden_tag_stream_parser parser =
  {
    push_str = inline_push_str parser;
    finish = (fun () -> inline_finish parser);
  }

(* ================================================================== *)
(* citation.rs: <oai-mem-citation> wrapper                            *)
(* ================================================================== *)

type citation_tag = Citation

let citation_open = "<oai-mem-citation>"
let citation_close = "</oai-mem-citation>"

type citation_stream_parser = {
  citation_inner : citation_tag inline_hidden_tag_parser;
}

let citation_stream_parser_new () =
  {
    citation_inner =
      inline_hidden_tag_parser_new
        [
          {
            spec_tag = Citation;
            open_delimiter = citation_open;
            close_delimiter = citation_close;
          };
        ];
  }

let citation_chunk_map chunk =
  {
    visible_text = chunk.visible_text;
    extracted = List.map (fun tag -> tag.content) chunk.extracted;
  }

let citation_push_str parser chunk =
  citation_chunk_map (inline_push_str parser.citation_inner chunk)

let citation_finish parser =
  citation_chunk_map (inline_finish parser.citation_inner)

let citation_stream_text_parser parser =
  {
    push_str = citation_push_str parser;
    finish = (fun () -> citation_finish parser);
  }

(* strip_citations: complete-string form, same semantics
   (literal, non-nested, auto-close at EOF). *)
let strip_citations text =
  let parser = citation_stream_parser_new () in
  let out = citation_push_str parser text in
  let tail = citation_finish parser in
  (out.visible_text ^ tail.visible_text, out.extracted @ tail.extracted)

(* ================================================================== *)
(* tagged_line_parser.rs: line-alone tag blocks                       *)
(* ================================================================== *)

(* char::is_whitespace (Unicode White_Space property). *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let trim_start s =
  let n = String.length s in
  let rec go i =
    if i >= n then ""
    else
      match U.utf8_decode_at s i with
      | Some cp, used when is_unicode_whitespace cp -> go (i + used)
      | _ -> String.sub s i (n - i)
  in
  go 0

let trim_end s =
  let n = String.length s in
  let rec last_non_ws i keep =
    if i >= n then keep
    else
      match U.utf8_decode_at s i with
      | Some cp, used ->
          last_non_ws (i + used) (if is_unicode_whitespace cp then keep else i + used)
      | None, used -> last_non_ws (i + max 1 used) (i + max 1 used)
  in
  String.sub s 0 (last_non_ws 0 0)

let trim s = trim_end (trim_start s)

type 'a line_tag_spec = {
  line_open : string;
  line_close : string;
  line_tag : 'a;
}

type 'a tagged_line_segment =
  | Normal of string
  | Tag_start of 'a
  | Tag_delta of 'a * string
  | Tag_end of 'a

type 'a tagged_line_parser = {
  line_specs : 'a line_tag_spec list;
  mutable active_line_tag : 'a option;
  mutable detect_tag : bool;
  mutable line_buffer : string;
}

let tagged_line_parser_new specs =
  { line_specs = specs; active_line_tag = None; detect_tag = true; line_buffer = "" }

(* push_segment: empty Normal/TagDelta dropped; adjacent
   same-kind text segments merge. *)
let push_segment segments segment =
  match segment with
  | Normal delta ->
      if delta = "" then segments
      else begin
        match List.rev segments with
        | Normal existing :: rest_rev ->
            List.rev (Normal (existing ^ delta) :: rest_rev)
        | _ -> segments @ [ Normal delta ]
      end
  | Tag_delta (tag, delta) ->
      if delta = "" then segments
      else begin
        match List.rev segments with
        | Tag_delta (existing_tag, existing) :: rest_rev
          when existing_tag = tag ->
            List.rev (Tag_delta (tag, existing ^ delta) :: rest_rev)
        | _ -> segments @ [ Tag_delta (tag, delta) ]
      end
  | Tag_start tag -> segments @ [ Tag_start tag ]
  | Tag_end tag -> segments @ [ Tag_end tag ]

let tagged_push_text parser segments text =
  match parser.active_line_tag with
  | Some tag -> push_segment segments (Tag_delta (tag, text))
  | None -> push_segment segments (Normal text)

let tagged_match_open parser slug =
  match List.find_opt (fun spec -> spec.line_open = slug) parser.line_specs with
  | Some spec -> Some spec.line_tag
  | None -> None

let tagged_match_close parser slug =
  match List.find_opt (fun spec -> spec.line_close = slug) parser.line_specs with
  | Some spec -> Some spec.line_tag
  | None -> None

let tagged_is_tag_prefix parser slug =
  let slug = trim_end slug in
  List.exists
    (fun spec ->
      starts_with_at spec.line_open 0 slug
      || starts_with_at spec.line_close 0 slug)
    parser.line_specs

let strip_suffix_newline line =
  if ends_with line "\n" then String.sub line 0 (String.length line - 1)
  else line

(* finish_line: a line whose trimmed slug is exactly an open
   (while inactive) or the active close becomes a tag
   boundary; anything else is text. detect_tag re-arms. *)
let tagged_finish_line parser segments =
  let line = parser.line_buffer in
  parser.line_buffer <- "";
  let slug = trim (strip_suffix_newline line) in
  match tagged_match_open parser slug with
  | Some tag when parser.active_line_tag = None ->
      parser.active_line_tag <- Some tag;
      parser.detect_tag <- true;
      push_segment segments (Tag_start tag)
  | _ -> begin
      match tagged_match_close parser slug with
      | Some tag when parser.active_line_tag = Some tag ->
          parser.active_line_tag <- None;
          parser.detect_tag <- true;
          push_segment segments (Tag_end tag)
      | _ ->
          parser.detect_tag <- true;
          tagged_push_text parser segments line
    end

(* parse: char walk. While detect_tag, buffer the line until
   it can be disproved as a tag (slug non-empty and not a tag
   prefix) or the newline decides it; otherwise accumulate a
   run flushed at each newline, re-arming detection. *)
let tagged_parse parser delta =
  let segments = ref [] in
  let run = Buffer.create 64 in
  let flush_run () =
    if Buffer.length run > 0 then begin
      segments := tagged_push_text parser !segments (Buffer.contents run);
      Buffer.clear run
    end
  in
  let n = String.length delta in
  let rec go i =
    if i < n then begin
      let used =
        match U.utf8_decode_at delta i with
        | Some _, used -> used
        | None, used -> max 1 used
      in
      let ch = String.sub delta i used in
      if parser.detect_tag then begin
        flush_run ();
        parser.line_buffer <- parser.line_buffer ^ ch;
        if ch = "\n" then segments := tagged_finish_line parser !segments
        else begin
          let slug = trim_start parser.line_buffer in
          if slug = "" || tagged_is_tag_prefix parser slug then ()
          else begin
            let buffered = parser.line_buffer in
            parser.line_buffer <- "";
            parser.detect_tag <- false;
            segments := tagged_push_text parser !segments buffered
          end
        end
      end
      else begin
        Buffer.add_string run ch;
        if ch = "\n" then begin
          flush_run ();
          parser.detect_tag <- true
        end
      end;
      go (i + used)
    end
  in
  go 0;
  flush_run ();
  !segments

(* finish: a buffered partial line is judged as a tag line
   (open only while inactive, close only for the active tag)
   else emitted as text; a still-active tag auto-closes. *)
let tagged_finish parser =
  let segments = ref [] in
  if parser.line_buffer <> "" then begin
    let buffered = parser.line_buffer in
    parser.line_buffer <- "";
    let slug = trim (strip_suffix_newline buffered) in
    match tagged_match_open parser slug with
    | Some tag when parser.active_line_tag = None ->
        segments := push_segment !segments (Tag_start tag);
        parser.active_line_tag <- Some tag
    | _ -> begin
        match tagged_match_close parser slug with
        | Some tag when parser.active_line_tag = Some tag ->
            segments := push_segment !segments (Tag_end tag);
            parser.active_line_tag <- None
        | _ -> segments := tagged_push_text parser !segments buffered
      end
  end;
  (match parser.active_line_tag with
   | Some tag ->
       parser.active_line_tag <- None;
       segments := push_segment !segments (Tag_end tag)
   | None -> ());
  parser.detect_tag <- true;
  !segments

(* ================================================================== *)
(* proposed_plan.rs: <proposed_plan> blocks                           *)
(* ================================================================== *)

let proposed_plan_open_tag = "<proposed_plan>"
let proposed_plan_close_tag = "</proposed_plan>"

type plan_tag = Proposed_plan

type proposed_plan_segment =
  | Plan_normal of string
  | Proposed_plan_start
  | Proposed_plan_delta of string
  | Proposed_plan_end

type proposed_plan_parser = {
  plan_inner : plan_tag tagged_line_parser;
}

let proposed_plan_parser_new () =
  {
    plan_inner =
      tagged_line_parser_new
        [
          {
            line_open = proposed_plan_open_tag;
            line_close = proposed_plan_close_tag;
            line_tag = Proposed_plan;
          };
        ];
  }

(* map_segments: Normal text is both visible and extracted
   (ordering fidelity); plan deltas are extracted only. *)
let plan_map_segments segments =
  let visible = Buffer.create 64 in
  let extracted =
    List.map
      (fun segment ->
        match segment with
        | Normal text ->
            Buffer.add_string visible text;
            Plan_normal text
        | Tag_start Proposed_plan -> Proposed_plan_start
        | Tag_delta (Proposed_plan, text) -> Proposed_plan_delta text
        | Tag_end Proposed_plan -> Proposed_plan_end)
      segments
  in
  { visible_text = Buffer.contents visible; extracted }

let plan_push_str parser chunk =
  plan_map_segments (tagged_parse parser.plan_inner chunk)

let plan_finish parser = plan_map_segments (tagged_finish parser.plan_inner)

let proposed_plan_stream_text_parser parser =
  {
    push_str = plan_push_str parser;
    finish = (fun () -> plan_finish parser);
  }

let strip_proposed_plan_blocks text =
  let parser = proposed_plan_parser_new () in
  (plan_push_str parser text).visible_text
  ^ (plan_finish parser).visible_text

(* extract_proposed_plan_text: last block wins (a new start
   clears accumulated text); None when no block was seen. *)
let extract_proposed_plan_text text =
  let parser = proposed_plan_parser_new () in
  let plan_text = Buffer.create 64 in
  let saw_plan_block = ref false in
  let segments =
    (plan_push_str parser text).extracted @ (plan_finish parser).extracted
  in
  List.iter
    (fun segment ->
      match segment with
      | Proposed_plan_start ->
          saw_plan_block := true;
          Buffer.clear plan_text
      | Proposed_plan_delta delta -> Buffer.add_string plan_text delta
      | Proposed_plan_end | Plan_normal _ -> ())
    segments;
  if !saw_plan_block then Some (Buffer.contents plan_text) else None

(* ================================================================== *)
(* assistant_text.rs: citations + optional plan in one pass           *)
(* ================================================================== *)

type assistant_text_chunk = {
  assistant_visible_text : string;
  citations : string list;
  plan_segments : proposed_plan_segment list;
}

let assistant_text_chunk_default =
  { assistant_visible_text = ""; citations = []; plan_segments = [] }

let assistant_text_chunk_is_empty chunk =
  chunk.assistant_visible_text = "" && chunk.citations = []
  && chunk.plan_segments = []

type assistant_text_stream_parser = {
  plan_mode : bool;
  assistant_citations : citation_stream_parser;
  assistant_plan : proposed_plan_parser;
}

let assistant_text_stream_parser_new plan_mode =
  {
    plan_mode;
    assistant_citations = citation_stream_parser_new ();
    assistant_plan = proposed_plan_parser_new ();
  }

let assistant_parse_visible_text parser visible_text =
  if not parser.plan_mode then
    { assistant_text_chunk_default with assistant_visible_text = visible_text }
  else begin
    let plan_chunk = plan_push_str parser.assistant_plan visible_text in
    {
      assistant_visible_text = plan_chunk.visible_text;
      citations = [];
      plan_segments = plan_chunk.extracted;
    }
  end

(* Citations strip first; the plan parser sees only visible
   text, so a citation inside a plan block is extracted as a
   citation and removed from the delta. *)
let assistant_push_str parser chunk =
  let citation_chunk = citation_push_str parser.assistant_citations chunk in
  let out = assistant_parse_visible_text parser citation_chunk.visible_text in
  { out with citations = citation_chunk.extracted }

let assistant_finish parser =
  let citation_chunk = citation_finish parser.assistant_citations in
  let out = assistant_parse_visible_text parser citation_chunk.visible_text in
  let out =
    if parser.plan_mode then begin
      let tail = plan_finish parser.assistant_plan in
      if stream_text_chunk_is_empty tail then out
      else
        {
          out with
          assistant_visible_text = out.assistant_visible_text ^ tail.visible_text;
          plan_segments = out.plan_segments @ tail.extracted;
        }
    end
    else out
  in
  { out with citations = citation_chunk.extracted }

(* ================================================================== *)
(* utf8_stream.rs: raw-byte wrapper with rollback                     *)
(* ================================================================== *)

type utf8_stream_parser_error =
  | Invalid_utf8 of { valid_up_to : int; error_len : int }
  | Incomplete_utf8_at_eof

(* Display wording verbatim. *)
let utf8_stream_parser_error_display = function
  | Invalid_utf8 { valid_up_to; error_len } ->
      Printf.sprintf
        "invalid UTF-8 in streamed bytes at offset %d (error length %d)"
        valid_up_to error_len
  | Incomplete_utf8_at_eof ->
      "incomplete UTF-8 code point at end of stream"

(* std::str::from_utf8 verdict: valid, invalid with
   valid_up_to/error_len (error_len counts the bytes of the
   malformed unit up to the first offending byte), or
   incomplete with valid_up_to at the partial code point. *)
type utf8_validation =
  | Utf8_valid
  | Utf8_invalid of { valid_up_to : int; error_len : int }
  | Utf8_incomplete of { valid_up_to : int }

let validate_utf8 s =
  let n = String.length s in
  let byte i = Char.code s.[i] in
  let rec go i =
    if i >= n then Utf8_valid
    else begin
      let b0 = byte i in
      if b0 < 0x80 then go (i + 1)
      else begin
        (* (sequence length, second-byte range) per lead byte;
           ranges exclude overlongs, surrogates, > U+10FFFF. *)
        let shape =
          if b0 >= 0xc2 && b0 <= 0xdf then Some (2, 0x80, 0xbf)
          else if b0 = 0xe0 then Some (3, 0xa0, 0xbf)
          else if (b0 >= 0xe1 && b0 <= 0xec) || b0 = 0xee || b0 = 0xef
          then Some (3, 0x80, 0xbf)
          else if b0 = 0xed then Some (3, 0x80, 0x9f)
          else if b0 = 0xf0 then Some (4, 0x90, 0xbf)
          else if b0 >= 0xf1 && b0 <= 0xf3 then Some (4, 0x80, 0xbf)
          else if b0 = 0xf4 then Some (4, 0x80, 0x8f)
          else None
        in
        match shape with
        | None -> Utf8_invalid { valid_up_to = i; error_len = 1 }
        | Some (len, lo, hi) ->
            let rec check k =
              if k = len then go (i + len)
              else if i + k >= n then Utf8_incomplete { valid_up_to = i }
              else begin
                let b = byte (i + k) in
                let ok =
                  if k = 1 then b >= lo && b <= hi
                  else b >= 0x80 && b <= 0xbf
                in
                if ok then check (k + 1)
                else Utf8_invalid { valid_up_to = i; error_len = k }
              end
            in
            check 1
      end
    end
  in
  go 0

type 'a utf8_stream_parser = {
  utf8_inner : 'a stream_text_parser;
  mutable pending_utf8 : string;
}

let utf8_stream_parser_new inner = { utf8_inner = inner; pending_utf8 = "" }

(* push_bytes: invalid UTF-8 rolls back the entire pushed
   chunk (pending restored to its pre-push length) so the
   inner parser never sees a partial prefix; a trailing
   partial code point stays buffered while the valid prefix
   is forwarded. *)
let utf8_push_bytes parser chunk =
  let old_len = String.length parser.pending_utf8 in
  parser.pending_utf8 <- parser.pending_utf8 ^ chunk;
  match validate_utf8 parser.pending_utf8 with
  | Utf8_valid ->
      let out = parser.utf8_inner.push_str parser.pending_utf8 in
      parser.pending_utf8 <- "";
      Ok out
  | Utf8_invalid { valid_up_to; error_len } ->
      parser.pending_utf8 <- String.sub parser.pending_utf8 0 old_len;
      Error (Invalid_utf8 { valid_up_to; error_len })
  | Utf8_incomplete { valid_up_to } ->
      if valid_up_to = 0 then Ok stream_text_chunk_default
      else begin
        let text = String.sub parser.pending_utf8 0 valid_up_to in
        let out = parser.utf8_inner.push_str text in
        parser.pending_utf8 <-
          String.sub parser.pending_utf8 valid_up_to
            (String.length parser.pending_utf8 - valid_up_to);
        Ok out
      end

(* finish: buffered bytes must decode (incomplete code point
   at EOF is its own error); flushed text merges ahead of the
   inner finish tail. *)
let utf8_finish parser =
  let buffered_verdict =
    if parser.pending_utf8 = "" then Ok ()
    else begin
      match validate_utf8 parser.pending_utf8 with
      | Utf8_valid -> Ok ()
      | Utf8_invalid { valid_up_to; error_len } ->
          Error (Invalid_utf8 { valid_up_to; error_len })
      | Utf8_incomplete _ -> Error Incomplete_utf8_at_eof
    end
  in
  match buffered_verdict with
  | Error e -> Error e
  | Ok () ->
      let out =
        if parser.pending_utf8 = "" then stream_text_chunk_default
        else begin
          let out = parser.utf8_inner.push_str parser.pending_utf8 in
          parser.pending_utf8 <- "";
          out
        end
      in
      let tail = parser.utf8_inner.finish () in
      Ok
        {
          visible_text = out.visible_text ^ tail.visible_text;
          extracted = out.extracted @ tail.extracted;
        }

(* into_inner: buffered partial code point is rejected;
   into_inner_lossy drops it without validating. *)
let utf8_into_inner parser =
  if parser.pending_utf8 = "" then Ok parser.utf8_inner
  else begin
    match validate_utf8 parser.pending_utf8 with
    | Utf8_valid -> Ok parser.utf8_inner
    | Utf8_invalid { valid_up_to; error_len } ->
        Error (Invalid_utf8 { valid_up_to; error_len })
    | Utf8_incomplete _ -> Error Incomplete_utf8_at_eof
  end

let utf8_into_inner_lossy parser = parser.utf8_inner

(* ================================================================== *)
(* Precision checks (registered, not executed this round)             *)
(* ================================================================== *)

let assistant_stream_parsing_checks =
  [
    ( "citation streams across boundaries",
      strip_citations "a<oai-mem-citation>one</oai-mem-citation>b"
      = ("ab", [ "one" ]) );
    ( "citation auto-closes at eof",
      strip_citations "x<oai-mem-citation>y" = ("x", [ "y" ]) );
    ( "citation non-nested",
      strip_citations
        "a<oai-mem-citation>x<oai-mem-citation>y</oai-mem-citation>z</oai-mem-citation>b"
      = ("az</oai-mem-citation>b", [ "x<oai-mem-citation>y" ]) );
    ( "partial open tag preserved at eof",
      strip_citations "hello <oai-mem-" = ("hello <oai-mem-", []) );
    ( "plan strip",
      strip_proposed_plan_blocks
        "before\n<proposed_plan>\n- step\n</proposed_plan>\nafter"
      = "before\nafter" );
    ( "plan extract",
      extract_proposed_plan_text
        "before\n<proposed_plan>\n- step\n</proposed_plan>\nafter"
      = Some "- step\n" );
    ( "plan non-tag line preserved",
      strip_proposed_plan_blocks "  <proposed_plan> extra\n"
      = "  <proposed_plan> extra\n" );
    ( "utf8 invalid verdict",
      validate_utf8 "ok\xff"
      = Utf8_invalid { valid_up_to = 2; error_len = 1 } );
    ( "utf8 incomplete verdict",
      validate_utf8 "\xe2\x82" = Utf8_incomplete { valid_up_to = 0 } );
    ( "utf8 surrogate rejected",
      validate_utf8 "\xed\xa0\x80"
      = Utf8_invalid { valid_up_to = 0; error_len = 1 } );
    ( "utf8 error display",
      utf8_stream_parser_error_display Incomplete_utf8_at_eof
      = "incomplete UTF-8 code point at end of stream" );
  ]

let assistant_stream_parsing_checks_pass =
  List.for_all snd assistant_stream_parsing_checks
