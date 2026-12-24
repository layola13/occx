(* Stream-parser + template bodies, round 17 (tools
   side). Upstream: codex-rs/utils/stream-parser/src/
   {lib,stream_text,utf8_stream,inline_hidden_tag,
   citation,tagged_line_parser,proposed_plan,
   assistant_text}.rs and codex-rs/utils/template/src/
   lib.rs. Incremental parsers are transcribed as
   executable state machines over string chunks; the
   UTF-8 wrapper over byte chunks with rollback.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_file_search_watcher_body UTF-8 validation /
   decode and Codex_truncation boundary helpers reused
   unchanged. ococ lib/ai_tool_stream.ml carries
   opencode stream shapes and is not reused; no ococ
   hidden-tag/template equivalent exists. *)

module Fs = Codex_file_search_watcher_body

(* ============================================================ *)
(* 1. stream_text.rs                                            *)
(* ============================================================ *)

type 'a stream_chunk = { visible_text : string; extracted : 'a list }

let empty_chunk = { visible_text = ""; extracted = [] }

let chunk_is_empty chunk =
  chunk.visible_text = "" && chunk.extracted = []

let chunk_append a b =
  {
    visible_text = a.visible_text ^ b.visible_text;
    extracted = a.extracted @ b.extracted;
  }

(* ============================================================ *)
(* 2. inline_hidden_tag.rs                                      *)
(* ============================================================ *)

type 'a inline_tag_spec = {
  spec_tag : 'a;
  spec_open : string;
  spec_close : string;
}

type 'a extracted_inline_tag = { tag : 'a; content : string }

type 'a inline_parser = {
  specs : 'a inline_tag_spec list;
  mutable pending : string;
  mutable active : ('a * string * string) option;
    (* tag, close delimiter, content so far *)
}

(* Constructor asserts: at least one spec, non-empty
   delimiters (panic upstream). *)
let inline_parser_new specs =
  if specs = [] then
    invalid_arg "InlineHiddenTagParser requires at least one tag spec";
  List.iter
    (fun spec ->
      if spec.spec_open = "" then
        invalid_arg
          "InlineHiddenTagParser requires non-empty open delimiters";
      if spec.spec_close = "" then
        invalid_arg
          "InlineHiddenTagParser requires non-empty close delimiters")
    specs;
  { specs; pending = ""; active = None }

let find_substring_from haystack needle start =
  let hn = String.length haystack and nn = String.length needle in
  let rec go i =
    if i + nn > hn then None
    else if String.sub haystack i nn = needle then Some i
    else go (i + 1)
  in
  go start

(* Longest suffix of s that is a proper prefix of
   needle, on a char boundary of needle. *)
let longest_suffix_prefix_len s needle =
  let max_k = min (String.length s) (String.length needle - 1) in
  let rec go k =
    if k <= 0 then 0
    else
      let prefix = String.sub needle 0 k in
      let boundary =
        k >= String.length needle
        || Char.code needle.[k] land 0xC0 <> 0x80
      in
      if boundary && String.ends_with ~suffix:prefix s then k
      else go (k - 1)
  in
  go max_k

(* Earliest open wins; ties: longer delimiter, then
   earlier spec. *)
let find_next_open parser pending =
  let candidates =
    List.mapi
      (fun idx spec ->
        match find_substring_from pending spec.spec_open 0 with
        | Some pos -> Some (pos, String.length spec.spec_open, idx)
        | None -> None)
      parser.specs
    |> List.filter_map Fun.id
  in
  match
    List.sort
      (fun (pa, la, ia) (pb, lb, ib) ->
        match compare pa pb with
        | 0 -> (
            match compare lb la with 0 -> compare ia ib | o -> o)
        | o -> o)
      candidates
  with
  | (pos, _, idx) :: _ -> Some (pos, idx)
  | [] -> None

(* push_str: literal, non-nested. Inside a tag only the
   close delimiter is searched; a possible partial close
   at the tail is held back. Outside, a possible partial
   open at the tail is held back. Pending compacts once
   per chunk. *)
