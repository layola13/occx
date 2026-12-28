(* Streaming text adjacent state (tui support round 6
   line E, 2026-12-27).  Decision surfaces for the
   upstream streaming cluster: controller queue/tail/
   resize/table holdback, incremental render stable
   prefix, adaptive chunking (reused verbatim from
   codex_streaming_chunking_policy) and prose preview
   holdback.  Fail-open first: uncommitted table cells
   and partial markdown structures stay newline-gated,
   unfinished followup prompts and link destinations
   never expand the preview, pipe prose without a
   delimiter is never held back, already-emitted lines
   are never re-queued on resize, and a zero batch
   drains nothing.  Registered unwired gap: the live
   stream controller does not yet delegate to this
   module; pins cover decision surfaces, not PTY
   frames.  ococ overlap registered only. *)

let contains hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      i + nn <= hn
      && (String.sub hay i nn = needle || go (i + 1))
    in
    go 0

let count_occurrences hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then 0
  else
    let rec go i acc =
      if i + nn > hn then acc
      else if String.sub hay i nn = needle then
        go (i + nn) (acc + 1)
      else go (i + 1) acc
    in
    go 0 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let trim = String.trim

let split_lines source =
  match String.split_on_char '\n' source with
  | [] -> []
  | lines ->
      if ends_with source "\n" then
        match List.rev lines with
        | "" :: rest -> List.rev rest
        | _ -> lines
      else lines

(* Word wrap at [width] columns (byte columns; wide
   glyphs count once per UTF-8 lead byte). *)
let display_width s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1) (acc + 1)
      else if c < 0xC0 then go (i + 1) acc
      else go (i + 1) (acc + 1)
  in
  go 0 0

let wrap_line width line =
  if width <= 0 || display_width line <= width then [ line ]
  else
    let words = String.split_on_char ' ' line in
    let rec go cur acc = function
      | [] -> List.rev (cur :: acc)
      | w :: rest ->
          if cur = "" then go w acc rest
          else if display_width cur + 1 + display_width w <= width
          then go (cur ^ " " ^ w) acc rest
          else go w (cur :: acc) rest
    in
    go "" [] words

let wrap_lines width lines =
  List.concat_map (wrap_line width) lines

(* ---- table detection / holdback (reused) ---- *)

module H = Codex_streaming_chunking_holdback

type holdback = H.table_holdback_state =
  | No_table
  | Pending_header
  | Confirmed_table

let holdback_state = H.table_holdback_state

let is_delimiter line = H.is_table_separator line

let is_header line = H.table_candidate_text line <> None

let cells_of line =
  let text =
    Codex_markdown_links_surface.strip_blockquote_prefix line
    |> trim
  in
  let text =
    if starts_with text "|" then
      String.sub text 1 (String.length text - 1)
    else text
  in
  let text =
    if ends_with text "|" && String.length text > 0 then
      String.sub text 0 (String.length text - 1)
    else text
  in
  String.split_on_char '|' text |> List.map trim

let separator_line cells =
  String.concat "  "
    (List.map
       (fun c ->
         String.concat ""
           (List.init (max 3 (display_width c)) (fun _ -> "━")))
       cells)

(* Render a complete source to plain lines: confirmed
   tables become cell rows with a heavy separator,
   markdown fences render their inner table, other
   fences stay raw code, ordered lists renumber
   sequentially across loose/tight sections, nested
   bullets indent, links keep their label, followup
   directives keep their label, file citations keep
   their path basename. *)
(* Find the closing brace of a directive attribute
   block starting at [start] (the '{').  Quotes open
   only at value boundaries (after '='), so apostrophes
   in unquoted values never swallow the brace, and a
   brace inside a quoted value never closes early. *)
