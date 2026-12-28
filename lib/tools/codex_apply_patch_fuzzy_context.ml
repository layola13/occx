(* apply_patch fuzzy/context edges, round 5 (tools side).
   Upstream: apply-patch/src/{seek_sequence,text_file,
   file_update,parser,streaming_parser,lib}.rs,
   similar 2.7.0 unified diff (context_radius grouping).
   The parser/applier itself lives in codex_apply_patch.ml
   (ococ lib/tool_patch.ml shares the envelope; codex
   variant transcribed there). This module pins the edge
   semantics around it: which fuzzy pass matched, EOF
   anchoring, replacement ordering/overlap, line-ending
   preservation matrix, delta exactness, and diff grouping
   thresholds. Pure functions only; no filesystem access. *)

module Patch = Codex_apply_patch

(* ---- seek_sequence pass classification ---- *)

type seek_pass = Seek_exact | Seek_rstrip | Seek_trim | Seek_normalise

let seek_pass_name = function
  | Seek_exact -> "exact"
  | Seek_rstrip -> "rstrip"
  | Seek_trim -> "trim"
  | Seek_normalise -> "normalise"

(* Passes run in strictness order over the WHOLE search
   range: an exact match later in the file beats a fuzzy
   match earlier. Each pass scans from search_start upward
   and returns its first hit. *)
let seek_with_pass lines pattern start eof =
  let lines_arr = Array.of_list lines in
  let pattern_arr = Array.of_list pattern in
  if Array.length pattern_arr = 0 then Some (start, Seek_exact)
  else if Array.length pattern_arr > Array.length lines_arr then None
  else begin
    let search_start =
      if eof then
        max (Array.length lines_arr - Array.length pattern_arr) start
      else start
    in
    let last_start = Array.length lines_arr - Array.length pattern_arr in
    let scan eq =
      let rec go i =
        if i > last_start then None
        else if
          let rec all j =
            j >= Array.length pattern_arr
            || (eq lines_arr.(i + j) pattern_arr.(j) && all (j + 1))
          in
          all 0
        then Some i
        else go (i + 1)
      in
      go search_start
    in
    let passes =
      [
        (Seek_exact, ( = ));
        (Seek_rstrip, fun a b -> Patch.trim_end a = Patch.trim_end b);
        (Seek_trim, fun a b -> Patch.trim a = Patch.trim b);
        (Seek_normalise, fun a b -> Patch.normalise a = Patch.normalise b);
      ]
    in
    let rec try_passes = function
      | [] -> None
      | (pass, eq) :: rest -> (
          match scan eq with
          | Some index -> Some (index, pass)
          | None -> try_passes rest)
    in
    try_passes passes
  end

(* EOF anchoring: with eof=true the search starts at
   max(len-pattern, start), i.e. only the final possible
   position is tried (per pass) unless start is already
   past it, in which case nothing matches. There is no
   fallback to searching from start in current upstream
   (the doc comment's fallback describes older behavior;
   code wins). *)
let eof_search_start ~line_count ~pattern_len ~start =
  max (line_count - pattern_len) start

let eof_can_match ~line_count ~pattern_len ~start =
  pattern_len <= line_count && eof_search_start ~line_count ~pattern_len ~start
  <= line_count - pattern_len

(* Empty pattern is a no-op match at start even when start
   is past EOF; over-long pattern never matches and never
   panics. *)
let seek_empty_pattern start = Some start

(* Unicode normalise table (final pass): dashes U+2010..
   U+2015 + U+2212 -> '-'; single quotes U+2018/19/1A/1B
   -> '\''; double quotes U+201C..1F -> '"'; NBSP and
   U+2002..200A/U+202F/U+205F/U+3000 -> ' '. Trimming
   happens before mapping, so edge NBSPs vanish via trim
   only if Rust trim treats them as whitespace (it does:
   char::is_whitespace). Internal runs are NOT collapsed. *)