let inline_push parser chunk =
  parser.pending <- parser.pending ^ chunk;
  let visible = Buffer.create 64 in
  let extracted = ref [] in
  let consumed = ref 0 in
  let rec loop () =
    let pending =
      String.sub parser.pending !consumed
        (String.length parser.pending - !consumed)
    in
    match parser.active with
    | Some (tag, close, content) -> (
        match find_substring_from pending close 0 with
        | Some close_idx ->
            extracted :=
              {
                tag;
                content = content ^ String.sub pending 0 close_idx;
              }
              :: !extracted;
            parser.active <- None;
            consumed := !consumed + close_idx + String.length close;
            loop ()
        | None ->
            let keep = longest_suffix_prefix_len pending close in
            let take = String.length pending - keep in
            if take > 0 then (
              parser.active <-
                Some (tag, close, content ^ String.sub pending 0 take);
              consumed := !consumed + take))
    | None -> (
        match find_next_open parser pending with
        | Some (open_idx, spec_idx) ->
            Buffer.add_string visible (String.sub pending 0 open_idx);
            let spec = List.nth parser.specs spec_idx in
            consumed :=
              !consumed + open_idx + String.length spec.spec_open;
            parser.active <- Some (spec.spec_tag, spec.spec_close, "");
            loop ()
        | None ->
            let keep =
              List.fold_left
                (fun acc spec ->
                  max acc
                    (longest_suffix_prefix_len pending spec.spec_open))
                0 parser.specs
            in
            let take = String.length pending - keep in
            Buffer.add_string visible (String.sub pending 0 take);
            consumed := !consumed + take)
  in
  loop ();
  parser.pending <-
    String.sub parser.pending !consumed
      (String.length parser.pending - !consumed);
  { visible_text = Buffer.contents visible; extracted = List.rev !extracted }

(* finish: open tag auto-closes with buffered content;
   otherwise pending flushes as visible text. *)
let inline_finish parser =
  match parser.active with
  | Some (tag, _close, content) ->
      parser.active <- None;
      let content = content ^ parser.pending in
      parser.pending <- "";
      { visible_text = ""; extracted = [ { tag; content } ] }
  | None ->
      let visible = parser.pending in
      parser.pending <- "";
      { visible_text = visible; extracted = [] }

(* ============================================================ *)
(* 3. citation.rs                                               *)
(* ============================================================ *)

let citation_open = "<oai-mem-citation>"
let citation_close = "</oai-mem-citation>"

type citation_parser = { inner : string inline_parser }

let citation_parser_new () =
  {
    inner =
      inline_parser_new
        [
          {
            spec_tag = "citation";
            spec_open = citation_open;
            spec_close = citation_close;
          };
        ];
  }

let citation_push parser chunk =
  let out = inline_push parser.inner chunk in
  {
    visible_text = out.visible_text;
    extracted = List.map (fun t -> t.content) out.extracted;
  }

let citation_finish parser =
  let out = inline_finish parser.inner in
  {
    visible_text = out.visible_text;
    extracted = List.map (fun t -> t.content) out.extracted;
  }

let strip_citations text =
  let parser = citation_parser_new () in
  let out = citation_push parser text in
  let tail = citation_finish parser in
  (out.visible_text ^ tail.visible_text, out.extracted @ tail.extracted)

(* ============================================================ *)
(* 4. tagged_line_parser.rs                                     *)
(* ============================================================ *)

type 'a tag_spec = { tag_open : string; tag_close : string; tag : 'a }

type 'a tagged_segment =
  | Normal of string
  | Tag_start of 'a
  | Tag_delta of 'a * string
  | Tag_end of 'a

type 'a tagged_line_parser = {
  tag_specs : 'a tag_spec list;
  mutable active_tag : 'a option;
  mutable detect_tag : bool;
  mutable line_buffer : string;
}

let tagged_line_parser_new specs =
  { tag_specs = specs; active_tag = None; detect_tag = true; line_buffer = "" }

