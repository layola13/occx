(* par524: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI util/locale.ts number/titlecase, util/collapse-tool-output.ts,
   routes/session/index.tsx tok/s toFixed(1), @opencode/util duration;
   original read as text only, never compiled or run).

   Gap fixed: js_to_fixed_1 detected an exact toFixed tie by
   scaling in double (abs num *. 10. fract = 0.5).  That product
   rounds to an exact .5 for many non-tie doubles whose decimal
   form ends in 5 -- 0.05 is above its tie and 2.05 below, yet
   both scale to an exact .5 -- so the port bumped printf's
   already-correct digit a second time: (0.05).toFixed(1) printed
   "0.2" for "0.1", 2.05 printed "2.1" for "2.0", and through
   locale.ts number, 1050 tokens printed "1.2K" for "1.1K" and
   2050 printed "2.1K" for "2.0K".  The scaled rounding is now
   exact Int64 arithmetic on the mantissa below 2^52 (the same
   construction as par520's locale_int); at and above 2^52 the
   value is an integer and %.1f prints it exactly.  Sign follows
   JS: -0 prints "0.0", a negative rounding to zero "-0.0".

   Rescanned without a further provable gap: collapseToolOutput /
   collapseShellOutput / collapseTail budgets (code-point char
   counts, tail label, shared shell budget), titlecase's ASCII
   \b\w boundary (a non-ASCII letter is a non-word char, so the
   ASCII letter after it upper-cases), and duration thresholds
   (integer ms: the only exact toFixed ties are .25/.75, and
   59.999s prints "60.0s" before the minute branch).  A few of
   those edges are pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par524: " ^ name)

let () =
  let fixed = Tui_util.js_to_fixed_1 in
  (* --- non-tie doubles ending in decimal 5: no second bump --- *)
  check "0.05 above tie" (fixed 0.05 = "0.1");
  check "0.15 below tie" (fixed 0.15 = "0.1");
  check "0.35 below tie" (fixed 0.35 = "0.3");
  check "0.45 above tie" (fixed 0.45 = "0.5");
  check "0.55 above tie" (fixed 0.55 = "0.6");
  check "0.65 below tie" (fixed 0.65 = "0.7");
  check "0.85 below tie" (fixed 0.85 = "0.8");
  check "0.95 below tie" (fixed 0.95 = "0.9");
  check "1.05 above tie" (fixed 1.05 = "1.1");
  check "1.15 below tie" (fixed 1.15 = "1.1");
  check "2.05 below tie" (fixed 2.05 = "2.0");
  check "9.95 below tie" (fixed 9.95 = "9.9");
  check "10.05 above tie" (fixed 10.05 = "10.1");
  check "99.95 carry" (fixed 99.95 = "100.0");
  check "100.05 below tie" (fixed 100.05 = "100.0");
  check "1234.55 below tie" (fixed 1234.55 = "1234.5");
  check "double under 0.45" (fixed 0.44999999999999996 = "0.4");
  (* --- exact ties still expand away from zero --- *)
  check "0.25 tie" (fixed 0.25 = "0.3");
  check "0.75 tie" (fixed 0.75 = "0.8");
  check "1.25 tie" (fixed 1.25 = "1.3");
  check "1.75 tie" (fixed 1.75 = "1.8");
  check "2.25 tie" (fixed 2.25 = "2.3");
  check "negative tie" (fixed (-1.25) = "-1.3");
  (* --- sign and zero --- *)
  check "zero" (fixed 0. = "0.0");
  check "negative zero" (fixed (-0.) = "0.0");
  check "negative rounds to zero" (fixed (-0.04) = "-0.0");
  check "negative above tie" (fixed (-0.05) = "-0.1");
  check "negative 1.05" (fixed (-1.05) = "-1.1");
  check "subnormal" (fixed 5e-324 = "0.0");
  (* --- large magnitudes --- *)
  check "2^52 integer" (fixed 4503599627370496. = "4503599627370496.0");
  check "just under 1e21 exact digits"
    (fixed 999999999999999900000. = "999999999999999868928.0");
  check "1e21 exponential" (fixed 1e21 = "1e+21");
  check "nan" (fixed Float.nan = "NaN");
  check "infinity" (fixed Float.infinity = "Infinity");
  (* --- through locale.ts number (token counts) --- *)
  let number = Tui_util.locale_number in
  check "1050 tokens" (number 1050. = "1.1K");
  check "1150 tokens" (number 1150. = "1.1K");
  check "1250 tokens tie" (number 1250. = "1.3K");
  check "2050 tokens" (number 2050. = "2.0K");
  check "10050 tokens" (number 10050. = "10.1K");
  check "1050000 tokens" (number 1050000. = "1.1M");
  check "1234567 tokens" (number 1234567. = "1.2M");
  (* --- collapse budgets pinned --- *)
  check "collapse lines ellipsis"
    (Tui_util.collapse_tool_output "a\nb\nc" 2 100 = ("a\nb…", true));
  check "collapse chars only"
    (Tui_util.collapse_tool_output "abcdef" 4 4 = ("abc…", true));
  check "collapse exact fit"
    (Tui_util.collapse_tool_output "ab\ncd" 2 5 = ("ab\ncd", false));
  check "collapse code points not units"
    (Tui_util.collapse_tool_output "😀😀😀" 4 2 = ("😀…", true));
  check "shell tail label"
    (Tui_util.collapse_shell_output "" "a\nb\nc" 2 100
     = ("", "(2 earlier lines)\nc", true));
  check "shell command only"
    (Tui_util.collapse_shell_output "$ ls" "" 10 1000
     = ("$ ls", "", false));
  (* --- titlecase ASCII word boundary --- *)
  check "titlecase hyphens and underscore"
    (Tui_util.titlecase "foo-bar_baz 2fast" = "Foo-Bar_baz 2fast");
  check "titlecase non-ascii is non-word"
    (Tui_util.titlecase "éclair" = "éClair");
  check "message titlecase agrees"
    (Tui_message.titlecase "éclair foo" = "éClair Foo");
  (* --- duration thresholds --- *)
  let duration = Tui_message.duration_ms in
  check "duration ms edge" (duration 999 = "999ms");
  check "duration second edge" (duration 1000 = "1.0s");
  check "duration 1.05 above tie" (duration 1050 = "1.1s");
  check "duration 2.05 below tie" (duration 2050 = "2.0s");
  check "duration exact tie" (duration 1250 = "1.3s");
  check "duration 59.999 rounds to 60.0s" (duration 59999 = "60.0s");
  check "duration minute edge" (duration 60000 = "1m 0s");
  check "duration hour edge" (duration 3600000 = "1h 0m");
  check "duration day edge" (duration 86400000 = "1d 0h")
