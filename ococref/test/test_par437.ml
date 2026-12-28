(* par437: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui plugins/sidebar_context.rs
   money/grouped/usage, subagents/tree.rs + routes/session/
   tools/subagent.rs cost gates, ui/diff.rs last_line,
   routes/session/form.rs view/field_view, mini footers/form.rs
   paint; sidebar limit/mcp/todo/footer, diffs tree/help/
   sources/base_branch/file_menu/keys and ui/form.rs rescanned
   without a further change. The form "1 of N" waiting count
   still needs the pending-form list the state does not carry,
   and the review scrollbox still counts fields, not the
   wrapped lines form.rs estimates).

   Gaps fixed:
   - money/grouped are the Rust casts, not Intl: -0 and NaN
     read $0.00, infinity/huge saturate the u64 cents, and
     grouped saturates i64. The sidebar tokens row groups the
     raw total, so it saturates at i64::MAX, not max_int.
   - subagent cost rows gate on finite (tree.rs/subagent.rs);
     an infinite cost showed "$∞".
   - cold_start needs the cache percent present: a prompt sum
     overflowing to infinity is not a cold start.
   - diff gutter width is ui/diff.rs last_line: a signed range
     ("@@ -+1000 +1 @@") starts no hunk yet widens the gutter;
     junk/overflow ranges drop the line, i64 addition wraps.
   - form present-but-empty rows show: metadata.message,
     external title/description and option descriptions take
     their row for Some("") (form.rs), in the session form,
     its mouse geometry, and mini's non-inline description. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par437: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* --- money/grouped (sidebar_context.rs) --- *)

let () =
  check "money zero" (Tui_util.money 0. = "$0.00");
  check "money -0" (Tui_util.money (-0.) = "$0.00");
  check "money NaN" (Tui_util.money Float.nan = "$0.00");
  check "money grouped cents" (Tui_util.money 1234.567 = "$1,234.57");
  check "money half cent up" (Tui_util.money 0.005 = "$0.01");
  check "money negative" (Tui_util.money (-1.5) = "-$1.50");
  check "money infinity saturates cents"
    (Tui_util.money Float.infinity = "$184,467,440,737,095,520.15");
  check "money huge saturates cents"
    (Tui_util.money 1e21 = "$184,467,440,737,095,520.15");
  check "grouped rounds" (Tui_util.grouped_float 12345.4 = "12,345");
  check "grouped negative" (Tui_util.grouped_float (-1234.5) = "-1,235");
  check "grouped NaN" (Tui_util.grouped_float Float.nan = "0");
  check "grouped saturates i64"
    (Tui_util.grouped_float 1e30 = "9,223,372,036,854,775,807");
  check "grouped saturates i64 low"
    (Tui_util.grouped_float (-1e30) = "-9,223,372,036,854,775,808")

(* --- sidebar tokens row groups the raw total --- *)

let () =
  let section sidebar =
    String.concat "\n"
      (Tui_sidebar.context_section ~color:false ~width:42 sidebar)
  in
  let huge =
    Tui_sidebar.create_sidebar ~tokens:max_int ~raw_tokens:1e30
      ~color_enabled:false ()
  in
  check "tokens row saturates i64"
    (contains (section huge) "9,223,372,036,854,775,807 tokens");
  let plain =
    Tui_sidebar.create_sidebar ~tokens:1200 ~raw_tokens:1200.4
      ~color_enabled:false ()
  in
  check "tokens row rounds raw" (contains (section plain) "1,200 tokens")

(* --- cold_start needs the cache percent (usage()) --- *)