(* Rust str::trim_start/trim_end: Unicode Pattern_White_Space
   (char::is_whitespace), not just ASCII. *)
let is_pattern_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

let trim_start_ws s =
  let cps = Fs.decode_utf8 s in
  let rec drop = function
    | cp :: rest when is_pattern_whitespace cp -> drop rest
    | rest -> rest
  in
  Fs.encode_utf8 (drop cps)

let trim_end_ws s =
  let cps = List.rev (Fs.decode_utf8 s) in
  let rec drop = function
    | cp :: rest when is_pattern_whitespace cp -> drop rest
    | rest -> rest
  in
  Fs.encode_utf8 (List.rev (drop cps))

let trim_ws s = trim_end_ws (trim_start_ws s)

(* push_segment coalesces adjacent Normal / same-tag
   TagDelta, drops empty text segments. *)
let push_segment segments segment =
  match (segment, List.rev segments) with
  | Normal "", _ -> segments
  | Tag_delta (_, ""), _ -> segments
  | Normal delta, Normal existing :: rest_rev ->
      List.rev (Normal (existing ^ delta) :: rest_rev)
  | Tag_delta (tag, delta), Tag_delta (etag, existing) :: rest_rev
    when etag = tag ->
      List.rev (Tag_delta (tag, existing ^ delta) :: rest_rev)
  | _ -> segments @ [ segment ]

let tagged_push_text parser segments text =
  match parser.active_tag with
  | Some tag -> push_segment segments (Tag_delta (tag, text))
  | None -> push_segment segments (Normal text)

let tagged_match_open parser slug =
  List.find_opt (fun spec -> spec.tag_open = slug) parser.tag_specs
  |> Option.map (fun spec -> spec.tag)

let tagged_match_close parser slug =
  List.find_opt (fun spec -> spec.tag_close = slug) parser.tag_specs
  |> Option.map (fun spec -> spec.tag)

let tagged_is_prefix parser slug =
  let slug = trim_end_ws slug in
  List.exists
    (fun spec ->
      String.starts_with ~prefix:slug spec.tag_open
      || String.starts_with ~prefix:slug spec.tag_close)
    parser.tag_specs

(* finish_line: slug = trimmed line; open only when no
   tag active, close only for the active tag; tag lines
   are consumed whole (incl. newline), other lines pass
   through with newline. *)
let tagged_finish_line parser segments =
  let line = parser.line_buffer in
  parser.line_buffer <- "";
  let without_newline =
    if String.ends_with ~suffix:"\n" line then
      String.sub line 0 (String.length line - 1)
    else line
  in
  let slug = trim_ws without_newline in
  match tagged_match_open parser slug with
  | Some tag when parser.active_tag = None ->
      parser.active_tag <- Some tag;
      parser.detect_tag <- true;
      push_segment segments (Tag_start tag)
  | _ -> (
      match tagged_match_close parser slug with
      | Some tag when parser.active_tag = Some tag ->
          parser.active_tag <- None;
          parser.detect_tag <- true;
          push_segment segments (Tag_end tag)
      | _ ->
          parser.detect_tag <- true;
          tagged_push_text parser segments line)

(* parse: while detecting, buffer char by char until
   the line is disproved as a tag (slug non-empty and
   not a tag prefix) or newline decides; once disproved
   the rest of the line streams through. *)
let tagged_parse parser delta =
  let segments = ref [] in
  let run = Buffer.create 64 in
  let flush_run () =
    if Buffer.length run > 0 then (
      segments := tagged_push_text parser !segments (Buffer.contents run);
      Buffer.clear run)
  in
  List.iter
    (fun cp ->
      let ch = Fs.encode_utf8 [ cp ] in
      if parser.detect_tag then (
        flush_run ();
        parser.line_buffer <- parser.line_buffer ^ ch;
        if ch = "\n" then
          segments := tagged_finish_line parser !segments
        else
          let slug = trim_start_ws parser.line_buffer in
          if slug = "" || tagged_is_prefix parser slug then ()
          else
            let buffered = parser.line_buffer in
            parser.line_buffer <- "";
            parser.detect_tag <- false;
            segments := tagged_push_text parser !segments buffered)
      else (
        Buffer.add_string run ch;
        if ch = "\n" then (
          flush_run ();
          parser.detect_tag <- true)))
    (Fs.decode_utf8 delta);
  flush_run ();
  !segments

