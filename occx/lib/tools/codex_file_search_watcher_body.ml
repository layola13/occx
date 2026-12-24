(* File-search + file-watcher bodies, round 17 (tools
   side). Upstream: codex-rs/file-search/src/{lib,
   snapshot,cli,main}.rs (nucleo matcher session, ignore
   walker, name-bonus ranking) and
   codex-rs/file-watcher/src/lib.rs (notify multi-
   subscriber routing, fallback ancestor watches,
   throttle/debounce receivers). Nothing is walked,
   watched or spawned here (hard rule to 2026-12-24
   07:36 CST): walker/watcher effects are returned as
   action plans over injected filesystem facts, which
   the integrator executes.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   ococ lib/fs_search.ml + lib/fuzzy.ml subsequence
   discipline and lib/config_watch.ml /
   lib/location_watcher_policy.ml coalescing shapes
   were the semantic reference; opencode shapes are
   not carried. Codex_truncation UTF-8 boundary helpers
   reused unchanged. No ococ nucleo/notify equivalent
   exists. *)

module Trunc = Codex_truncation
module Tables = Codex_unicode_tables_body
module Delta = Codex_unicode_delta_body
module Nucleo_normalize = Codex_nucleo_normalize_body

(* ============================================================ *)
(* 0. UTF-8 codepoint helpers (shared by matcher + indices)     *)
(* ============================================================ *)

(* Decode UTF-8 into codepoints; invalid bytes decode as
   their byte value with width 1 (lossy, host paths are
   pre-validated by the walker admission below). *)
let decode_utf8 s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (b :: acc)
      else if b land 0xE0 = 0xC0 && i + 1 < n then
        go (i + 2)
          (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)
           :: acc)
      else if b land 0xF0 = 0xE0 && i + 2 < n then
        go (i + 3)
          (((b land 0x0F) lsl 12)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
           lor (Char.code s.[i + 2] land 0x3F)
           :: acc)
      else if b land 0xF8 = 0xF0 && i + 3 < n then
        go (i + 4)
          (((b land 0x07) lsl 18)
           lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
           lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
           lor (Char.code s.[i + 3] land 0x3F)
           :: acc)
      else go (i + 1) (b :: acc)
  in
  go 0 []

let encode_utf8 cps =
  let buf = Buffer.create 64 in
  List.iter (Codex_json.utf8_encode buf) cps;
  Buffer.contents buf

let is_valid_utf8 s =
  let n = String.length s in
  let cont i = i < n && Char.code s.[i] land 0xC0 = 0x80 in
  let rec go i =
    if i >= n then true
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1)
      else if b >= 0xC2 && b <= 0xDF then cont (i + 1) && go (i + 2)
      else if b = 0xE0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0xA0
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && go (i + 3)
      else if b >= 0xE1 && b <= 0xEC then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if b = 0xED then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x9F
        && cont (i + 2) && go (i + 3)
      else if b >= 0xEE && b <= 0xEF then
        cont (i + 1) && cont (i + 2) && go (i + 3)
      else if b = 0xF0 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x90
        && Char.code s.[i + 1] <= 0xBF
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b >= 0xF1 && b <= 0xF3 then
        cont (i + 1) && cont (i + 2) && cont (i + 3) && go (i + 4)
      else if b = 0xF4 then
        i + 1 < n
        && Char.code s.[i + 1] >= 0x80
        && Char.code s.[i + 1] <= 0x8F
        && cont (i + 2) && cont (i + 3) && go (i + 4)
      else false
  in
  go 0

(* fold_char (utils/fuzzy-match): non-ASCII via nucleo
   chars::to_lower_case (simple case folding, CaseFolding
   C+S; ß does not expand), then char::to_lowercase
   (U+0130 expands to i + U+0307).  ASCII fast path is
   the same mapping.  Tables: Codex_unicode_tables_body
   (UCD 15.1; nucleo fold table is Unicode 15.0, no
   case-folding delta between them). *)
let fold_codepoint cp = Tables.lowercase (Tables.simple_fold cp)

let fold_string s =
  encode_utf8 (List.concat_map fold_codepoint (decode_utf8 s))

(* nucleo chars::normalize: exact crate table
   (DATA1/DATA2/DATA3 incl. the generate_table defect
   and the unreachable DATA2 tail) in
   Codex_nucleo_normalize_body.  Note this differs from
   a decomposition approximation: e.g. U+0110 (Đ) and
   U+0126 (Ħ) are identity (only the lowercase forms
   are in DATA1), while IPA/turned/small-capital rows
   map per the table. *)
let normalize_codepoint cp = Nucleo_normalize.normalize cp

(* Smart normalization base codepoint (kept name). *)
let strip_diacritic cp = normalize_codepoint cp

(* ============================================================ *)
(* 1. file-search types + options (lib.rs)                      *)
(* ============================================================ *)

type match_type = File | Directory

let match_type_wire = function File -> "file" | Directory -> "directory"

type file_match = {
  score : int; (* u32 *)
  path : string; (* relative to root *)
  match_type : match_type;
  root : string;
  indices : int list option; (* sorted, deduplicated *)
}

let full_path m =
  if m.root = "" then m.path
  else if String.ends_with ~suffix:"/" m.root then m.root ^ m.path
  else m.root ^ "/" ^ m.path

(* Final component, falling back to the full path (root,
   ".." and trailing-slash-only paths have no file_name). *)
let file_name_from_path path =
  let trimmed =
    let n = String.length path in
    let rec cut i =
      if i > 0 && path.[i - 1] = '/' then cut (i - 1) else i
    in
    String.sub path 0 (cut n)
  in
  match String.rindex_opt trimmed '/' with
  | None ->
      if trimmed = "" || trimmed = ".." then path else trimmed
  | Some i ->
      let name = String.sub trimmed (i + 1) (String.length trimmed - i - 1) in
      if name = "" || name = ".." then path else name

type file_search_results = {
  matches : file_match list;
  total_match_count : int;
}

type file_search_snapshot = {
  query : string;
  snap_matches : file_match list;
  snap_total_match_count : int;
  scanned_file_count : int;
  walk_complete : bool;
}

let empty_snapshot =
  {
    query = "";
    snap_matches = [];
    snap_total_match_count = 0;
    scanned_file_count = 0;
    walk_complete = false;
  }

type index_unit = Grapheme | Scalar

type file_search_options = {
  limit : int; (* NonZero *)
  exclude : string list;
  threads : int; (* NonZero *)
  index_unit : index_unit option;
  respect_gitignore : bool;
}

let default_options =
  {
    limit = 20;
    exclude = [];
    threads = 2;
    index_unit = None;
    respect_gitignore = true;
  }

(* cli.rs defaults differ: limit 64, json/compute-indices
   false, threads 2 (I/O-bound traversal note upstream). *)