let () =
  let model : Message.model_ref =
    { id = "m1"; providerID = "prov"; variant = None }
  in
  let tokens input output reasoning cache_read cache_write :
      Message.tokens =
    { input; output; reasoning; cache_read; cache_write }
  in
  let assistant usage =
    Message.assistant ~id:"msg_1" ~agent:"build" ~model ~tokens:usage []
  in
  (* prompt sum overflows, raw total finite via negative output *)
  let usage =
    Context_usage.of_messages ~cache_support:[ ("prov/m1", true) ]
      [ assistant (tokens 1e308 (-1e308) 0. 0. 1e308) ]
  in
  (match usage with
   | Some usage ->
       check "overflow prompt has no percent"
         (usage.cached_percent = None);
       check "overflow prompt is no cold start" (not usage.cold_start)
   | None -> check "usage present" false);
  let usage =
    Context_usage.of_messages ~cache_support:[ ("prov/m1", true) ]
      [ assistant (tokens 100. 10. 0. 0. 0.) ]
  in
  match usage with
  | Some usage -> check "plain cold start stands" usage.cold_start
  | None -> check "usage present" false

(* --- diff gutter minDigits (component/patch-diff.tsx;
   supersedes this line's cli-rs ui/diff.rs last_line, par452) --- *)

let () =
  let digits = Tui_util.diff_gutter_digits in
  check "plain hunk" (digits "@@ -1,2 +3,4 @@\n x\n" = 1);
  check "widest end" (digits "@@ -1,2 +3,999 @@\n x\n" = 4);
  check "signed old does not widen"
    (digits "@@ -+1000 +1 @@\n+x\n" = 1);
  check "signed count does not widen"
    (digits "@@ -1 +1,+999 @@\n" = 1);
  check "negative count does not widen"
    (digits "@@ -1000,-5 +1 @@\n" = 1);
  check "junk count drops line" (digits "@@ -1000,5x +1 @@\n" = 1);
  check "huge start exponent form"
    (digits "@@ -99999999999999999999 +1 @@\n" = 21);
  check "no closing drops line" (digits "@@ -1000 +1\n" = 1);
  check "floor is one" (digits "no hunks\n" = 1);
  check "crlf count parses" (digits "@@ -1 +1,999 @@\r\n+x\r\n" = 3);
  (* the gutter itself: the signed header is a context row in a
     one-digit gutter *)
  let rows =
    Tui_message.diff_lines ~color:false ~width:40 "@@ -+1000 +1 @@\n+x\n"
  in
  check "gutter not widened by signed range"
    (List.exists
       (fun row ->
         String.length row >= 3 && String.sub row 0 3 = "   "
         && not (String.length row >= 6 && String.sub row 0 6 = "      "))
       rows)

(* --- form present-but-empty rows (form.rs view/field_view) --- *)

let () =
  let session = Session.create_new ~title:"Root" () in
  Session.add_user session "hi";
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let lines view =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  let field description =
    Form_present.make_field ~key:"q" ~title:"Q"
      ~options:[ ("a", "A", description); ("b", "B", None) ]
      "string"
  in
  let with_desc =
    lines
      (Form_present.create_view ~title:"Ask"
         ~fields:[ field (Some "why") ])
  in
  let empty_desc =
    lines
      (Form_present.create_view ~title:"Ask"
         ~fields:[ field (Some "") ])
  in
  let no_desc =
    lines
      (Form_present.create_view ~title:"Ask" ~fields:[ field None ])
  in
  check "empty option description keeps its row"
    (List.length empty_desc = List.length with_desc);
  check "missing option description has no row"
    (List.length no_desc = List.length with_desc - 1);
  (* mini: an empty description that cannot fit inline (the
     label alone overflows) still takes its blank row *)
  let mini_lines description =
    let field =
      Form_present.make_field ~key:"q" ~title:"Q"
        ~options:
          [
            ( "a",
              String.make 70 'x',
              description );
            ("b", "B", None);
          ]
        "string"
    in
    Mini_live.form_view_lines ~width:60 ~height:24 ~mono:false
      (Form_present.create_view ~title:"Ask" ~fields:[ field ])
  in
  check "mini empty description keeps blank row"
    (List.length (mini_lines (Some ""))
     = List.length (mini_lines None) + 1)

let () = print_endline "test_par437 ok"