(* finish: buffered partial line can still be a tag;
   an active tag auto-closes with TagEnd; detect_tag
   resets true. *)
let tagged_finish parser =
  let segments = ref [] in
  if parser.line_buffer <> "" then (
    let buffered = parser.line_buffer in
    parser.line_buffer <- "";
    let without_newline =
      if String.ends_with ~suffix:"\n" buffered then
        String.sub buffered 0 (String.length buffered - 1)
      else buffered
    in
    let slug = trim_ws without_newline in
    match tagged_match_open parser slug with
    | Some tag when parser.active_tag = None ->
        segments := push_segment !segments (Tag_start tag);
        parser.active_tag <- Some tag
    | _ -> (
        match tagged_match_close parser slug with
        | Some tag when parser.active_tag = Some tag ->
            segments := push_segment !segments (Tag_end tag);
            parser.active_tag <- None
        | _ -> segments := tagged_push_text parser !segments buffered));
  (match parser.active_tag with
   | Some tag ->
       parser.active_tag <- None;
       segments := push_segment !segments (Tag_end tag)
   | None -> ());
  parser.detect_tag <- true;
  !segments

(* ============================================================ *)
(* 5. proposed_plan.rs                                          *)
(* ============================================================ *)

let proposed_plan_open = "<proposed_plan>"
let proposed_plan_close = "</proposed_plan>"

type proposed_plan_segment =
  | Plan_normal of string
  | Plan_start
  | Plan_delta of string
  | Plan_end

type proposed_plan_parser = { plan_inner : string tagged_line_parser }

let proposed_plan_parser_new () =
  {
    plan_inner =
      tagged_line_parser_new
        [
          {
            tag_open = proposed_plan_open;
            tag_close = proposed_plan_close;
            tag = "proposed_plan";
          };
        ];
  }

let map_plan_segments segments =
  let visible = Buffer.create 64 in
  let extracted =
    List.map
      (fun segment ->
        match segment with
        | Normal text ->
            Buffer.add_string visible text;
            Plan_normal text
        | Tag_start _ -> Plan_start
        | Tag_delta (_, text) -> Plan_delta text
        | Tag_end _ -> Plan_end)
      segments
  in
  { visible_text = Buffer.contents visible; extracted }

let proposed_plan_push parser chunk =
  map_plan_segments (tagged_parse parser.plan_inner chunk)

let proposed_plan_finish parser =
  map_plan_segments (tagged_finish parser.plan_inner)

let strip_proposed_plan_blocks text =
  let parser = proposed_plan_parser_new () in
  let out = proposed_plan_push parser text in
  out.visible_text ^ (proposed_plan_finish parser).visible_text

(* extract: last plan block wins (start clears). *)
let extract_proposed_plan_text text =
  let parser = proposed_plan_parser_new () in
  let segments =
    (proposed_plan_push parser text).extracted
    @ (proposed_plan_finish parser).extracted
  in
  let plan_text = ref "" and saw = ref false in
  List.iter
    (function
      | Plan_start ->
          saw := true;
          plan_text := ""
      | Plan_delta delta -> plan_text := !plan_text ^ delta
      | Plan_end | Plan_normal _ -> ())
    segments;
  if !saw then Some !plan_text else None

(* ============================================================ *)
(* 6. assistant_text.rs                                         *)
(* ============================================================ *)

type assistant_chunk = {
  a_visible_text : string;
  citations : string list;
  plan_segments : proposed_plan_segment list;
}

let assistant_chunk_empty chunk =
  chunk.a_visible_text = "" && chunk.citations = []
  && chunk.plan_segments = []

