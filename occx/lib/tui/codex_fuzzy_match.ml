(* Fuzzy subsequence matcher, exact scoring weights.
   Upstream: codex-rs/utils/fuzzy-match/src/lib.rs (177
   lines, crate codex-utils-fuzzy-match, used by tui
   command/file/skill popups). This replaces the approximate
   weights previously in codex_picker.ml (STUB cleared).
   Semantics 1:1: case-insensitive subsequence match on a
   folded copy with lowered->original index mapping (so
   highlighting indices refer to the ORIGINAL haystack even
   when folding expands a char, e.g. U+0130 -> i + U+0307);
   score smaller-is-better = max(0, window) where window =
   (last_pos - first_pos + 1) - needle_len over lowered
   positions, minus 100 when first hit is at position 0;
   empty needle -> ([], i32::MAX).
   fold_char upstream: non-ASCII via nucleo::chars::
   to_lower_case (simple case folding, ß NOT expanded to ss)
   then char::to_lowercase (preserves İ expansion). Here:
   ASCII lower + the fold cases pinned by upstream tests
   (İ, ſ->s, Σ/ς->σ, ß unchanged) + Latin-1/Greek/Cyrillic
   simple lower ranges; full nucleo fold table is the
   remaining long tail.
   ococ reuse: none (codex-utils surface; ococ tui_dialog
   picker consumes (indices, score) at wiring). *)

let i32_max = 2147483647
let prefix_bonus = 100

(* UTF-8 -> codepoint list (invalid byte -> U+FFFD, 1 byte) *)
let codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let c = Char.code s.[i] in
      let len, cp =
        if c < 0x80 then (1, c)
        else if c < 0xE0 && i + 1 < n then
          (2, ((c land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if c < 0xF0 && i + 2 < n then
          ( 3,
            ((c land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if i + 3 < n then
          ( 4,
            ((c land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, 0xFFFD)
      in
      go (i + len) (cp :: acc)
  in
  go 0 []

let encode_cp buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end

(* fold_char: returns codepoint list (expansion possible) *)
let fold_char cp =
  if cp >= 0x41 && cp <= 0x5A then [ cp + 32 ]
  else if cp = 0x130 then [ 0x69; 0x307 ] (* İ -> i + combining dot *)
  else if cp = 0x17F then [ 0x73 ] (* ſ -> s (simple fold) *)
  else if cp = 0x3A3 || cp = 0x3C2 then [ 0x3C3 ] (* Σ/ς -> σ *)
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then [ cp + 32 ]
  else if cp >= 0x391 && cp <= 0x3AB then [ cp + 32 ]
  else if cp >= 0x410 && cp <= 0x42F then [ cp + 32 ]
  else if cp = 0x212A then [ 0x6B ] (* Kelvin -> k *)
  else if cp = 0x212B then [ 0xE5 ] (* Angstrom -> å *)
  else [ cp ]

let fold_for_match text =
  let buf = Buffer.create (String.length text) in
  List.iter
    (fun cp -> List.iter (encode_cp buf) (fold_char cp))
    (codepoints text);
  Buffer.contents buf

(* fuzzy_match haystack needle -> (orig_indices, score) option *)
let fuzzy_match haystack needle =
  if needle = "" then Some ([], i32_max)
  else begin
    let lowered = ref [] and to_orig = ref [] in
    List.iteri
      (fun orig_idx cp ->
        List.iter
          (fun lc ->
            lowered := lc :: !lowered;
            to_orig := orig_idx :: !to_orig)
          (fold_char cp))
      (codepoints haystack);
    let lowered = Array.of_list (List.rev !lowered) in
    let to_orig = Array.of_list (List.rev !to_orig) in
    let lowered_needle =
      List.concat_map fold_char (codepoints needle) |> Array.of_list
    in
    let n = Array.length lowered and m = Array.length lowered_needle in
    let rec go ni cur first last acc =
      if ni = m then Some (first, last, List.rev acc)
      else begin
        let rec find cur =
          if cur >= n then None
          else if lowered.(cur) = lowered_needle.(ni) then Some cur
          else find (cur + 1)
        in
        match find cur with
        | None -> None
        | Some pos ->
            go (ni + 1) (pos + 1)
              (match first with Some _ -> first | None -> Some pos)
              (Some pos) (to_orig.(pos) :: acc)
      end
    in
    match go 0 0 None None [] with
    | None -> None
    | Some (Some first, last, indices) ->
        let last = match last with Some l -> l | None -> first in
        let window = last - first + 1 - m in
        let score = max 0 window in
        let score = if first = 0 then score - prefix_bonus else score in
        let indices =
          List.sort_uniq compare indices
        in
        Some (indices, score)
    | Some (None, _, _) -> None
  end

(* Ranking helper as used by popups: keep matches, sort by
   score ascending (smaller better), stable for ties. *)
let rank needle candidates =
  candidates
  |> List.filter_map (fun c ->
         match fuzzy_match c needle with
         | Some (idx, score) -> Some (c, idx, score)
         | None -> None)
  |> List.stable_sort (fun (_, _, a) (_, _, b) -> compare a b)
