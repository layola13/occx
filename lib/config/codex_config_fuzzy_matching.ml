(* Case-insensitive subsequence fuzzy matching: the
   utils/fuzzy-match crate body, which earlier config rounds
   only met through picker/filter surfaces in other tracks.

   Upstream correspondence (baseline 52baeae):
   - utils/fuzzy-match/src/lib.rs (177 lines incl. tests):
     fuzzy_match, fold_for_match, and the private fold_char
     (ASCII fast path, nucleo simple case folding for
     non-ASCII, then Rust char::to_lowercase expansion).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): the simple case-fold table is
   Codex_config_mcp.rl_fold (Unicode simple folding carried
   for regex_lite), UTF-8 handling follows
   Codex_config_idna.  ococ has no subsequence matcher with
   this scoring; that is new, transcribed from upstream.
   照抄登记: empty-needle score, prefix bonus and window
   scoring live in code only. *)

module Mcp = Codex_config_mcp

let fuzzy_matching_coverage =
  [ ("fuzzy_match empty needle", "no indices, i32::MAX score");
    ("fuzzy_match subsequence",
     "greedy first-hit scan over folded haystack");
    ("fuzzy_match indices",
     "original char indices, sorted and deduplicated");
    ("fuzzy_match score",
     "window over lowered positions, prefix bonus");
    ("fold_char",
     "ascii lower, nucleo simple fold, lowercase expansion");
    ("fold_for_match", "folded text for exact/prefix compare") ]

(* ---------- UTF-8 scalar codec (valid UTF-8 assumed) ---------- *)

let decode_utf8 text =
  let n = String.length text in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let byte = Char.code text.[i] in
      if byte < 0x80 then go (i + 1) (byte :: acc)
      else if byte land 0xe0 = 0xc0 && i + 1 < n then
        go (i + 2)
          ((((byte land 0x1f) lsl 6)
            lor (Char.code text.[i + 1] land 0x3f))
           :: acc)
      else if byte land 0xf0 = 0xe0 && i + 2 < n then
        go (i + 3)
          ((((byte land 0x0f) lsl 12)
            lor ((Char.code text.[i + 1] land 0x3f) lsl 6)
            lor (Char.code text.[i + 2] land 0x3f))
           :: acc)
      else if byte land 0xf8 = 0xf0 && i + 3 < n then
        go (i + 4)
          ((((byte land 0x07) lsl 18)
            lor ((Char.code text.[i + 1] land 0x3f) lsl 12)
            lor ((Char.code text.[i + 2] land 0x3f) lsl 6)
            lor (Char.code text.[i + 3] land 0x3f))
           :: acc)
      else go (i + 1) (byte :: acc)
  in
  go 0 []

let encode_utf8 codepoints =
  let buf = Buffer.create 64 in
  List.iter
    (fun cp ->
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
      end)
    codepoints;
  Buffer.contents buf

(* ---------- fold_char ---------- *)

(* Rust char::to_lowercase full mappings that expand to more
   than one scalar, for the scalars that can reach it after
   simple folding.  The dotted capital I is the case the
   upstream tests pin; the Greek titlecase digraphs with
   ypogegrammeni expand similarly.  Everything else lowercases
   to its simple fold. *)
let lowercase_expansion cp =
  match cp with
  | 0x0130 -> [ 0x0069; 0x0307 ]
  | 0x1f88 -> [ 0x1f80 ]
  | 0x1f89 -> [ 0x1f81 ]
  | 0x1f8a -> [ 0x1f82 ]
  | 0x1f8b -> [ 0x1f83 ]
  | 0x1f8c -> [ 0x1f84 ]
  | 0x1f8d -> [ 0x1f85 ]
  | 0x1f8e -> [ 0x1f86 ]
  | 0x1f8f -> [ 0x1f87 ]
  | 0x1f98 -> [ 0x1f90 ]
  | 0x1f99 -> [ 0x1f91 ]
  | 0x1f9a -> [ 0x1f92 ]
  | 0x1f9b -> [ 0x1f93 ]
  | 0x1f9c -> [ 0x1f94 ]
  | 0x1f9d -> [ 0x1f95 ]
  | 0x1f9e -> [ 0x1f96 ]
  | 0x1f9f -> [ 0x1f97 ]
  | 0x1fa8 -> [ 0x1fa0 ]
  | 0x1fa9 -> [ 0x1fa1 ]
  | 0x1faa -> [ 0x1fa2 ]
  | 0x1fab -> [ 0x1fa3 ]
  | 0x1fac -> [ 0x1fa4 ]
  | 0x1fad -> [ 0x1fa5 ]
  | 0x1fae -> [ 0x1fa6 ]
  | 0x1faf -> [ 0x1fa7 ]
  | 0x1fbc -> [ 0x1fb3 ]
  | 0x1fcc -> [ 0x1fc3 ]
  | 0x1ffc -> [ 0x1ff3 ]
  | _ -> [ cp ]