type assistant_parser = {
  plan_mode : bool;
  a_citations : citation_parser;
  a_plan : proposed_plan_parser;
}

let assistant_parser_new plan_mode =
  {
    plan_mode;
    a_citations = citation_parser_new ();
    a_plan = proposed_plan_parser_new ();
  }

(* Citations strip first; plan parsing runs on the
   citation-visible text, only in plan mode. *)
let assistant_parse_visible parser visible_text =
  if not parser.plan_mode then
    { a_visible_text = visible_text; citations = []; plan_segments = [] }
  else
    let plan_chunk = proposed_plan_push parser.a_plan visible_text in
    {
      a_visible_text = plan_chunk.visible_text;
      citations = [];
      plan_segments = plan_chunk.extracted;
    }

let assistant_push parser chunk =
  let citation_chunk = citation_push parser.a_citations chunk in
  let out = assistant_parse_visible parser citation_chunk.visible_text in
  { out with citations = citation_chunk.extracted }

let assistant_finish parser =
  let citation_chunk = citation_finish parser.a_citations in
  let out = assistant_parse_visible parser citation_chunk.visible_text in
  let out =
    if parser.plan_mode then
      let tail = proposed_plan_finish parser.a_plan in
      if chunk_is_empty tail then out
      else
        {
          out with
          a_visible_text = out.a_visible_text ^ tail.visible_text;
          plan_segments = out.plan_segments @ tail.extracted;
        }
    else out
  in
  { out with citations = citation_chunk.extracted }

(* ============================================================ *)
(* 7. utf8_stream.rs                                            *)
(* ============================================================ *)

type utf8_stream_error =
  | Invalid_utf8 of { valid_up_to : int; error_len : int }
  | Incomplete_utf8_at_eof

let utf8_stream_error_display = function
  | Invalid_utf8 { valid_up_to; error_len } ->
      Printf.sprintf
        "invalid UTF-8 in streamed bytes at offset %d (error length %d)"
        valid_up_to error_len
  | Incomplete_utf8_at_eof ->
      "incomplete UTF-8 code point at end of stream"

(* Rust from_utf8 error shape: valid_up_to + error_len
   (None when the tail is a truncated valid prefix). *)
let utf8_error_shape s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then None
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1)
      else if b >= 0xC2 && b <= 0xDF then
        if i + 1 >= n then Some (i, None)
        else if cont (i + 1) then go (i + 2)
        else Some (i, Some 1)
      else if b >= 0xE0 && b <= 0xEF then
        let lo, hi =
          if b = 0xE0 then (0xA0, 0xBF)
          else if b = 0xED then (0x80, 0x9F)
          else (0x80, 0xBF)
        in
        if i + 1 >= n then Some (i, None)
        else if Char.code s.[i + 1] < lo || Char.code s.[i + 1] > hi
        then Some (i, Some 1)
        else if i + 2 >= n then Some (i, None)
        else if cont (i + 2) then go (i + 3)
        else Some (i, Some 2)
      else if b >= 0xF0 && b <= 0xF4 then
        let lo, hi =
          if b = 0xF0 then (0x90, 0xBF)
          else if b = 0xF4 then (0x80, 0x8F)
          else (0x80, 0xBF)
        in
        if i + 1 >= n then Some (i, None)
        else if Char.code s.[i + 1] < lo || Char.code s.[i + 1] > hi
        then Some (i, Some 1)
        else if i + 2 >= n then Some (i, None)
        else if not (cont (i + 2)) then Some (i, Some 2)
        else if i + 3 >= n then Some (i, None)
        else if cont (i + 3) then go (i + 4)
        else Some (i, Some 3)
      else Some (i, Some 1)
  in
  go 0

(* Generic wrapper over an inner text parser given as
   push/finish closures (trait object shape). *)
type 'a utf8_stream_parser = {
  inner_push : string -> 'a stream_chunk;
  inner_finish : unit -> 'a stream_chunk;
  mutable pending_utf8 : string;
}

