(* par371: dialogs/palette/connect rescan vs opencode v2.6.6
   (dialogs/model.rs tier/facts/detail/tokens/dollars/modality,
   dialogs/session_list.rs local search, ui/fuzzy.rs lower_info,
   util/time.rs Date::from_days; palette, connect/integration,
   settings, select and the remaining dialogs rescanned against
   par367 and earlier, read as text only).

   Gaps fixed:
   - Rust str::to_lowercase is context-sensitive for Greek
     sigma: word-final capital sigma lowers to the final form.
     The model tier, the session-list local search, the fuzzy
     prepare and the theme/settings name sort all read it, so
     searching the final-sigma spelling of a title now matches
     and the medial spelling no longer does.
   - Model facts release month: released truncates to i64 first
     (a sub-millisecond release shows nothing, NaN shows
     nothing, past-range saturates) and the month is civil
     arithmetic in UTC, not gmtime.
   - Model facts dollars and tokens print with Rust f64
     Display: inf reads "inf", a huge price keeps every digit,
     never the JS exponent form.
   - Model detail modality uppercases its first character with
     Rust char::to_uppercase (Unicode, expanding), not ASCII. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par371: " ^ name)

(* --- final sigma lowercase (dialogs/model.rs tier,
   dialogs/session_list.rs local_sessions, ui/fuzzy.rs
   lower_info, dialogs/theme_list.rs sort) --- *)

let () =
  check "sigma word-final"
    (Fuzzy.lowercase_string "\u{39F}\u{3A3}" = "\u{3BF}\u{3C2}");
  check "sigma medial"
    (Fuzzy.lowercase_string "\u{39F}\u{3A3}\u{391}"
     = "\u{3BF}\u{3C3}\u{3B1}");
  check "sigma alone is medial"
    (Fuzzy.lowercase_string "\u{3A3}" = "\u{3C3}");
  check "sigma pair"
    (Fuzzy.lowercase_string "\u{3A3}\u{3A3}" = "\u{3C3}\u{3C2}");
  check "sigma each word"
    (Fuzzy.lowercase_string "\u{391}\u{3A3} \u{391}\u{3A3}"
     = "\u{3B1}\u{3C2} \u{3B1}\u{3C2}");
  check "sigma before digit is final"
    (Fuzzy.lowercase_string "\u{391}\u{3A3}1" = "\u{3B1}\u{3C2}1");
  check "sigma after digit is medial"
    (Fuzzy.lowercase_string "1\u{3A3}" = "1\u{3C3}");
  (* apostrophe is case-ignorable: a cased letter after it keeps
     the sigma medial, nothing after it leaves it final *)
  check "sigma apostrophe then letter"
    (Fuzzy.lowercase_string "\u{391}\u{3A3}'\u{391}"
     = "\u{3B1}\u{3C3}'\u{3B1}");
  check "sigma apostrophe at end"
    (Fuzzy.lowercase_string "\u{391}\u{3A3}'" = "\u{3B1}\u{3C2}'");
  (* combining marks are case-ignorable too *)
  check "sigma combining mark then letter"
    (Fuzzy.lowercase_string "\u{391}\u{3A3}\u{301}\u{391}"
     = "\u{3B1}\u{3C3}\u{301}\u{3B1}");
  check "sigma combining mark at end"
    (Fuzzy.lowercase_string "\u{391}\u{3A3}\u{301}"
     = "\u{3B1}\u{3C2}\u{301}");
  check "sigma after dotted capital I"
    (Fuzzy.lowercase_string "\u{130}\u{3A3}" = "i\u{307}\u{3C2}");
  check "lowercase unchanged elsewhere"
    (Fuzzy.lowercase_string "AbC \u{C9}clair" = "abc \u{E9}clair");
  (* fuzzy prepare lowercases the whole string the same way *)
  let targets = [ "\u{39F}\u{3A3}"; "\u{39F}\u{3A3}\u{391}" ] in
  let go query =
    Fuzzy.go ~threshold:0.0
      ~keys:(fun title -> [ Some title ])
      ~score_fn:(fun _scores combined _index -> combined)
      query targets
  in
  check "fuzzy final sigma matches final title only"
    (go "\u{3BF}\u{3C2}" = [ 0 ]);
  check "fuzzy medial sigma matches medial title only"
    (go "\u{3BF}\u{3C3}" = [ 1 ]);
  (* theme/settings name sort reads the same lowercase *)
  check "sort lowercase final sigma first"
    (Fuzzy.sort_lowercase
       [ "\u{3BF}\u{3C3}"; "\u{39F}\u{3A3}" ]
     = [ "\u{39F}\u{3A3}"; "\u{3BF}\u{3C3}" ])

(* --- model facts/detail (dialogs/model.rs) --- *)

let model_with ?(released = 0.) ?(cost = []) ?(limit_context = 0)
    ?(input = [ "text" ]) () =
  let base = Models_catalog.empty_model "p" "m" in
  {
    base with
    Models_catalog.released;
    cost;
    limit_context;
    capabilities = { base.capabilities with input };
  }

let cost input output =
  {
    Models_catalog.tier_size = None;
    input;
    output;
    cache_read = 0.;
    cache_write = 0.;
  }

let () =
  (* released as i64: sub-millisecond and NaN show nothing *)
  check "released sub-ms hidden"
    (Tui_wiring.model_facts (model_with ~released:0.5 ()) = "");
  check "released nan hidden"
    (Tui_wiring.model_facts (model_with ~released:Float.nan ()) = "");
  check "released negative hidden"
    (Tui_wiring.model_facts (model_with ~released:(-1.) ()) = "");
  check "released epoch month"
    (Tui_wiring.model_facts (model_with ~released:1. ())
     = "Jan 1970");
  check "released truncates toward zero"
    (Tui_wiring.model_facts (model_with ~released:86_399_999.9 ())
     = "Jan 1970");
  check "released next day"
    (Tui_wiring.model_facts (model_with ~released:86_400_000. ())
     = "Jan 1970");
  check "released 2025"
    (Tui_wiring.model_facts
       (model_with ~released:1_735_689_600_000. ())
     = "Jan 2025");
  check "released year 10000"
    (Tui_wiring.model_facts
       (model_with ~released:253_402_300_800_000. ())
     = "Jan 10000");
  (* past the i64 range the cast saturates *)
  check "released saturates"
    (Tui_wiring.model_facts (model_with ~released:1e30 ())
     = "Aug 292278994");
  (* dollars: Rust f64 Display *)
  (* the huge price is the exact f64 the round-trip lands on,
     printed digit for digit as Rust Display does *)
  check "dollars inf and huge"
    (Tui_wiring.model_facts
       (model_with ~cost:[ cost Float.infinity 1e21 ] ())
     = "$inf/$999999999999999868928 per 1M tokens");
  check "dollars nan"
    (Tui_wiring.model_facts
       (model_with ~cost:[ cost Float.nan Float.nan ] ())
     = "$NaN/$NaN per 1M tokens");
  check "dollars ordinary"
    (Tui_wiring.model_facts (model_with ~cost:[ cost 3. 15. ] ())
     = "$3/$15 per 1M tokens");
  check "dollars cents round"
    (Tui_wiring.model_facts
       (model_with ~cost:[ cost 0.125 2.675 ] ())
     = "$0.13/$2.68 per 1M tokens");
  (* tokens: Display of the scaled value *)
  check "tokens 1.5M"
    (Tui_wiring.model_facts (model_with ~limit_context:1_500_000 ())
     = "1.5M context");
  check "tokens 1M bare"
    (Tui_wiring.model_facts (model_with ~limit_context:1_000_000 ())
     = "1M context");
  check "tokens rounds half up to 1.1M"
    (Tui_wiring.model_facts (model_with ~limit_context:1_050_000 ())
     = "1.1M context");
  check "tokens 1000K"
    (Tui_wiring.model_facts (model_with ~limit_context:999_500 ())
     = "1000K context");
  check "tokens 200K"
    (Tui_wiring.model_facts (model_with ~limit_context:200_000 ())
     = "200K context");
  (* modality: char::to_uppercase on the first character *)
  check "modality unicode uppercase"
    (Tui_wiring.model_detail
       (model_with
          ~input:
            [
              "\u{DF}eta";
              "\u{FB00}oo";
              "\u{1C6}en";
              "\u{3C2}igma";
              "\u{B5}s";
              "text";
              "pdf";
              "";
            ]
          ())
     = Some
         "SSeta, FFoo, \u{1C4}en, \u{3A3}igma, \u{39C}s, Text, \
          PDF,  \u{B7} 0");
  check "uppercase_cp digraph all-caps"
    (Fuzzy.uppercase_cp 0x1C6 = [ 0x1C4 ]
     && Fuzzy.uppercase_cp 0x1C9 = [ 0x1C7 ]
     && Fuzzy.uppercase_cp 0x1CC = [ 0x1CA ]
     && Fuzzy.uppercase_cp 0x1F3 = [ 0x1F1 ]);
  check "uppercase_cp plain and kept"
    (Fuzzy.uppercase_cp 0x61 = [ 0x41 ]
     && Fuzzy.uppercase_cp 0x41 = [ 0x41 ]
     && Fuzzy.uppercase_cp 0x3B1 = [ 0x391 ]
     && Fuzzy.uppercase_cp 0x3C3 = [ 0x3A3 ]
     && Fuzzy.uppercase_cp 0x131 = [ 0x49 ]
     && Fuzzy.uppercase_cp 0x6B = [ 0x4B ]
     && Fuzzy.uppercase_cp 0xE5 = [ 0xC5 ]
     && Fuzzy.uppercase_cp 0x35 = [ 0x35 ])
