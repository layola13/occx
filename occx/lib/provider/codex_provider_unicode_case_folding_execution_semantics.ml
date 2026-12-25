(* Completeness deepening round 62 (2026-12-26):
   Unicode case folding execution本体, semantic 1:1.
   Upstream fuzzy-match folds each char by nucleo simple case
   fold (Unicode CaseFolding common+simple) then
   char::to_lowercase; earlier rounds carried the delta-run
   tables in Codex_unicode_case_folding as shaping.  This
   module executes the composition the way the matcher
   drives it: ASCII direct lowercase, the fold/lowercase
   distinctions (micro sign, long s, final sigma, capital
   sharp s), the single multi-codepoint lowercase expansion
   (U+0130), Cherokee where fold and lowercase point in
   opposite directions, astral-plane capitals, context-free
   sigma handling in text, whole-table idempotence sweeps,
   and invalid scalar/UTF-8 inputs carried as U+FFFD.
   Overlap registered only: shaping from
   Codex_unicode_case_folding and Codex_encoding_utilities;
   nothing replaced.  DEMO web_search/default tool supply
   and the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module F = Codex_unicode_case_folding

let registry =
  [
    "ascii capital folds direct";
    "ascii lowercase digit punctuation identity";
    "sharp s kept no ss expansion";
    "capital sharp s lowers to sharp s";
    "dotted capital i expands";
    "dotless i identity";
    "long s simple folds to s";
    "final sigma simple folds to sigma";
    "capital sigma folds to sigma not final";
    "micro sign folds to mu";
    "kelvin sign folds to k";
    "angstrom sign folds to a ring";
    "greek capital omega";
    "cyrillic capital ya";
    "armenian capital";
    "georgian mtavruli capital";
    "deseret capital astral";
    "osage capital astral";
    "warang citi capital astral";
    "medefaidrin capital astral";
    "old hungarian capital astral";
    "fullwidth capital";
    "roman numeral capital";
    "circled capital";
    "digraph titlecase and capital";
    "greek prosgegrammeni lowercase";
    "greek ypogegrammeni fold to iota";
    "combining ypogegrammeni fold to iota";
    "cherokee capital lowers to supplement";
    "cherokee supplement fold stays supplement";
    "cherokee supplement capital fold round trip";
    "latin capital a7b1 cross block";
    "cyrillic capital a64a";
    "vithkuqi capital astral";
    "lowercase micro sign identity distinction";
    "lowercase long s identity distinction";
    "lowercase final sigma identity distinction";
    "simple fold capital sharp s identity distinction";
    "simple fold run count and mapped count";
    "lowercase run count and mapped count";
    "runs sorted disjoint both tables";
    "fold idempotent whole scalar sweep";
    "simple fold idempotent whole scalar sweep";
    "lowercase idempotent whole scalar sweep";
    "fold text mixed scripts";
    "lowercase text sigma context free";
    "fold text word final sigma";
    "lowercase text dotted i expansion";
    "fold text sharp s word kept";
    "codepoints of text astral";
    "codepoints of text invalid byte replacement";
    "codepoints of text overlong replacement";
    "text of codepoints invalid scalars replacement";
    "text of codepoints round trip";
    "fold text empty";
    "fold unassigned identity";
  ]

let registry_count = List.length registry

let mapped_count runs =
  Array.fold_left (fun acc (start, finish, _) -> acc + finish - start + 1) 0 runs

let sweep_idempotent f =
  let ok = ref true in
  for cp = 0 to 0x10ffff do
    if not (cp >= 0xd800 && cp <= 0xdfff) then
      List.iter (fun out -> if f out <> [ out ] then ok := false) (f cp)
  done;
  !ok

let production_agrees () =
  registry_count = 56
  && F.fold_codepoint 0x41 = [ 0x61 ] && F.fold_codepoint 0x5a = [ 0x7a ]
  && F.fold_codepoint 0x61 = [ 0x61 ] && F.fold_codepoint 0x39 = [ 0x39 ]
  && F.fold_codepoint 0x21 = [ 0x21 ]
  && F.fold_codepoint 0xdf = [ 0xdf ]
  && F.fold_codepoint 0x1e9e = [ 0xdf ]
  && F.fold_codepoint 0x130 = [ 0x69; 0x307 ]
  && F.fold_codepoint 0x131 = [ 0x131 ]
  && F.fold_codepoint 0x17f = [ 0x73 ]
  && F.fold_codepoint 0x3c2 = [ 0x3c3 ]
  && F.fold_codepoint 0x3a3 = [ 0x3c3 ]
  && F.fold_codepoint 0xb5 = [ 0x3bc ]
  && F.fold_codepoint 0x212a = [ 0x6b ]
  && F.fold_codepoint 0x212b = [ 0xe5 ]
  && F.fold_codepoint 0x3a9 = [ 0x3c9 ]
  && F.fold_codepoint 0x42f = [ 0x44f ]
  && F.fold_codepoint 0x531 = [ 0x561 ]
  && F.fold_codepoint 0x1c90 = [ 0x10d0 ]
  && F.fold_codepoint 0x10400 = [ 0x10428 ]
  && F.fold_codepoint 0x104b0 = [ 0x104d8 ]
  && F.fold_codepoint 0x118a0 = [ 0x118c0 ]
  && F.fold_codepoint 0x16e40 = [ 0x16e60 ]
  && F.fold_codepoint 0x10c80 = [ 0x10cc0 ]
  && F.fold_codepoint 0xff21 = [ 0xff41 ]
  && F.fold_codepoint 0x2160 = [ 0x2170 ]
  && F.fold_codepoint 0x24b6 = [ 0x24d0 ]
  && F.fold_codepoint 0x1c5 = [ 0x1c6 ] && F.fold_codepoint 0x1c4 = [ 0x1c6 ]
  && F.fold_codepoint 0x1f88 = [ 0x1f80 ]
  && F.fold_codepoint 0x1fbc = [ 0x1fb3 ]
  && F.fold_codepoint 0x1fbe = [ 0x3b9 ]
  && F.fold_codepoint 0x345 = [ 0x3b9 ]
  && F.fold_codepoint 0x13a0 = [ 0xab70 ]
  && F.fold_codepoint 0xab70 = [ 0xab70 ]
  && F.fold_codepoint 0x13f8 = [ 0x13f8 ]
  && F.fold_codepoint 0xa7b1 = [ 0x287 ]
  && F.fold_codepoint 0xa64a = [ 0xa64b ]
  && F.fold_codepoint 0x10570 = [ 0x10597 ]
  && F.lowercase_codepoint 0xb5 = [ 0xb5 ]
  && F.lowercase_codepoint 0x17f = [ 0x17f ]
  && F.lowercase_codepoint 0x3c2 = [ 0x3c2 ]
  && F.simple_fold_codepoint 0x1e9e = 0x1e9e
  && F.simple_fold_run_count = 681
  && mapped_count F.simple_fold_runs = 1426
  && F.lowercase_run_count = 667
  && mapped_count F.lowercase_runs = 1432
  && F.runs_sorted_disjoint F.simple_fold_runs
  && F.runs_sorted_disjoint F.lowercase_runs
  && sweep_idempotent F.fold_codepoint
  && sweep_idempotent (fun cp -> [ F.simple_fold_codepoint cp ])
  && sweep_idempotent F.lowercase_codepoint
  && F.fold_text "AbC \xce\xa9\xd0\xaf" = "abc \xcf\x89\xd1\x8f"
  && F.lowercase_text "\xce\x9f\xce\xa3" = "\xce\xbf\xcf\x83"
  && F.fold_text "\xce\x9f\xce\xa3" = "\xce\xbf\xcf\x83"
  && F.lowercase_text "\xc4\xb0" = "i\xcc\x87"
  && F.fold_text "STRASSE \xc3\x9f" = "strasse \xc3\x9f"
  && F.codepoints_of_text "a\xf0\x90\x90\x80b" = [ 0x61; 0x10400; 0x62 ]
  && F.codepoints_of_text "a\xffb" = [ 0x61; 0xfffd; 0x62 ]
  && F.codepoints_of_text "\xc0\xaf" = [ 0xfffd; 0xfffd ]
  && F.text_of_codepoints [ 0xd800; 0x110000; -1; 0x61 ]
     = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbda"
  && F.text_of_codepoints (F.codepoints_of_text "Ab\xc3\xa9\xf0\x9f\xa6\x80")
     = "Ab\xc3\xa9\xf0\x9f\xa6\x80"
  && F.fold_text "" = ""
  && F.fold_codepoint 0x0378 = [ 0x0378 ]
  && F.fold_codepoint 0x10ffff = [ 0x10ffff ]