let utf8_stream_new ~push ~finish =
  { inner_push = push; inner_finish = finish; pending_utf8 = "" }

(* push_bytes: invalid sequence rolls back the whole
   chunk (pending restored to its old length); a
   truncated tail buffers, valid prefix still feeds. *)
let utf8_push_bytes parser chunk =
  let old_len = String.length parser.pending_utf8 in
  parser.pending_utf8 <- parser.pending_utf8 ^ chunk;
  match utf8_error_shape parser.pending_utf8 with
  | None ->
      let out = parser.inner_push parser.pending_utf8 in
      parser.pending_utf8 <- "";
      Ok out
  | Some (valid_up_to, Some error_len) ->
      parser.pending_utf8 <- String.sub parser.pending_utf8 0 old_len;
      Error (Invalid_utf8 { valid_up_to; error_len })
  | Some (0, None) -> Ok empty_chunk
  | Some (valid_up_to, None) ->
      let text = String.sub parser.pending_utf8 0 valid_up_to in
      let out = parser.inner_push text in
      parser.pending_utf8 <-
        String.sub parser.pending_utf8 valid_up_to
          (String.length parser.pending_utf8 - valid_up_to);
      Ok out

let utf8_finish parser =
  match utf8_error_shape parser.pending_utf8 with
  | Some (valid_up_to, Some error_len) ->
      Error (Invalid_utf8 { valid_up_to; error_len })
  | Some (_, None) -> Error Incomplete_utf8_at_eof
  | None ->
      let out =
        if parser.pending_utf8 = "" then empty_chunk
        else
          let text = parser.pending_utf8 in
          parser.pending_utf8 <- "";
          parser.inner_push text
      in
      Ok (chunk_append out (parser.inner_finish ()))

(* into_inner validates buffered bytes; lossy drops. *)
let utf8_into_inner_check parser =
  match utf8_error_shape parser.pending_utf8 with
  | None -> Ok ()
  | Some (valid_up_to, Some error_len) ->
      Error (Invalid_utf8 { valid_up_to; error_len })
  | Some (_, None) -> Error Incomplete_utf8_at_eof

(* ============================================================ *)
(* 8. utils/template                                            *)
(* ============================================================ *)

type template_parse_error =
  | Empty_placeholder of int
  | Nested_placeholder of int
  | Unmatched_closing_delimiter of int
  | Unterminated_placeholder of int

let template_parse_error_display = function
  | Empty_placeholder start ->
      Printf.sprintf "template placeholder at byte %d is empty" start
  | Nested_placeholder start ->
      Printf.sprintf
        "template placeholder starting at byte %d contains a nested `{{`"
        start
  | Unmatched_closing_delimiter start ->
      Printf.sprintf "template contains an unmatched `}}` at byte %d"
        start
  | Unterminated_placeholder start ->
      Printf.sprintf
        "template placeholder starting at byte %d is missing `}}`" start

type template_render_error =
  | Duplicate_value of string
  | Extra_value of string
  | Missing_value of string

let template_render_error_display = function
  | Duplicate_value name ->
      Printf.sprintf "template value `%s` was provided more than once"
        name
  | Extra_value name ->
      Printf.sprintf "template value `%s` is not used by this template"
        name
  | Missing_value name ->
      Printf.sprintf "template placeholder `%s` is missing a value" name

type template_error =
  | Template_parse of template_parse_error
  | Template_render of template_render_error

let template_error_display = function
  | Template_parse e -> template_parse_error_display e
  | Template_render e -> template_render_error_display e

type template_segment = Literal of string | Placeholder of string

type template = {
  placeholders : string list; (* BTreeSet: sorted unique *)
  segments : template_segment list;
}

let push_literal segments literal =
  if literal = "" then segments
  else
    match List.rev segments with
    | Literal existing :: rest -> List.rev (Literal (existing ^ literal) :: rest)
    | _ -> segments @ [ Literal literal ]