let normalise_codepoints =
  [
    (0x2010, '-'); (0x2011, '-'); (0x2012, '-'); (0x2013, '-');
    (0x2014, '-'); (0x2015, '-'); (0x2212, '-');
    (0x2018, '\''); (0x2019, '\''); (0x201A, '\''); (0x201B, '\'');
    (0x201C, '"'); (0x201D, '"'); (0x201E, '"'); (0x201F, '"');
    (0x00A0, ' '); (0x2002, ' '); (0x2003, ' '); (0x2004, ' ');
    (0x2005, ' '); (0x2006, ' '); (0x2007, ' '); (0x2008, ' ');
    (0x2009, ' '); (0x200A, ' '); (0x202F, ' '); (0x205F, ' ');
    (0x3000, ' ');
  ]

(* ---- compute_replacements edges ---- *)

(* Chunk order is significant: line_index only moves
   forward. A change_context seeks from the current
   line_index and advances past the context line; the
   chunk body then seeks from there. Overlapping or
   out-of-order chunks fail with the expected-lines error
   rather than rewinding. *)
let context_not_found_error context path =
  Printf.sprintf "Failed to find context '%s' in %s" context path

let expected_lines_not_found_error path old_lines =
  Printf.sprintf "Failed to find expected lines in %s:\n%s" path
    (String.concat "\n" old_lines)

(* Empty old_lines (pure insertion chunk) appends at EOF
   (original_lines.len()) regardless of change_context
   position or line_index, and does not advance line_index. *)
let insertion_index line_count = line_count

(* Trailing-empty retry: only when the first seek fails AND
   pattern ends with ""; the empty is dropped from pattern
   and from new_slice if present there too. The error
   message still shows the original old_lines including
   the trailing empty. *)
let trailing_empty_retry_applies ~found pattern =
  (not found)
  && (match List.rev pattern with "" :: _ -> true | _ -> false)

(* Context lines inside a chunk are preserved in place:
   replacements are emitted only for the gaps between
   context_line_indices, so original context bytes and
   terminators survive fuzzy matching. A context index at
   or past the (possibly shortened) pattern/new_slice
   stops gap emission entirely (break, not skip). *)
type replacement = { start : int; old_len : int; new_lines : string list }

let gap_replacements ~start_idx ~pattern_len ~new_len ~context_indices
    new_lines =
  let new_arr = Array.of_list new_lines in
  let slice from upto = List.init (upto - from) (fun i -> new_arr.(from + i)) in
  let rec go old_start new_start acc = function
    | [] ->
        let acc =
          if old_start <> pattern_len || new_start <> new_len then
            {
              start = start_idx + old_start;
              old_len = pattern_len - old_start;
              new_lines = slice new_start new_len;
            }
            :: acc
          else acc
        in
        List.rev acc
    | (old_context, new_context) :: rest ->
        if old_context >= pattern_len || new_context >= new_len then
          (* break: trailing gap still emitted below via [] case *)
          go old_start new_start acc []
        else
          let acc =
            if old_start <> old_context || new_start <> new_context then
              {
                start = start_idx + old_start;
                old_len = old_context - old_start;
                new_lines = slice new_start new_context;
              }
              :: acc
            else acc
          in
          go (old_context + 1) (new_context + 1) acc rest
  in
  go 0 0 [] context_indices

(* Replacements are sorted by start index with a stable
   sort before application; equal-start replacements keep
   chunk order (EOF insertions from multiple chunks apply
   in patch order). *)
let sort_replacements replacements =
  List.stable_sort (fun a b -> compare a.start b.start) replacements

(* ---- text_file line-ending matrix ---- *)

(* Preferred ending = first ending in the file; files with
   no ending default to LF. Unchanged lines keep their own
   endings (mixed-ending files stay mixed); inserted lines
   get the preferred ending; after replacements every line
   gains an ending (historical trailing-newline behavior),
   including a previously unterminated last line that an
   insertion moved inward. *)
type line_ending = Patch.line_ending

let preferred_ending endings =
  let rec go = function
    | [] -> Patch.Lf
    | Some ending :: _ -> ending
    | None :: rest -> go rest
  in
  go endings

let ending_text = Patch.line_ending_to_string

(* CR alone is a line ending (old Mac), CRLF is one ending,
   and a trailing CR at EOF terminates the last line rather
   than starting an empty one. *)