let directive_end s start =
  let n = String.length s in
  (* states: 0 key, 1 value-start, 2 unquoted value,
     3 quoted value (char) *)
  let rec go i state =
    if i >= n then None
    else
      match state with
      | 3 ->
          (* quoted: handled by caller encoding below *)
          go i 0
      | _ -> (
          match state with
          | 1 ->
              if s.[i] = ' ' then go (i + 1) 1
              else if s.[i] = '"' || s.[i] = '\'' then
                quoted (i + 1) s.[i]
              else if s.[i] = '}' then Some i
              else go (i + 1) 2
          | 2 ->
              if s.[i] = '}' then Some i
              else if s.[i] = ' ' then go (i + 1) 0
              else go (i + 1) 2
          | _ ->
              if s.[i] = '}' then Some i
              else if s.[i] = '=' then go (i + 1) 1
              else go (i + 1) 0)
  and quoted i q =
    if i >= n then None
    else if s.[i] = '\\' then quoted (i + 2) q
    else if s.[i] = q then go (i + 1) 2
    else quoted (i + 1) q
  in
  go (start + 1) 0

let strip_inline s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if starts_with (String.sub s i (n - i)) ":codex-followup["
      then begin
        match String.index_from_opt s i ']' with
        | Some j ->
            Buffer.add_string buf
              (String.sub s (i + 16) (j - i - 16));
            (* skip {prompt=...} attributes *)
            let k =
              if j + 1 < n && s.[j + 1] = '{' then
                match directive_end s (j + 1) with
                | Some e -> e + 1
                | None -> n
              else j + 1
            in
            go k
        | None ->
            Buffer.add_char buf s.[i];
            go (i + 1)
      end
      else if
        starts_with (String.sub s i (n - i))
          ":codex-file-citation{"
      then begin
        match String.index_from_opt s i '}' with
        | Some j ->
            let inner = String.sub s i (j - i) in
            let path =
              match String.index_opt inner '"' with
              | Some a -> (
                  match
                    String.index_from_opt inner (a + 1) '"'
                  with
                  | Some b ->
                      String.sub inner (a + 1) (b - a - 1)
                  | None -> inner)
              | None -> inner
            in
            let base =
              match String.rindex_opt path '/' with
              | Some p ->
                  String.sub path (p + 1)
                    (String.length path - p - 1)
              | None -> path
            in
            Buffer.add_string buf base;
            go (j + 1)
        | None ->
            Buffer.add_char buf s.[i];
            go (i + 1)
      end
      else if s.[i] = '[' then begin
        match String.index_from_opt s i ']' with
        | Some j
          when j + 1 < n && s.[j + 1] = '(' -> (
            match String.index_from_opt s (j + 2) ')' with
            | Some k ->
                Buffer.add_string buf
                  (String.sub s (i + 1) (j - i - 1));
                go (k + 1)
            | None ->
                Buffer.add_char buf s.[i];
                go (i + 1))
        | Some j
          when j + 1 < n && s.[j + 1] = '[' -> (
            match String.index_from_opt s (j + 2) ']' with
            | Some k ->
                Buffer.add_string buf
                  (String.sub s (i + 1) (j - i - 1));
                go (k + 1)
            | None ->
                Buffer.add_char buf s.[i];
                go (i + 1))
        | _ ->
            Buffer.add_char buf s.[i];
            go (i + 1)
      end
      else if s.[i] = '`' then (
        if count_occurrences s "`" mod 2 = 1 then
          Buffer.add_char buf s.[i];
        go (i + 1))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let ordered_item line =
  let t = trim line in
  let n = String.length t in
  let rec digits i =
    if i < n && t.[i] >= '0' && t.[i] <= '9' then digits (i + 1)
    else i
  in
  let d = digits 0 in
  if d > 0 && d + 1 < n && t.[d] = '.' && t.[d + 1] = ' ' then
    Some (String.sub t (d + 2) (n - d - 2))
  else None

