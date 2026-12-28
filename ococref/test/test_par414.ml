(* par414: composer/home parity vs opencode v2.6.6
   (prompt/directory-completion.ts directoryAutocompleteMatches
   toLowerCase, routes/session/composer/jobs-tab.tsx elapsed +
   util/duration.ts, util/session.ts jobProgress; read as text
   only).

   - JS toLowerCase's Final_Sigma condition reads the Unicode
     Cased and Case_Ignorable properties whole. Deriving Cased
     from the lowercase table missed cased letters with no case
     mapping of their own (Greek symbol letters, IPA/modifier
     small letters, mathematical and squared capitals,
     ligatures), so a sigma after one lowered to U+03C3 instead
     of final U+03C2 -- and a sigma before one to U+03C2 instead
     of U+03C3 -- in directory completion's prefix match.
     Case_Ignorable likewise covered only a few combining
     blocks, so a mark outside them broke the scan instead of
     being skipped.
   - A jobs-tab elapsed span from a non-finite start reads
     "Infinityd NaNh" / "NaNd NaNh" (Locale.duration over JS
     numbers), and a huge finite span keeps its exact day
     count, not a saturating int_of_float.
   - jobProgress with a NaN share (1e999 over 1e999) reads
     "NaN%", not 0%. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par414: " ^ name)

let () =
  (* --- Final_Sigma: cased neighbours with no case mapping --- *)
  let lower = Fuzzy.lowercase_string in
  check "beta symbol before sigma is final"
    (lower "\u{3d0}\u{3a3}" = "\u{3d0}\u{3c2}");
  check "beta symbol after sigma is not final"
    (lower "\u{391}\u{3a3}\u{3d0}" = "\u{3b1}\u{3c3}\u{3d0}");
  check "feminine ordinal before sigma"
    (lower "\u{aa}\u{3a3}" = "\u{aa}\u{3c2}");
  check "cyrillic small letter variant before sigma"
    (lower "\u{1c80}\u{3a3}" = "\u{1c80}\u{3c2}");
  check "mathematical capital before sigma"
    (lower "\u{1d400}\u{3a3}" = "\u{1d400}\u{3c2}");
  check "squared capital before sigma"
    (lower "\u{1f130}\u{3a3}" = "\u{1f130}\u{3c2}");
  check "ligature before sigma"
    (lower "\u{fb00}\u{3a3}" = "\u{fb00}\u{3c2}");
  check "armenian ligature before sigma"
    (lower "\u{fb13}\u{3a3}" = "\u{fb13}\u{3c2}");
  check "ipa small letter before sigma"
    (lower "\u{250}\u{3a3}" = "\u{250}\u{3c2}");
  check "letterlike capital before sigma"
    (lower "\u{2102}\u{3a3}" = "\u{2102}\u{3c2}");
  check "plain final sigma unchanged"
    (lower "\u{39f}\u{3a3}" = "\u{3bf}\u{3c2}");
  check "plain medial sigma unchanged"
    (lower "\u{39f}\u{3a3}\u{391}" = "\u{3bf}\u{3c3}\u{3b1}");
  check "sigma alone is not final" (lower "\u{3a3}" = "\u{3c3}");
  (* directory completion reaches the same fold *)
  check "directory match final sigma after beta symbol"
    (Tui_input.directory_matches "\u{3d0}\u{3a3}" "\u{3d0}\u{3c2}");
  check "directory match medial sigma before beta symbol"
    (not
       (Tui_input.directory_matches "\u{391}\u{3a3}\u{3d0}"
          "\u{3b1}\u{3c2}"));
  (* --- Final_Sigma: case-ignorable marks are skipped --- *)
  check "devanagari nukta skipped"
    (lower "A\u{93c}\u{3a3}" = "a\u{93c}\u{3c2}");
  check "hebrew point skipped"
    (lower "A\u{5b0}\u{3a3}" = "a\u{5b0}\u{3c2}");
  check "arabic mark skipped"
    (lower "A\u{64b}\u{3a3}" = "a\u{64b}\u{3c2}");
  check "combining mark after sigma skipped"
    (lower "\u{391}\u{3a3}\u{93c}" = "\u{3b1}\u{3c2}\u{93c}");
  check "hyphenation point skipped"
    (lower "A\u{2027}\u{3a3}" = "a\u{2027}\u{3c2}");
  check "left single quote skipped"
    (lower "A\u{2018}\u{3a3}" = "a\u{2018}\u{3c2}");
  check "katakana middle dot not skipped"
    (lower "A\u{30fb}\u{3a3}" = "a\u{30fb}\u{3c3}");
  check "modifier letter skipped, nothing cased before"
    (lower "\u{2b0}\u{3a3}" = "\u{2b0}\u{3c3}");
  (* --- jobs-tab elapsed --- *)
  let elapsed = Tui_app.elapsed_label_of_ms in
  check "elapsed infinite" (elapsed Float.infinity = "Infinityd NaNh");
  check "elapsed nan" (elapsed Float.nan = "NaNd NaNh");
  check "elapsed negative infinite clamps"
    (elapsed Float.neg_infinity = "0s");
  check "elapsed huge finite keeps day count"
    (elapsed 8.64e22 = "1000000000000000d 0h");
  check "elapsed ordinary days" (elapsed 183_600_000. = "2d 3h");
  (* --- jobProgress --- *)
  let progress fields =
    Tui_app.job_progress_label (Some (Json.Object fields))
  in
  let num name value = (name, Json.Number value) in
  check "progress nan share"
    (progress [ num "progress" "1e999"; num "total" "1e999" ]
     = Some "NaN%");
  check "progress infinite bare share clamps"
    (progress [ num "progress" "1e999" ] = Some "100%");
  check "progress negative infinite share clamps"
    (progress [ num "progress" "-1e999" ] = Some "0%");
  print_endline "par414 ok"