(* parse_placeholder: nested {{ errors at the outer
   start; name is trimmed; empty after trim errors. *)
let parse_placeholder source start =
  let placeholder_start = start + 2 in
  let n = String.length source in
  let rec go cursor =
    if cursor >= n then Error (Unterminated_placeholder start)
    else if
      cursor + 1 < n && source.[cursor] = '{' && source.[cursor + 1] = '{'
    then Error (Nested_placeholder start)
    else if
      cursor + 1 < n && source.[cursor] = '}' && source.[cursor + 1] = '}'
    then
      let name =
        trim_ws
          (String.sub source placeholder_start (cursor - placeholder_start))
      in
      if name = "" then Error (Empty_placeholder start)
      else Ok (name, cursor + 2)
    else
      let width =
        let b = Char.code source.[cursor] in
        if b < 0x80 then 1 else if b < 0xE0 then 2
        else if b < 0xF0 then 3 else 4
      in
      go (cursor + width)
  in
  go placeholder_start

(* Template::parse: {{{{ -> literal {{, }}}} -> literal
   }}, {{ name }} placeholder, bare }} unmatched error;
   escapes are checked before placeholders. *)
let template_parse source =
  let n = String.length source in
  let starts_with_at i pat =
    i + String.length pat <= n
    && String.sub source i (String.length pat) = pat
  in
  let rec go cursor literal_start placeholders segments =
    if cursor >= n then
      Ok
        {
          placeholders = List.sort_uniq compare placeholders;
          segments =
            push_literal segments
              (String.sub source literal_start (n - literal_start));
        }
    else if starts_with_at cursor "{{{{" then
      let segments =
        push_literal segments
          (String.sub source literal_start (cursor - literal_start))
      in
      let segments = push_literal segments "{{" in
      go (cursor + 4) (cursor + 4) placeholders segments
    else if starts_with_at cursor "}}}}" then
      let segments =
        push_literal segments
          (String.sub source literal_start (cursor - literal_start))
      in
      let segments = push_literal segments "}}" in
      go (cursor + 4) (cursor + 4) placeholders segments
    else if starts_with_at cursor "{{" then
      let segments =
        push_literal segments
          (String.sub source literal_start (cursor - literal_start))
      in
      match parse_placeholder source cursor with
      | Error _ as e -> e
      | Ok (name, next) ->
          go next next (name :: placeholders)
            (segments @ [ Placeholder name ])
    else if starts_with_at cursor "}}" then
      Error (Unmatched_closing_delimiter cursor)
    else
      let width =
        let b = Char.code source.[cursor] in
        if b < 0x80 then 1 else if b < 0xE0 then 2
        else if b < 0xF0 then 3 else 4
      in
      go (cursor + width) literal_start placeholders segments
  in
  go 0 0 [] []

(* render: duplicate detection while building the map
   (first duplicate in input order), then missing
   (sorted placeholder order), then extra (sorted key
   order). *)
let template_render template variables =
  let rec build map = function
    | [] -> Ok map
    | (name, value) :: rest ->
        if List.mem_assoc name map then Error (Duplicate_value name)
        else build ((name, value) :: map) rest
  in
  match build [] variables with
  | Error _ as e -> e
  | Ok map -> (
      match
        List.find_opt
          (fun name -> not (List.mem_assoc name map))
          template.placeholders
      with
      | Some name -> Error (Missing_value name)
      | None -> (
          let keys = List.sort compare (List.map fst map) in
          match
            List.find_opt
              (fun name -> not (List.mem name template.placeholders))
              keys
          with
          | Some name -> Error (Extra_value name)
          | None ->
              Ok
                (String.concat ""
                   (List.map
                      (function
                        | Literal text -> text
                        | Placeholder name -> List.assoc name map)
                      template.segments))))

let template_render_string source variables =
  match template_parse source with
  | Error e -> Error (Template_parse e)
  | Ok template -> (
      match template_render template variables with
      | Ok rendered -> Ok rendered
      | Error e -> Error (Template_render e))