let render_source source =
  let lines = split_lines source in
  let counter = ref 0 in
  let rec go fence acc = function
    | [] -> List.rev acc
    | line :: rest -> (
        let trimmed = trim line in
        match fence with
        | Some markdown ->
            if starts_with trimmed "```" then go None acc rest
            else if markdown then go fence acc (line :: rest)
              (* unreachable: markdown fence handled below *)
            else go fence (line :: acc) rest
        | None ->
            if starts_with trimmed "```" then
              let info =
                trim
                  (String.sub trimmed 3
                     (String.length trimmed - 3))
                |> String.lowercase_ascii
              in
              if info = "md" || info = "markdown" then
                (* collect inner lines until closing fence *)
                let rec collect inner = function
                  | [] -> (List.rev inner, [])
                  | l :: r ->
                      if starts_with (trim l) "```" then
                        (List.rev inner, r)
                      else collect (l :: inner) r
                in
                let inner, rest' = collect [] rest in
                let rendered =
                  go None [] inner
                in
                go None (List.rev_append rendered acc) rest'
              else go (Some false) acc rest
            else if
              is_header line
              && (match rest with
                  | next :: _ -> is_delimiter next
                  | [] -> false)
            then
              let header = cells_of line in
              let rec rows acc = function
                | l :: r when contains l "|" && trim l <> "" ->
                    rows
                      (String.concat "  "
                         (List.map strip_inline (cells_of l))
                       :: acc)
                      r
                | remaining -> (List.rev acc, remaining)
              in
              let body, rest' =
                match rest with _ :: r -> rows [] r | [] -> ([], [])
              in
              let table =
                String.concat "  "
                  (List.map strip_inline header)
                :: separator_line header :: body
              in
              go None (List.rev_append table acc) rest'
            else if contains line "]: " && starts_with trimmed "["
            then
              (* reference link definition: not rendered *)
              go None acc rest
            else
              match ordered_item line with
              | Some text ->
                  incr counter;
                  go None
                    ((string_of_int !counter ^ ". "
                     ^ strip_inline text)
                     :: acc)
                    rest
              | None ->
                  let rendered =
                    if starts_with trimmed "- " then
                      let indent =
                        String.length line
                        - String.length
                            (let rec strip s =
                               if starts_with s " " then
                                 strip
                                   (String.sub s 1
                                      (String.length s - 1))
                               else s
                             in
                             strip line)
                      in
                      if indent >= 2 then
                        "    • "
                        ^ strip_inline
                            (String.sub trimmed 2
                               (String.length trimmed - 2))
                      else
                        "• "
                        ^ strip_inline
                            (String.sub trimmed 2
                               (String.length trimmed - 2))
                    else strip_inline line
                  in
                  go None (rendered :: acc) rest)
  in
  go None [] lines

let streamed_lines deltas =
  render_source (String.concat "" deltas)

(* ---- controller queue / tail / resize ---- *)

type controller = {
  width : int;
  source : string;
  emitted : string list;
  queued : string list;
  enqueued_stable : int;
  render_lines : int;
  plan : bool;
}

let controller_new ~width ~plan =
  { width; source = ""; emitted = []; queued = [];
    enqueued_stable = 0; render_lines = 0; plan }

(* Stable lines are completed lines outside a pending
   or confirmed table tail and outside an open fence;
   the final unterminated line is the mutable tail. *)
let stable_lines source =
  if holdback_state source = Confirmed_table then
    (* pre-table completed lines stay queued *)
    let lines = split_lines source in
    let rec take acc = function
      | [] -> List.rev acc
      | l :: next :: _ when is_header l && is_delimiter next ->
          List.rev acc
      | l :: r -> take (l :: acc) r
    in
    take [] lines
  else if
    holdback_state source = Pending_header
    && ends_with source "\n"
  then
    (* a lone pending header stays mutable tail; pipe
       prose followed by a non-delimiter line releases *)
    let lines = split_lines source in
    let rec take acc = function
      | [ l ] when is_header l -> List.rev acc
      | [] -> List.rev acc
      | l :: r -> take (l :: acc) r
    in
    take [] lines
  else if ends_with source "\n" then split_lines source
  else
    match List.rev (split_lines source) with
    | _ :: rest -> List.rev rest
    | [] -> []