type cli = {
  json : bool;
  cli_limit : int;
  cwd : string option;
  compute_indices : bool;
  cli_threads : int;
  cli_exclude : string list;
  pattern : string option;
}

let default_cli =
  {
    json = false;
    cli_limit = 64;
    cwd = None;
    compute_indices = false;
    cli_threads = 2;
    cli_exclude = [];
    pattern = None;
  }

(* run_main: no pattern -> warn + ls -al (unix) / cmd /c
   <dir> (windows), inherit stdio, return Ok. With a
   pattern: Scalar indices iff compute_indices,
   respect_gitignore always true, warn when truncated. *)
type run_main_plan =
  | Warn_no_pattern_then_list of string list (* argv *)
  | Search of file_search_options

let run_main_plan ~windows cli ~search_directory =
  match cli.pattern with
  | None ->
      Warn_no_pattern_then_list
        (if windows then [ "cmd"; "/c"; search_directory ]
         else [ "ls"; "-al" ])
  | Some _ ->
      Search
        {
          limit = cli.cli_limit;
          exclude = cli.cli_exclude;
          threads = cli.cli_threads;
          index_unit =
            (if cli.compute_indices then Some Scalar else None);
          respect_gitignore = true;
        }

let truncated_warning ~total ~shown =
  if total > shown then Some (total, shown) else None

(* create_session gate + nucleo construction facts:
   Config::DEFAULT.match_paths(), 1 column, thread pool
   = options.threads, notify posts NucleoNotify. *)
let create_session_gate roots =
  match roots with
  | [] -> Error "at least one search directory is required"
  | first :: _ -> Ok first

let nucleo_columns = 1
let nucleo_match_paths = true

(* Override matcher: each exclude becomes "!{exclude}"
   anchored at the primary search directory; empty
   exclude list means no override matcher at all. *)
let override_patterns exclude =
  match exclude with
  | [] -> None
  | _ -> Some (List.map (fun e -> "!" ^ e) exclude)

(* ============================================================ *)
(* 2. Path root resolution + walker admission (lib.rs)          *)
(* ============================================================ *)

let path_components path =
  String.split_on_char '/' path
  |> List.filter (fun c -> c <> "" && c <> ".")

let is_absolute_path path = String.starts_with ~prefix:"/" path

(* strip_prefix on components: root must be a component
   prefix; equal paths give the empty relative path. *)
let strip_prefix_components ~root path =
  let rc = path_components root and pc = path_components path in
  if is_absolute_path root <> is_absolute_path path then None
  else
    let rec go rc pc =
      match (rc, pc) with
      | [], rest -> Some (String.concat "/" rest)
      | r :: rc', p :: pc' when r = p -> go rc' pc'
      | _ -> None
    in
    go rc pc

(* Deepest matching root wins; ties keep the earlier root
   (best replaced only by strictly deeper root). The
   relative path must be valid UTF-8. *)
let get_file_path path roots =
  let best = ref None in
  List.iteri
    (fun idx root ->
      match strip_prefix_components ~root path with
      | None -> ()
      | Some rel -> (
          let depth = List.length (path_components root) in
          match !best with
          | Some (best_idx, _, best_depth) when best_depth >= depth ->
              ignore best_idx
          | _ -> best := Some (idx, rel, depth)))
    roots;
  match !best with
  | None -> None
  | Some (idx, rel, _) -> if is_valid_utf8 rel then Some (idx, rel) else None

type walk_config = {
  walk_roots : string list; (* deduped, order preserved *)
  walk_threads : int;
  hidden : bool; (* false: hidden entries allowed *)
  follow_links : bool; (* true *)
  require_git : bool; (* true *)
  git_ignore : bool;
  git_global : bool;
  git_exclude : bool;
  ignore_files : bool;
  parents : bool;
  has_overrides : bool;
}

let walk_config ~roots ~threads ~respect_gitignore ~has_overrides =
  let deduped =
    List.fold_left
      (fun acc r -> if List.mem r acc then acc else acc @ [ r ])
      [] roots
  in
  {
    walk_roots = deduped;
    walk_threads = threads;
    hidden = false;
    follow_links = true;
    require_git = true;
    git_ignore = respect_gitignore;
    git_global = respect_gitignore;
    git_exclude = respect_gitignore;
    ignore_files = respect_gitignore;
    parents = respect_gitignore;
    has_overrides;
  }

(* Nested roots keep both walks (ignore rules can expose
   different entries); only subtrees under another walk
   root dedupe already-sent relative paths. *)
let root_needs_seen_set ~walk_roots root =
  let ancestors =
    let comps = path_components root in
    let rec prefixes acc = function
      | [] -> acc
      | _ :: rest as all ->
          let parent =
            let n = List.length all - 1 in
            (if is_absolute_path root then "/" else "")
            ^ String.concat "/" (List.filteri (fun i _ -> i < n) comps)
          in
          prefixes (parent :: acc) rest
    in
    prefixes [] comps
  in
  List.exists (fun a -> List.mem a walk_roots) ancestors

type walk_entry = {
  entry_path : string;
  entry_is_dir : bool option; (* None file_type -> File *)
  entry_error : bool;
}

type walk_decision =
  | Walk_quit (* cancelled or shutdown, checked every visit *)
  | Walk_continue_skip
  | Walk_inject of {
      root_idx : int;
      relative_path : string;
      entry_match_type : match_type;
      ascii_column : bool;
    }

let walk_entry_decision ~cancelled ~shutdown ~roots ~seen entry =
  if cancelled || shutdown then Walk_quit
  else if entry.entry_error then Walk_continue_skip
  else if not (is_valid_utf8 entry.entry_path) then Walk_continue_skip
  else
    match get_file_path entry.entry_path roots with
    | None -> Walk_continue_skip
    | Some (root_idx, relative_path) ->
        let fresh =
          match List.nth_opt seen root_idx with
          | Some (Some set) ->
              if Hashtbl.mem set relative_path then false
              else (
                Hashtbl.replace set relative_path ();
                true)
          | _ -> true
        in
        if not fresh then Walk_continue_skip
        else
          Walk_inject
            {
              root_idx;
              relative_path;
              entry_match_type =
                (match entry.entry_is_dir with
                 | Some true -> Directory
                 | _ -> File);
              ascii_column =
                String.for_all (fun c -> Char.code c < 0x80) relative_path;
            }

(* ============================================================ *)
(* 3. Nucleo pattern atoms (pattern reparse semantics)          *)
(* ============================================================ *)

type atom_kind = Fuzzy | Exact | Prefix | Suffix | Equal

type atom = {
  kind : atom_kind;
  negative : bool;
  needle : string; (* folded *)
  needle_text : string; (* as typed, delimiters removed *)
}