(* Simple case folding equates variants without expanding
   ß to ss.  Lowercasing afterwards preserves existing
   expansions such as İ → i̇.  ASCII scalars skip the nucleo
   fold and go straight to lowercase. *)
let fold_char cp =
  if cp < 0x80 then
    [ Char.code (Char.lowercase_ascii (Char.chr cp)) ]
  else
    let folded =
      if cp = 0x1e9e then 0x00df (* capital sharp S folds to ß *)
      else Mcp.rl_fold cp
    in
    List.concat_map lowercase_expansion [ folded ]

let fold_codepoints codepoints = List.concat_map fold_char codepoints

(* Normalize text for exact and prefix comparisons consistent
   with fuzzy_match. *)
let fold_for_match text =
  encode_utf8 (fold_codepoints (decode_utf8 text))

(* ---------- fuzzy_match ---------- *)

let i32_max = 2147483647
let prefix_bonus = 100

(* Simple case-insensitive subsequence matcher used for fuzzy
   filtering.  Returns the indices (character positions) of
   the matched characters in the ORIGINAL haystack and a
   score where smaller is better.  Matching runs on the
   folded haystack with a mapping back to original character
   indices, so highlighting stays correct when folding
   expands a character. *)
let fuzzy_match haystack needle =
  if needle = "" then Some ([], i32_max)
  else
    let lowered = ref [] in
    let lowered_to_orig = ref [] in
    List.iteri
      (fun orig_idx cp ->
        List.iter
          (fun folded ->
            lowered := folded :: !lowered;
            lowered_to_orig := orig_idx :: !lowered_to_orig)
          (fold_char cp))
      (decode_utf8 haystack);
    let lowered_chars = Array.of_list (List.rev !lowered) in
    let lowered_to_orig =
      Array.of_list (List.rev !lowered_to_orig)
    in
    let lowered_needle = fold_codepoints (decode_utf8 needle) in
    let result_indices = ref [] in
    let first_lower_pos = ref None in
    let last_lower_pos = ref None in
    let cursor = ref 0 in
    let rec scan_needle = function
      | [] -> true
      | needle_cp :: rest ->
          let found_at = ref None in
          while
            !found_at = None && !cursor < Array.length lowered_chars
          do
            if lowered_chars.(!cursor) = needle_cp then begin
              found_at := Some !cursor;
              incr cursor
            end
            else incr cursor
          done;
          (match !found_at with
           | None -> false
           | Some pos ->
               result_indices :=
                 lowered_to_orig.(pos) :: !result_indices;
               if !first_lower_pos = None then
                 first_lower_pos := Some pos;
               last_lower_pos := Some pos;
               scan_needle rest)
    in
    if not (scan_needle lowered_needle) then None
    else
      match !first_lower_pos with
      | None -> None
      | Some first ->
          (* Score using the actual lowered positions, even
             within a character expansion: extra span between
             first/last hit minus needle length, floored at
             zero, with a strong prefix reward. *)
          let last =
            match !last_lower_pos with
            | Some pos -> pos
            | None -> first
          in
          let window =
            last - first + 1 - List.length lowered_needle
          in
          let score = max 0 window in
          let score =
            if first = 0 then score - prefix_bonus else score
          in
          let indices =
            List.sort_uniq compare (List.rev !result_indices)
          in
          Some (indices, score)

let fuzzy_matching_remaining_long_tail =
  [ "nucleo to_lower_case table vs the simple-fold table \
     carried here (crate golden)";
    "Rust char::to_lowercase full-mapping corners beyond \
     the expansions transcribed (crate golden)";
    "picker highlighting consumers of the indices (PTY \
     capture)" ]