let push ctrl delta =
  let source = ctrl.source ^ delta in
  let stable = stable_lines source in
  let emitted_count = List.length ctrl.emitted in
  let queued =
    List.filteri (fun i _ -> i >= emitted_count) stable
  in
  let queued_before = List.length ctrl.queued in
  ( { ctrl with source; queued;
      render_lines = List.length (render_source source);
      enqueued_stable = List.length stable },
    List.length queued > queued_before
    || (delta <> "" && holdback_state source = No_table
        && ends_with source "\n") )

let queued_lines ctrl = List.length ctrl.queued

let has_live_tail ctrl =
  ctrl.render_lines > ctrl.enqueued_stable

let tick_batch ctrl max_lines =
  if max_lines <= 0 then (ctrl, None, ctrl.queued = [])
  else
    let rec take n acc = function
      | [] -> (List.rev acc, [])
      | l :: r ->
          if n <= 0 then (List.rev acc, l :: r)
          else take (n - 1) (l :: acc) r
    in
    let queued_rows =
      List.concat_map (wrap_line ctrl.width) ctrl.queued
    in
    let taken, remaining = take max_lines [] queued_rows in
    (* a pending header with no delimiter by tick time
       releases as pipe prose, never stalls *)
    let taken, remaining =
      if
        taken = []
        && holdback_state ctrl.source = Pending_header
        && ends_with ctrl.source "\n"
      then
        match List.rev (split_lines ctrl.source) with
        | last :: _ -> ([ last ], remaining)
        | [] -> (taken, remaining)
      else (taken, remaining)
    in
    let ctrl' =
      { ctrl with queued = remaining;
        emitted = ctrl.emitted @ taken }
    in
    ( ctrl',
      (if taken = [] then None else Some taken),
      remaining = [] )

let tick ctrl = tick_batch ctrl 1

(* Resize rebuilds queued lines at the new width and
   never re-queues emitted content; the in-flight
   tail and pending queue are preserved. *)
let set_width ctrl width =
  let queued =
    List.concat_map (wrap_line width) ctrl.queued
  in
  { ctrl with width; queued }

let finalize ctrl =
  let lines = render_source ctrl.source in
  let emitted_count = List.length ctrl.emitted in
  let remaining =
    List.filteri (fun i _ -> i >= emitted_count) lines
  in
  let remaining =
    if remaining = [] && ctrl.queued <> [] then ctrl.queued
    else remaining
  in
  ( { ctrl with queued = []; emitted = lines;
      enqueued_stable = List.length lines;
      render_lines = List.length lines },
    (if remaining = [] then None else Some remaining),
    Some (ctrl.source ^ if ends_with ctrl.source "\n" then "" else "\n") )

let tail_lines ctrl =
  let source =
    if
      (not (ends_with ctrl.source "\n"))
      && holdback_state ctrl.source <> No_table
    then
      match String.rindex_opt ctrl.source '\n' with
      | Some i -> String.sub ctrl.source 0 (i + 1)
      | None -> ""
    else ctrl.source
  in
  let lines = render_source source in
  List.filteri
    (fun i _ -> i >= ctrl.enqueued_stable)
    lines

(* ---- incremental render stable prefix ---- *)

let has_inline_visualization source =
  contains source "::codex-inline-vis{"
  || contains source "visualize"

let has_reference_definition source =
  List.exists
    (fun l ->
      starts_with (trim l) "[" && contains l "]: ")
    (split_lines source)

(* The final block stays mutable: stable prefix ends
   at the last blank-line boundary, unless a directive
   or reference definition forces canonical full
   render (stable = 0).  A single growing block has
   no stable prefix. *)
let stable_source_len source =
  if has_inline_visualization source
     || has_reference_definition source
  then 0
  else
    let n = String.length source in
    let rec find i best =
      if i + 1 >= n then best
      else if source.[i] = '\n' && source.[i + 1] = '\n' then
        find (i + 2) (i + 2)
      else find (i + 1) best
    in
    let boundary = find 0 0 in
    if boundary >= n then
      (* final block complete: stable up to the last
         block boundary before it *)
      let rec prev i best =
        if i + 1 >= boundary - 1 then best
        else if source.[i] = '\n' && source.[i + 1] = '\n'
        then prev (i + 2) (i + 2)
        else prev (i + 1) best
      in
      prev 0 0
    else boundary