(* Atom syntax: whitespace separates atoms; leading !
   negates; 'x exact-substring, ^x prefix, x$ suffix,
   ^x$ equal; otherwise fuzzy. CaseMatching::Ignore and
   Normalization::Smart at this call site. Escaped
   spaces are not special in nucleo's parser. *)
let parse_atom raw =
  let negative, raw =
    if String.length raw > 1 && raw.[0] = '!' then
      (true, String.sub raw 1 (String.length raw - 1))
    else (false, raw)
  in
  let kind, text =
    let n = String.length raw in
    if n >= 2 && raw.[0] = '\'' then
      (Exact, String.sub raw 1 (n - 1))
    else if n >= 2 && raw.[0] = '^' && raw.[n - 1] = '$' then
      (Equal, String.sub raw 1 (n - 2))
    else if n >= 1 && raw.[0] = '^' then
      (Prefix, String.sub raw 1 (n - 1))
    else if n >= 1 && raw.[n - 1] = '$' then
      (Suffix, String.sub raw 0 (n - 1))
    else if negative then
      (* nucleo: negated fuzzy is not supported, !foo is
         a negated substring atom *)
      (Exact, raw)
    else (Fuzzy, raw)
  in
  { kind; negative; needle = fold_string text; needle_text = text }

let parse_pattern query =
  String.split_on_char ' ' query
  |> List.filter (fun s -> s <> "")
  |> List.map parse_atom

(* append=true when the new query extends the old one
   (prefix check on the raw query strings), letting
   nucleo reuse matched items. *)
let reparse_append ~last_query ~query =
  String.starts_with ~prefix:last_query query

(* Nucleo matcher (nucleo-matcher 0.3.1, Config::DEFAULT
   .match_paths() as file-search constructs it):
   delimiter_chars "/" (unix; "/:\\" on windows),
   bonus_boundary_white = BONUS_BOUNDARY (8),
   bonus_boundary_delimiter = 9, initial_char_class =
   Delimiter, prefer_prefix off.  CaseMatching::Ignore,
   Normalization::Smart at this call site.
   Haystack/needle are grapheme sequences matched by
   first codepoint; indices are grapheme indices.
   Constants: SCORE_MATCH 16, PENALTY_GAP_START 3,
   PENALTY_GAP_EXTENSION 1, BONUS_BOUNDARY 8,
   BONUS_CAMEL123 5 (= 8 - 3, nucleo's retune from
   fzf's 7), BONUS_NON_WORD 8, BONUS_CONSECUTIVE 4,
   BONUS_FIRST_CHAR_MULTIPLIER 2.  No leading-gap or
   trailing-gap penalty (substring matching tool);
   scores are u16 saturating. *)

type char_class =
  | Cls_whitespace
  | Cls_delimiter
  | Cls_non_word
  | Cls_lower
  | Cls_upper
  | Cls_letter
  | Cls_number

(* CharClass ordering matters in bonus_for
   (class > Delimiter): crate order is Whitespace <
   NonWord < Delimiter < Lower < Upper < Letter <
   Number. *)
let char_class_rank = function
  | Cls_whitespace -> 0
  | Cls_non_word -> 1
  | Cls_delimiter -> 2
  | Cls_lower -> 3
  | Cls_upper -> 4
  | Cls_letter -> 5
  | Cls_number -> 6

(* Rust char property over the 15.1 table plus the
   Unicode 17 delta (is_lowercase/is_alphabetic/
   is_whitespace; Numeric is Nd/Nl/No). *)
let rust_property name cp =
  let base =
    if name = "Numeric" then
      match Tables.category_of cp with
      | "Nd" | "Nl" | "No" -> true
      | _ -> false
    else Tables.in_property name cp
  in
  match
    List.find_opt
      (fun (key, _, _) -> key = name)
      Delta.rust_property_delta
  with
  | Some (_, additions, removals) ->
      (base || Delta.in_ranges additions cp)
      && not (Delta.in_ranges removals cp)
  | None -> base

(* nucleo chars::char_class: ASCII fast path (lower,
   upper, number, whitespace, delimiter '/', else
   NonWord); non-ASCII by Rust properties in crate
   order: is_lowercase -> Lower, is_upper_case (key of
   the Unicode 15 simple-fold table) -> Upper,
   is_numeric -> Number, is_alphabetic -> Letter,
   is_whitespace -> Whitespace, else NonWord. *)
let char_class_of cp =
  if cp < 0x80 then
    if cp >= 0x61 && cp <= 0x7A then Cls_lower
    else if cp >= 0x41 && cp <= 0x5A then Cls_upper
    else if cp >= 0x30 && cp <= 0x39 then Cls_number
    else if
      cp = 0x20 || (cp >= 0x09 && cp <= 0x0D)
    then Cls_whitespace
    else if cp = 0x2F then Cls_delimiter
    else Cls_non_word
  else if rust_property "Lowercase" cp then Cls_lower
  else if
    (* is_upper_case: simple_fold key; the fold table is
       sorted, binary search via pair lookup shape *)
    let table = Tables.simple_fold_table in
    let lo = ref 0 and hi = ref (Array.length table - 1) in
    let found = ref false in
    while !lo <= !hi && not !found do
      let mid = (!lo + !hi) / 2 in
      let k, _ = table.(mid) in
      if cp = k then found := true
      else if cp < k then hi := mid - 1
      else lo := mid + 1
    done;
    !found
  then Cls_upper
  else if rust_property "Numeric" cp then Cls_number
  else if rust_property "Alphabetic" cp then Cls_letter
  else if rust_property "White_Space" cp then Cls_whitespace
  else Cls_non_word

let bonus_boundary = 8
let bonus_boundary_white = 8 (* match_paths *)
let bonus_boundary_delimiter = 9
let bonus_camel123 = 5
let bonus_non_word = 8
let bonus_consecutive = 4
let bonus_first_char_multiplier = 2
let score_match = 16
let penalty_gap_start = 3
let penalty_gap_extension = 1

let bonus_for prev_class class_ =
  if char_class_rank class_ > char_class_rank Cls_delimiter then
    match prev_class with
    | Cls_whitespace -> bonus_boundary_white
    | Cls_delimiter -> bonus_boundary_delimiter
    | Cls_non_word -> bonus_boundary
    | _ ->
        if
          (prev_class = Cls_lower && class_ = Cls_upper)
          || (prev_class <> Cls_number && class_ = Cls_number)
        then bonus_camel123
        else 0
  else if
    (prev_class = Cls_lower && class_ = Cls_upper)
    || (prev_class <> Cls_number && class_ = Cls_number)
  then bonus_camel123
  else if class_ = Cls_whitespace then bonus_boundary_white
  else if class_ = Cls_non_word then bonus_non_word
  else 0

(* Grapheme first codepoints of a string. *)
let grapheme_first_codepoints s =
  Tables.grapheme_clusters_codepoints (decode_utf8 s)
  |> List.map List.hd |> Array.of_list

(* Smart normalization (pattern.rs Atom::new with
   CaseMatching::Ignore + Normalization::Smart): ASCII
   needle chars are ascii-lowercased and do not affect
   the normalize flag; non-ASCII needle chars are
   simple-folded first, and normalize stays on only if
   every folded char is unchanged by the normalize
   table.  The needle itself is never normalize-mapped.
   needle_normalizes reports the opposite of the flag
   (historical name: needle contains a character that
   normalization would change, after folding). *)
let prepare_atom_needle atom =
  let normalize = ref true in
  let needle =
    grapheme_first_codepoints atom.needle_text
    |> Array.map (fun cp ->
           if cp < 0x80 then
             if cp >= 0x41 && cp <= 0x5A then cp + 32 else cp
           else
             let folded = Tables.simple_fold cp in
             if normalize_codepoint folded <> folded then
               normalize := false;
             folded)
  in
  (needle, !normalize)

let needle_normalizes needle_text =
  grapheme_first_codepoints needle_text
  |> Array.exists (fun cp ->
         cp >= 0x80
         &&
         let folded = Tables.simple_fold cp in
         normalize_codepoint folded <> folded)

(* Haystack preparation (chars::char_class_and_normalize
   with ignore_case): class is taken from the original
   codepoint; case folding applies to Upper-class chars,
   and to every char when normalize is on (normalize
   first, then simple-fold).  With normalize off,
   Lower/Letter/Number chars are not folded. *)
let prepare_haystack ~normalize haystack =
  grapheme_first_codepoints haystack
  |> Array.map (fun cp ->
         let class_ = char_class_of cp in
         let case_fold = ref (class_ = Cls_upper) in
         let cp =
           if normalize && cp >= 0x80 then begin
             case_fold := true;
             normalize_codepoint cp
           end
           else cp
         in
         let cp =
           if !case_fold then Tables.simple_fold cp else cp
         in
         (cp, class_))

(* calculate_score: contiguous span [start, end) of the
   prepared haystack matched against the needle; the
   caller guarantees the span matches.  Consecutive
   chunk bonus: first_bonus propagates, rising when a
   later bonus >= BONUS_BOUNDARY exceeds it. *)
let calculate_score hay start end_ =
  let prev_class =
    if start = 0 then Cls_delimiter
    else snd hay.(start - 1)
  in
  let first_bonus = ref (bonus_for prev_class (snd hay.(start))) in
  let score =
    ref (score_match + (!first_bonus * bonus_first_char_multiplier))
  in
  let prev_class = ref (snd hay.(start)) in
  for i = start + 1 to end_ - 1 do
    let class_ = snd hay.(i) in
    let bonus = bonus_for !prev_class class_ in
    if bonus >= bonus_boundary && bonus > !first_bonus then
      first_bonus := bonus;
    let bonus =
      max (max bonus !first_bonus) bonus_consecutive
    in
    score := !score + score_match + bonus;
    prev_class := class_;
    ignore i
  done;
  min !score 0xFFFF

(* Optimal fuzzy alignment: two-matrix Smith-Waterman
   with affine gaps, expressed with match-ending (D),
   gap-ending (G) and best (M) rows; each D cell also
   carries the consecutive-chunk first_bonus.  Scores
   saturate at 0 like the crate's u16 arithmetic. *)
let fuzzy_score_prepared hay needle =
  let hn = Array.length hay and nn = Array.length needle in
  if nn = 0 then Some (0, [])
  else if nn > hn then None
  else
    let bonus =
      Array.init hn (fun j ->
          let prev_class =
            if j = 0 then Cls_delimiter else snd hay.(j - 1)
          in
          bonus_for prev_class (snd hay.(j)))
    in
    let neg = -1_000_000 in
    (* d.(i).(j): match needle i at hay j; chunk.(i).(j):
       first_bonus of the consecutive chunk ending there;
       m.(i).(j): best matching needle[..i] in hay[..j];
       parent pointers for backtracking *)
    let d = Array.make_matrix nn hn neg in
    let chunk = Array.make_matrix nn hn 0 in
    let m = Array.make_matrix nn hn neg in
    let d_from = Array.make_matrix nn hn (-1) in
    (* d_from: -1 = from m[i-1][j-1] (or start), else
       j-1 consecutive; m_from: 0 = d, 1 = gap *)
    let m_from = Array.make_matrix nn hn 0 in
    for i = 0 to nn - 1 do
      let gap = ref neg in
      for j = 0 to hn - 1 do
        if fst hay.(j) = needle.(i) then begin
          if i = 0 then begin
            d.(i).(j) <-
              score_match + (bonus.(j) * bonus_first_char_multiplier);
            chunk.(i).(j) <- bonus.(j)
          end
          else if j > 0 && m.(i - 1).(j - 1) > neg / 2 then begin
            let from_m =
              m.(i - 1).(j - 1) + score_match + bonus.(j)
            in
            let from_d, chunk_d =
              if d.(i - 1).(j - 1) > neg / 2 then
                let prev_chunk = chunk.(i - 1).(j - 1) in
                let chunk' =
                  if bonus.(j) >= bonus_boundary
                     && bonus.(j) > prev_chunk
                  then bonus.(j)
                  else prev_chunk
                in
                let eff =
                  max (max bonus.(j) chunk') bonus_consecutive
                in
                (d.(i - 1).(j - 1) + score_match + eff, chunk')
              else (neg, bonus.(j))
            in
            if from_d >= from_m then begin
              d.(i).(j) <- from_d;
              chunk.(i).(j) <- chunk_d;
              d_from.(i).(j) <- j - 1
            end
            else begin
              d.(i).(j) <- from_m;
              chunk.(i).(j) <- bonus.(j)
            end
          end
        end;
        (* gap-ending score at j: extend gap from j-1 *)
        if j > 0 then begin
          let start_gap =
            if d.(i).(j - 1) > neg / 2 then
              max 0 (d.(i).(j - 1) - penalty_gap_start)
            else neg
          in
          let extend_gap =
            if !gap > neg / 2 then max 0 (!gap - penalty_gap_extension)
            else neg
          in
          gap := max start_gap extend_gap
        end;
        if d.(i).(j) >= !gap then begin
          m.(i).(j) <- d.(i).(j);
          m_from.(i).(j) <- 0
        end
        else begin
          m.(i).(j) <- !gap;
          m_from.(i).(j) <- 1
        end
      done
    done;
    (* answer: best match-ending cell in last row,
       earliest position on ties *)
    let best_j = ref (-1) and best = ref neg in
    for j = 0 to hn - 1 do
      if d.(nn - 1).(j) > !best then begin
        best := d.(nn - 1).(j);
        best_j := j
      end
    done;
    if !best_j < 0 || !best <= neg / 2 then None
    else
      let positions = ref [] in
      let i = ref (nn - 1) and j = ref !best_j in
      while !i >= 0 do
        positions := !j :: !positions;
        if !i = 0 then i := -1
        else if d_from.(!i).(!j) >= 0 then begin
          j := d_from.(!i).(!j);
          decr i
        end
        else begin
          (* came from m[i-1][j-1]: walk left through
             gap cells to the match-ending cell *)
          let pi = !i - 1 and pj = ref (!j - 1) in
          while !pj > 0 && m_from.(pi).(!pj) = 1 do
            decr pj
          done;
          j := !pj;
          i := pi
        end
      done;
      Some (min !best 0xFFFF, List.rev !positions)

let score_fuzzy atom haystack =
  let needle, normalize = prepare_atom_needle atom in
  fuzzy_score_prepared
    (prepare_haystack ~normalize haystack)
    needle

(* Score one atom against a haystack; None = no match.
   Indices are grapheme indices. *)
let score_atom atom haystack =
  let needle, normalize = prepare_atom_needle atom in
  let hay = prepare_haystack ~normalize haystack in
  let hn = Array.length hay and nn = Array.length needle in
  let matches_at pos =
    pos + nn <= hn
    &&
    let rec go k =
      k >= nn || (fst hay.(pos + k) = needle.(k) && go (k + 1))
    in
    go 0
  in
  let indices_of pos = List.init nn (fun k -> pos + k) in
  match atom.kind with
  | Fuzzy -> fuzzy_score_prepared hay needle
  | Exact ->
      if nn = 0 then Some (0, [])
      else
        (* occurrence with the highest first-char bonus,
           earliest on ties, early exit at boundary-white *)
        let best = ref None in
        let pos = ref 0 in
        let stop = ref false in
        while !pos + nn <= hn && not !stop do
          if matches_at !pos then begin
            let prev_class =
              if !pos = 0 then Cls_delimiter
              else snd hay.(!pos - 1)
            in
            let bonus = bonus_for prev_class (snd hay.(!pos)) in
            (match !best with
             | Some (best_bonus, _) when best_bonus >= bonus -> ()
             | _ -> best := Some (bonus, !pos));
            if bonus >= bonus_boundary_white then stop := true
          end;
          incr pos
        done;
        (match !best with
         | None -> None
         | Some (_, start) ->
             Some
               ( calculate_score hay start (start + nn),
                 indices_of start ))
  | Prefix ->
      if nn = 0 then Some (0, [])
      else if matches_at 0 then
        Some (calculate_score hay 0 nn, indices_of 0)
      else None
  | Suffix ->
      if nn = 0 then Some (0, [])
      else if matches_at (hn - nn) then
        Some
          ( calculate_score hay (hn - nn) hn,
            indices_of (hn - nn) )
      else None
  | Equal ->
      if hn = nn && matches_at 0 then
        Some (calculate_score hay 0 hn, indices_of 0)
      else None

(* Whole pattern: every positive atom must match, no
   negative atom may match; scores sum (u16 per atom).
   Empty pattern matches all with score 0. *)
let score_pattern atoms haystack =
  let total = ref 0 and indices = ref [] and ok = ref true in
  List.iter
    (fun atom ->
      match score_atom atom haystack with
      | Some (score, idx) ->
          if atom.negative then ok := false
          else (
            total := !total + min score 0xFFFF;
            indices := idx @ !indices)
      | None -> if not atom.negative then ok := false)
    atoms;
  if !ok then
    Some (!total, List.sort_uniq compare !indices)
  else None

let cmp_score_desc_path_asc (score_a, path_a) (score_b, path_b) =
  match compare score_b score_a with
  | 0 -> compare path_a path_b
  | other -> other

(* ============================================================ *)
(* 4. Ranking snapshot (snapshot.rs)                            *)
(* ============================================================ *)

(* One nucleo atom returns u16; leave room for its full
   score within each name-bonus group. *)
let name_bonus = 0xFFFF + 1

type ranked_item = {
  item_score : int; (* nucleo path score *)
  item_path : string; (* relative path column *)
  item_match_type : match_type;
  item_root_idx : int;
  item_ascii : bool;
}

(* rank_names only for a single positive fuzzy atom and
   a query without path separators. A tick collecting
   the previous query (atom mismatch) starts no ranking. *)
let ranking_starts ~snapshot_atoms ~current_atoms ~query =
  if snapshot_atoms <> current_atoms then None
  else
    let rank_names =
      match snapshot_atoms with
      | [ atom ] ->
          atom.kind = Fuzzy && not atom.negative
          && not (String.contains query '/')
          && not (String.contains query '\\')
      | _ -> false
    in
    Some rank_names

let basename_of path =
  let n = String.length path in
  let rec cut i =
    if i > 0 && path.[i - 1] <> '/' && path.[i - 1] <> '\\' then
      cut (i - 1)
    else i
  in
  let start = cut n in
  String.sub path start (n - start)

(* Name-bonus scoring per item, in ranked order:
   - file whose basename matches: bonus + basename score,
     3x bonus when basename length equals needle length;
   - first exact-length matching directory only:
     2x bonus + path score (later same-name folders
     compete in path order, cannot crowd out files);
   - everything else keeps its path score. *)
let ranking_scores ~atom items =
  let found_exact_folder = ref false in
  List.map
    (fun item ->
      let basename = basename_of item.item_path in
      let exact_length =
        List.length (decode_utf8 basename)
        = List.length (decode_utf8 atom.needle_text)
      in
      let name_score =
        match score_atom atom basename with
        | Some (s, _) -> Some s
        | None -> None
      in
      match (item.item_match_type, name_score) with
      | File, Some s ->
          let bonus = if exact_length then 3 * name_bonus else name_bonus in
          bonus + s
      | Directory, Some _
        when (not !found_exact_folder) && exact_length ->
          found_exact_folder := true;
          (2 * name_bonus) + item.item_score
      | _ -> item.item_score)
    items

(* Top-limit selection: heap head is lowest score, then
   latest index on tie; a candidate replaces the worst
   only when strictly better. Final order: score
   descending, then ranked index ascending. Sliced
   advance checks the deadline every 64 items. *)
let ranking_select ~limit scores =
  let indexed = List.mapi (fun i s -> (s, i)) scores in
  let sorted =
    List.sort
      (fun (sa, ia) (sb, ib) ->
        match compare sb sa with 0 -> compare ia ib | o -> o)
      indexed
  in
  List.filteri (fun i _ -> i < limit) sorted

let ranking_slice_deadline_check ~next ~deadline_reached =
  next mod 64 = 0 && deadline_reached

(* Extended grapheme clusters (UAX #29 over the UCD
   15.1 GCB/InCB tables in Codex_unicode_tables_body). *)
let grapheme_clusters s =
  Tables.grapheme_clusters_codepoints (decode_utf8 s)

(* collect(): indices computed on basename when the name
   matched (then offset by the basename start), else on
   the whole path; sorted+deduped; Scalar unit expands
   grapheme indices to every scalar in the grapheme,
   only for Unicode entries whose grapheme count
   differs from scalar count. *)
let collect_indices ~unit ~atom ~item ~matched_name =
  let path = item.item_path in
  let haystack = if matched_name then basename_of path else path in
  let offset =
    List.length (grapheme_clusters path)
    - List.length (grapheme_clusters haystack)
  in
  let raw =
    match score_atom atom haystack with
    | Some (_, idx) -> idx
    | None -> []
  in
  let indices =
    raw |> List.map (fun i -> i + offset) |> List.sort_uniq compare
  in
  match unit with
  | Grapheme -> indices
  | Scalar ->
      if item.item_ascii then indices
      else
        let clusters = grapheme_clusters path in
        if List.length clusters = List.length (decode_utf8 path) then
          indices
        else
          let out = ref [] and start = ref 0 in
          List.iteri
            (fun gi cluster ->
              let len = List.length cluster in
              if List.mem gi indices then
                for k = 0 to len - 1 do
                  out := (!start + k) :: !out
                done;
              start := !start + len)
            clusters;
          List.rev !out

let collect_snapshot ~query ~roots ~limit:_ ~index_unit ~atoms
    ~walk_complete ~total_match_count ~scanned_file_count selected =
  let matches =
    List.filter_map
      (fun (item, score, matched_name) ->
        match List.nth_opt roots item.item_root_idx with
        | None -> None
        | Some root ->
            let indices =
              match (index_unit, atoms) with
              | Some unit, [ atom ] ->
                  Some (collect_indices ~unit ~atom ~item ~matched_name)
              | Some _, _ -> Some []
              | None, _ -> None
            in
            Some
              {
                score;
                path = item.item_path;
                match_type = item.item_match_type;
                root;
                indices;
              })
      selected
  in
  {
    query;
    snap_matches = matches;
    snap_total_match_count = total_match_count;
    scanned_file_count;
    walk_complete;
  }

(* ============================================================ *)
(* 5. Matcher worker loop (lib.rs matcher_worker)               *)
(* ============================================================ *)

let tick_timeout_ms = 10
let cancel_poll_ms = 100

type work_signal =
  | Query_updated of string
  | Nucleo_notify
  | Walk_complete
  | Shutdown

type matcher_state = {
  mutable last_query : string;
  mutable will_notify : bool;
  mutable next_notify_ms : int option; (* delay from now *)
  mutable walk_complete : bool;
  mutable ranking_active : bool;
  mutable finished : bool;
}

let matcher_new () =
  {
    last_query = "";
    will_notify = false;
    next_notify_ms = None;
    walk_complete = false;
    ranking_active = false;
    finished = false;
  }

type matcher_action =
  | Reparse of { query : string; append : bool }
  | Schedule_notify of int (* ms *)
  | Break_loop
  | Tick
  | Start_ranking
  | Advance_ranking
  | Emit_update
  | Emit_complete

(* Signal arm. QueryUpdated clears ranking, reparses
   (append when extending), notifies immediately.
   NucleoNotify debounces to the 10ms tick only when no
   notify is already pending. WalkComplete notifies
   immediately when idle. Shutdown breaks. *)
let matcher_on_signal st signal =
  match signal with
  | Query_updated query ->
      st.ranking_active <- false;
      let append = reparse_append ~last_query:st.last_query ~query in
      st.last_query <- query;
      st.will_notify <- true;
      st.next_notify_ms <- Some 0;
      [ Reparse { query; append }; Schedule_notify 0 ]
  | Nucleo_notify ->
      if st.will_notify then []
      else (
        st.will_notify <- true;
        st.next_notify_ms <- Some tick_timeout_ms;
        [ Schedule_notify tick_timeout_ms ])
  | Walk_complete ->
      st.walk_complete <- true;
      if st.will_notify then []
      else (
        st.will_notify <- true;
        st.next_notify_ms <- Some 0;
        [ Schedule_notify 0 ])
  | Shutdown ->
      st.finished <- true;
      [ Break_loop ]

(* Notify arm: tick when no ranking; changed status
   starts ranking; idle + walk-complete completes. An
   active ranking advances one budget slice, emits on
   completion, and always reschedules at 0ms so queued
   work is collected between slices. *)
let matcher_on_notify st ~tick_changed ~tick_running
    ~ranking_completed =
  st.will_notify <- false;
  st.next_notify_ms <- None;
  let actions = ref [] in
  if not st.ranking_active then (
    actions := Tick :: !actions;
    if tick_changed then (
      st.ranking_active <- true;
      actions := Start_ranking :: !actions);
    if (not st.ranking_active) && (not tick_running) && st.walk_complete
    then actions := Emit_complete :: !actions);
  if st.ranking_active then (
    actions := Advance_ranking :: !actions;
    if ranking_completed then (
      actions := Emit_update :: !actions;
      st.ranking_active <- false);
    st.will_notify <- true;
    st.next_notify_ms <- Some 0;
    actions := Schedule_notify 0 :: !actions);
  List.rev !actions

(* After every loop iteration: cancel/shutdown break;
   loop exit always calls on_complete at least once. *)
let matcher_loop_tail ~cancelled ~shutdown =
  if cancelled || shutdown then [ Break_loop; Emit_complete ] else []

(* RunReporter: on_update replaces the snapshot,
   on_complete sets the flag + notify_all;
   wait_for_complete blocks on the condvar. *)
type run_reporter = {
  mutable reporter_snapshot : file_search_snapshot;
  mutable reporter_completed : bool;
}

let run_reporter_new () =
  { reporter_snapshot = empty_snapshot; reporter_completed = false }

let run_reporter_on_update r snapshot = r.reporter_snapshot <- snapshot
let run_reporter_on_complete r = r.reporter_completed <- true

let run_reporter_result r =
  {
    matches = r.reporter_snapshot.snap_matches;
    total_match_count = r.reporter_snapshot.snap_total_match_count;
  }

(* Session drop: shutdown flag (Relaxed) + Shutdown
   signal; update_query sends QueryUpdated, errors
   ignored. *)
type session_drop_action = Set_shutdown_relaxed | Send_shutdown

let session_drop_actions = [ Set_shutdown_relaxed; Send_shutdown ]

(* ============================================================ *)
(* 6. File watcher (file-watcher/src/lib.rs)                    *)
(* ============================================================ *)

type watch_path = { wp_path : string; wp_recursive : bool }

type watcher_event = { event_paths : string list }

(* Receiver: BTreeSet coalescing (sorted, deduped);
   notify_one only when the set grew; recv returns None
   once sender_count hits 0 and the set is empty;
   last sender drop notify_waiters. *)
type watch_receiver = {
  mutable changed_paths : string list; (* sorted set *)
  mutable sender_count : int;
}

let watch_channel () = { changed_paths = []; sender_count = 1 }

let receiver_add_paths rx paths =
  if paths = [] then false
  else
    let before = List.length rx.changed_paths in
    rx.changed_paths <-
      List.sort_uniq compare (rx.changed_paths @ paths);
    List.length rx.changed_paths <> before

let receiver_try_recv rx =
  if rx.changed_paths <> [] then
    let paths = rx.changed_paths in
    rx.changed_paths <- [];
    Some (Some { event_paths = paths })
  else if rx.sender_count = 0 then Some None
  else None (* would block *)

let sender_clone rx = rx.sender_count <- rx.sender_count + 1

let sender_drop rx =
  rx.sender_count <- rx.sender_count - 1;
  rx.sender_count = 0 (* notify_waiters *)

(* ThrottledWatchReceiver: sleep until next_allowed
   BEFORE recv; emission sets next_allowed = now +
   interval; a None event does not arm the throttle. *)
type throttled = { mutable next_allowed_ms : int option }

let throttle_wait_ms t ~now_ms =
  match t.next_allowed_ms with
  | None -> 0
  | Some deadline -> max 0 (deadline - now_ms)

let throttle_on_event t ~now_ms ~interval_ms ~got_event =
  if got_event then t.next_allowed_ms <- Some (now_ms + interval_ms)

(* DebouncedWatchReceiver: wait for first batch, then
   collect for a fixed window from that moment (not
   sliding); channel close breaks early and still
   emits the accumulated batch. *)
type debounced = { mutable pending_paths : string list }

let debounce_add d paths =
  d.pending_paths <- List.sort_uniq compare (d.pending_paths @ paths)

let debounce_take d =
  let paths = d.pending_paths in
  d.pending_paths <- [];
  { event_paths = paths }

(* PathWatchCounts: recursive wins; saturating decrement. *)
type path_watch_counts = { non_recursive : int; recursive : int }

type recursive_mode = Recursive | Non_recursive

let counts_increment c recursive amount =
  if recursive then { c with recursive = c.recursive + amount }
  else { c with non_recursive = c.non_recursive + amount }

let counts_decrement c recursive amount =
  if recursive then
    { c with recursive = max 0 (c.recursive - amount) }
  else { c with non_recursive = max 0 (c.non_recursive - amount) }

let counts_effective_mode c =
  if c.recursive > 0 then Some Recursive
  else if c.non_recursive > 0 then Some Non_recursive
  else None

let counts_is_empty c = c.non_recursive = 0 && c.recursive = 0

(* dedupe_watched_paths: sort by (path, recursive),
   dedup exact pairs. *)
let dedupe_watched_paths paths =
  paths
  |> List.sort (fun a b ->
         match compare a.wp_path b.wp_path with
         | 0 -> compare a.wp_recursive b.wp_recursive
         | o -> o)
  |> List.fold_left
       (fun acc p -> if List.mem p acc then acc else acc @ [ p ])
       []

let path_parent path =
  let trimmed =
    let n = String.length path in
    let rec cut i =
      if i > 1 && path.[i - 1] = '/' then cut (i - 1) else i
    in
    String.sub path 0 (cut n)
  in
  match String.rindex_opt trimmed '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub trimmed 0 i)

let path_join base suffix =
  if suffix = "" then base
  else if String.ends_with ~suffix:"/" base then base ^ suffix
  else base ^ "/" ^ suffix

let path_starts_with ~prefix path =
  strip_prefix_components ~root:prefix path <> None

(* actual_watch_path over injected facts: existing path
   watches itself, matched = canonicalized (fallback:
   requested); missing path watches nearest existing
   directory ancestor non-recursively, matched maps the
   suffix under the canonical ancestor, fallback=true;
   no existing ancestor: requested/requested/false. *)
type fs_facts = {
  exists : string -> bool;
  is_dir : string -> bool;
  canonicalize : string -> string option;
}

let actual_watch_path facts requested =
  if facts.exists requested.wp_path then
    let matched_path =
      match facts.canonicalize requested.wp_path with
      | Some p -> p
      | None -> requested.wp_path
    in
    ( requested,
      { wp_path = matched_path; wp_recursive = requested.wp_recursive },
      false )
  else
    let rec climb = function
      | None -> (requested, requested, false)
      | Some ancestor ->
          if facts.is_dir ancestor then
            let actual_path =
              match facts.canonicalize ancestor with
              | Some p -> p
              | None -> ancestor
            in
            let matched_path =
              match
                strip_prefix_components ~root:ancestor requested.wp_path
              with
              | Some suffix -> path_join actual_path suffix
              | None -> requested.wp_path
            in
            ( { wp_path = ancestor; wp_recursive = false },
              {
                wp_path = matched_path;
                wp_recursive = requested.wp_recursive;
              },
              true )
          else climb (path_parent ancestor)
    in
    climb (path_parent requested.wp_path)

(* Subscriber watch state (mutable, mirrors upstream). *)
type subscriber_watch_key = {
  requested : watch_path;
  matched : watch_path;
}

type subscriber_watch_state = {
  mutable actual : watch_path;
  mutable count : int;
  mutable last_exists : bool;
  mutable fallback : bool;
}

type subscriber_state = {
  excluded_roots : string list;
  mutable excluded_event_roots : string list;
  mutable watched : (subscriber_watch_key * subscriber_watch_state) list;
  receiver : watch_receiver;
}

(* refresh_excluded_event_roots: clone excluded roots,
   plus each root re-rooted under matched when it sits
   under requested and requested <> matched. Empty
   excluded list leaves the previous mapping untouched
   (early return upstream). *)
let refresh_excluded_event_roots sub =
  if sub.excluded_roots <> [] then (
    let extra = ref [] in
    List.iter
      (fun (key, _) ->
        if key.requested.wp_path <> key.matched.wp_path then
          List.iter
            (fun root ->
              match
                strip_prefix_components ~root:key.requested.wp_path root
              with
              | Some suffix ->
                  extra := path_join key.matched.wp_path suffix :: !extra
              | None -> ())
            sub.excluded_roots)
      sub.watched;
    sub.excluded_event_roots <- sub.excluded_roots @ List.rev !extra)

(* changed_path_for_matched_path: exact match reports
   requested; ancestor event reports requested for
   fallback/moved watches only when existence flipped
   or persists (now_exists || last_exists), otherwise
   the event path itself; descendant events need
   recursive or direct-child, mapped back into the
   requested namespace. last_exists updates on every
   matched branch. *)
let changed_path_for_matched_path facts key state matched event_path =
  let requested = key.requested in
  if event_path = matched.wp_path then (
    state.last_exists <- facts.exists matched.wp_path;
    Some requested.wp_path)
  else if path_starts_with ~prefix:event_path matched.wp_path then
    let now_exists = facts.exists matched.wp_path in
    if state.fallback || state.actual.wp_path <> matched.wp_path then
      let should_notify = now_exists || state.last_exists in
      state.last_exists <- now_exists;
      if should_notify then Some requested.wp_path else None
    else (
      state.last_exists <- now_exists;
      Some event_path)
  else if not (path_starts_with ~prefix:matched.wp_path event_path)
  then None
  else if
    not
      (matched.wp_recursive
      || path_parent event_path = Some matched.wp_path)
  then None
  else (
    state.last_exists <- facts.exists matched.wp_path;
    match strip_prefix_components ~root:matched.wp_path event_path with
    | Some suffix -> Some (path_join requested.wp_path suffix)
    | None -> Some event_path)

(* Canonical namespace first, requested namespace second
   (only when they differ). *)
let changed_path_for_event facts key state event_path =
  match changed_path_for_matched_path facts key state key.matched event_path with
  | Some _ as hit -> hit
  | None ->
      if key.matched.wp_path = key.requested.wp_path then None
      else
        changed_path_for_matched_path facts key state key.requested
          event_path

(* is_mutating_event: Create/Modify/Remove only; empty
   path lists and backend errors are skipped (warn). *)
type notify_event_kind =
  | Create
  | Modify
  | Remove
  | Access
  | Other_kind

let is_mutating_event = function
  | Create | Modify | Remove -> true
  | Access | Other_kind -> false

(* OS watch reconfiguration plan: unwatch on mode change
   (warn on failure, entry removed regardless), watch
   only when the path exists (warn + no entry on
   failure); noop watcher (inner=None) never watches
   and registration_succeeded is false. *)
type watch_action =
  | Unwatch of string
  | Watch of string * recursive_mode
  | Warn_unwatch_failed of string
  | Warn_watch_failed of string

let reconfigure_plan ~has_inner ~existing_mode ~next_mode ~path ~exists
    =
  if not has_inner then []
  else if existing_mode = next_mode then []
  else
    let unwatch =
      match existing_mode with Some _ -> [ Unwatch path ] | None -> []
    in
    match next_mode with
    | None -> unwatch
    | Some mode -> if exists then unwatch @ [ Watch (path, mode) ] else unwatch

(* registration_succeeded: every requested path has an
   OS watch at least as strong as its actual mode. *)
let registration_succeeded ~has_inner ~os_watches actuals =
  if not has_inner then false
  else
    List.for_all
      (fun actual ->
        match List.assoc_opt actual.wp_path os_watches with
        | Some Recursive -> true
        | Some Non_recursive -> not actual.wp_recursive
        | None -> false)
      actuals

(* notify_subscribers routing core: per subscriber, per
   event path: excluded_event_roots drop first; each
   watch maps the event (excluded_roots re-checked on
   the mapped path); actual-watch moves are collected
   for every watch on every event (fallback is sticky:
   |=) and applied after routing. *)
type notify_outcome = {
  to_notify : (watch_receiver * string list) list;
  actual_moves : (watch_path * watch_path * int) list;
}

let notify_subscribers facts subscribers event_paths =
  let moves = ref [] in
  let to_notify =
    List.filter_map
      (fun sub ->
        let changed = ref [] in
        List.iter
          (fun event_path ->
            if
              List.exists
                (fun root -> path_starts_with ~prefix:root event_path)
                sub.excluded_event_roots
            then ()
            else
              List.iter
                (fun (key, state) ->
                  (match changed_path_for_event facts key state event_path with
                   | Some path
                     when not
                            (List.exists
                               (fun root ->
                                 path_starts_with ~prefix:root path)
                               sub.excluded_roots) ->
                       changed := path :: !changed
                   | _ -> ());
                  let new_actual, _matched, fallback =
                    actual_watch_path facts key.requested
                  in
                  state.fallback <- state.fallback || fallback;
                  if state.actual <> new_actual then (
                    moves :=
                      (state.actual, new_actual, state.count) :: !moves;
                    state.actual <- new_actual))
                sub.watched)
          event_paths;
        if !changed = [] then None
        else Some (sub.receiver, List.rev !changed))
      subscribers
  in
  { to_notify; actual_moves = List.rev !moves }

(* WatchState bookkeeping: subscriber ids from 0,
   incrementing; remove_subscriber decrements each
   watch by its full count; unregister saturates at 0
   and drops the entry at 0. Poisoned locks recover via
   into_inner everywhere (no panic path). *)
type watch_state = {
  mutable next_subscriber_id : int;
  mutable path_ref_counts : (string * path_watch_counts) list;
}

let watch_state_new () = { next_subscriber_id = 0; path_ref_counts = [] }

let add_subscriber_id st =
  let id = st.next_subscriber_id in
  st.next_subscriber_id <- id + 1;
  id

let ref_counts_get st path =
  match List.assoc_opt path st.path_ref_counts with
  | Some c -> c
  | None -> { non_recursive = 0; recursive = 0 }

let ref_counts_put st path counts =
  st.path_ref_counts <-
    (path, counts)
    :: List.filter (fun (p, _) -> p <> path) st.path_ref_counts

let ref_counts_remove st path =
  st.path_ref_counts <-
    List.filter (fun (p, _) -> p <> path) st.path_ref_counts

(* One ref-count transition -> optional reconfigure. *)
let ref_count_transition st ~path ~recursive ~delta =
  let counts = ref_counts_get st path in
  let previous = counts_effective_mode counts in
  let counts' =
    if delta >= 0 then counts_increment counts recursive delta
    else counts_decrement counts recursive (-delta)
  in
  if counts_is_empty counts' then ref_counts_remove st path
  else ref_counts_put st path counts';
  let next = counts_effective_mode counts' in
  if previous <> next then Some (path, next) else None

(* Event loop spawn: no Tokio runtime -> warn + skip
   ("file watcher loop skipped: no Tokio runtime
   available"); backend error -> warn "file watcher
   error: {err}"; channel close ends the loop. *)
let watcher_loop_warning_no_runtime =
  "file watcher loop skipped: no Tokio runtime available"

let _ = Trunc.floor_char_boundary