let split_ending_at text index =
  let len = String.length text in
  if index >= len then None
  else
    match text.[index] with
    | '\r' ->
        if index + 1 < len && text.[index + 1] = '\n' then Some (Patch.Cr_lf, 2)
        else Some (Patch.Cr, 1)
    | '\n' -> Some (Patch.Lf, 1)
    | _ -> None

(* ---- parser / streaming edges ---- *)

(* ParseError has exactly two shapes. *)
let invalid_patch_error message = Printf.sprintf "invalid patch: %s" message

let invalid_hunk_error ~line_number message =
  Printf.sprintf "invalid hunk at line %d, %s" line_number message

let environment_id_duplicate_error =
  "apply_patch environment_id cannot be specified more than once"

let environment_id_empty_error = "apply_patch environment_id cannot be empty"

let empty_update_hunk_error path =
  Printf.sprintf "Update file hunk for path '%s' is empty" path

let update_hunk_no_lines_error = "Update hunk does not contain any lines"

let unexpected_update_line_error line =
  Printf.sprintf
    "Unexpected line found in update hunk: '%s'. Every line should start \
     with ' ' (context line), '+' (added line), or '-' (removed line)"
    line

(* Streaming parser modes; hunk headers and End Patch are
   recognized on the trimmed line, but Add File contents
   and update lines are taken verbatim (only the leading
   '+'/'-'/' ' marker is stripped). Environment ID is only
   recognized in StartedPatch mode (before any hunk), once,
   non-empty after trim. *)
type streaming_mode =
  | Mode_not_started
  | Mode_started_patch
  | Mode_add_file
  | Mode_delete_file
  | Mode_update_file of int (* hunk header line number *)
  | Mode_ended_patch

let environment_id_recognized mode = mode = Mode_started_patch

(* push_delta buffers partial lines: a delta ending
   mid-line emits nothing for that line until the newline
   (or finish) arrives; line numbers count completed lines
   starting at 1. *)
type delta_split = { complete_lines : string list; buffered_tail : string }

let split_delta ~buffered delta =
  let text = buffered ^ delta in
  let rec go acc start index =
    if index >= String.length text then
      { complete_lines = List.rev acc; buffered_tail = String.sub text start (String.length text - start) }
    else if text.[index] = '\n' then
      go (String.sub text start (index - start) :: acc) (index + 1) (index + 1)
    else go acc start (index + 1)
  in
  go [] 0 0

(* Hunk path accessors: path() is the move destination when
   present, else the source; resolve_path joins the source
   (not destination) against cwd. *)
let hunk_display_path ~source ~move_path =
  match move_path with Some destination -> destination | None -> source

(* ---- delta exactness (lib.rs) ---- *)

(* AppliedPatchDelta.exact is false when any touched path
   could not be snapshotted exactly: unreadable existing
   file, symlink (when not following), or a failed move
   whose destination was already committed. Exactness is
   AND-combined across hunks; changes still record every
   committed file even when exact=false. *)
let combine_exact a b = a && b

type delta_change_kind = Change_add | Change_delete | Change_update | Change_move

(* Summary lines group by kind in A/M/D order with paths in
   application order within each group (summary() in
   codex_apply_patch.ml renders the text). *)
let summary_group_order = [ Change_add; Change_update; Change_delete ]

(* ---- similar unified diff grouping ---- *)

(* context_radius r: change groups merge when the equal run
   between changes is <= 2r; split when > 2r. With the
   default r=1, changes separated by 2 equal lines share a
   hunk, 3 equal lines split. Header range: count 1 omits
   ",1"; count 0 prints the line before (start,0). *)
let groups_merge ~context equal_run = equal_run <= 2 * context

let diff_range start count =
  if count = 1 then Printf.sprintf "%d" (start + 1)
  else if count = 0 then Printf.sprintf "%d,0" start
  else Printf.sprintf "%d,%d" (start + 1) count

let no_newline_marker = "\\ No newline at end of file"

(* unified_diff_from_chunks uses context 1 and
   follow_symlinks=true regardless of apply options. *)
let unified_diff_default_context = 1
let unified_diff_follow_symlinks = true

(* TextDiff::from_lines splits keeping terminators; a final
   line without newline diffs as a distinct line from the
   same text with newline. *)
let diff_line_has_terminator line =
  String.length line > 0 && line.[String.length line - 1] = '\n'