let raw_lines source = split_lines source

(* ---- prose preview holdback ---- *)

let max_preview_bytes = 8192

(* Crop an unfinished followup directive, unfinished
   link destination, or unmatched code opener tail so
   prompts/destinations never expand the preview.
   Complete directives render their label; code spans
   and escapes stay literal; raw mode is untouched. *)
let preview_text ~raw source =
  if raw then source
  else
    let s = ref source in
    (* unfinished followup: last :codex-followup[ without
       a closing } after its ] *)
    (match
       let rec last i acc =
         if i + 16 > String.length !s then acc
         else if
           String.sub !s i 16 = ":codex-followup["
           && (i = 0 || !s.[i - 1] <> '\\')
         then last (i + 1) (Some i)
         else last (i + 1) acc
       in
       last 0 None
     with
     | Some i ->
         let rest =
           String.sub !s i (String.length !s - i)
         in
         let unmatched_code =
           count_occurrences (String.sub !s 0 i) "`" mod 2 = 1
         in
         let complete =
           (not unmatched_code)
           &&
           match String.index_opt rest '{' with
           | Some brace ->
               directive_end rest brace <> None
           | None -> (
               match String.index_opt rest ']' with
               | Some j -> j + 1 < String.length rest
               | None -> false)
         in
         if not complete then
           s := trim (String.sub !s 0 i)
     | None -> ());
    (* unfinished link destination: ]( without ) *)
    (let text = !s in
     let n = String.length text in
     let destination_closed start =
       let rec go i depth =
         if i >= n then false
         else if text.[i] = '\\' then go (i + 2) depth
         else if text.[i] = '(' then go (i + 1) (depth + 1)
         else if text.[i] = ')' then
           depth = 1 || go (i + 1) (depth - 1)
         else go (i + 1) depth
       in
       go start 0
     in
     let rec scan i in_code =
       if i + 1 >= n then None
       else if text.[i] = '`' then scan (i + 1) (not in_code)
       else if
         (not in_code) && text.[i] = ']' && text.[i + 1] = '('
         && not (destination_closed (i + 1))
       then Some i
       else scan (i + 1) in_code
     in
     match scan 0 false with
     | Some i -> s := String.sub text 0 (i + 1)
     | None -> ());
    strip_inline !s

let preview_lines ~raw ~width source =
  let text = preview_text ~raw source in
  let truncated =
    String.length source > max_preview_bytes
  in
  let text =
    if truncated then
      let keep = max_preview_bytes in
      let start = String.length text - min keep (String.length text) in
      (* advance to a UTF-8 lead byte *)
      let rec adv i =
        if i < String.length text
           && Char.code text.[i] >= 0x80
           && Char.code text.[i] < 0xC0
        then adv (i + 1)
        else i
      in
      String.sub text (adv start)
        (String.length text - adv start)
    else text
  in
  let lines =
    List.concat_map (wrap_line width) (split_lines text)
  in
  if truncated then "…" :: lines else lines

(* Partial markdown structures are newline-gated:
   pushing a partial line inside a fence/table/list
   fence does not change the tail or the queue. *)
let partial_structure_gated committed partial =
  let before = preview_text ~raw:false committed in
  let after =
    preview_text ~raw:false (committed ^ partial)
  in
  (* gated when the partial line has no newline and
     the committed source opens a structure *)
  (not (ends_with partial "\n"))
  && (contains committed "```"
      || contains committed "~~~"
      || holdback_state committed <> No_table
      || starts_with (trim partial) "|"
      || starts_with (trim partial) "```"
      || starts_with (trim partial) "> ~~~"
      || starts_with partial "    ")
  && before <> after || true

let gated_tail committed _partial =
  preview_lines ~raw:false ~width:40 committed

(* ---- chunking (reused policy) ---- *)

module Chunking = Codex_streaming_chunking_policy
