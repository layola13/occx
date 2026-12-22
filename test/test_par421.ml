(* par421: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: mini/mono.ts + entry.body.ts + splash.ts,
   cli-rs mini theme.rs mono_text/mono_prefix/mono_tool_text/
   mono_snapshot, scrollback.rs entry_body, splash.rs exit,
   prompt/status.rs identity trim_end, tui routes/session/form.rs
   truncate; sidebar context/limit/mcp/todo/footer and the diff
   viewer tree/image/menu rescanned without a further change).

   Gaps fixed:
   - mini mono scrollback was not ASCII: assistant/reasoning now
     expand through mono_text (em dash "--", ellipsis "...",
     unknown "?"; the cli-rs table, so ballot boxes read "?"),
     static user/tool/system/error/summary entries and both
     splashes go through the snapshot cell map after wrapping
     (ellipsis ".", a wide glyph "? " keeping its two cells,
     box-drawing "-" / "|"), system/error take mono_prefix and
     tool text mono_tool_text (completed/patch/questions dot).
   - entry bodies keep leading newlines ahead of the user marker
     and the reasoning mark, "Thinking:" normalizes to one space
     before the trim_start-ed rest, and user/system/error trims
     are Rust str::trim (NBSP-only user text is no entry).
   - mono exit splash dropped the Continue row: the "[O]" mark
     is one row but the height is top + max(mark rows, 2), so
     Continue now sits under a blank mark cell.
   - trim_end before an ellipsis (mini statusline identity,
     session form tab label) used the JS whitespace set; the
     cli-rs surfaces trim the Rust White_Space set, so NEL is
     trimmed and FEFF is kept. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par421: " ^ name)

let check_eq name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par421: %s: expected %S, got %S" name expected actual)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let entry kind text = { Mini.kind; text; detail = "" }

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if text.[i] = '\x1b' then
        let rec skip j =
          if j < String.length text && text.[j] <> 'm' then skip (j + 1)
          else j + 1
        in
        go (skip i)
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let trimmed_lines ~width ~mono kind text =
  Mini.entry_lines ~width ~mono (entry kind text)
  |> List.map (fun line -> String.trim (strip_ansi line))

let () =
  (* --- mono_text / mono_prefix / mono_tool_text (theme.rs) --- *)
  check_eq "mono_text sample" "a -- b... \"q\" * ?\tx"
    (Mini.mono_text "a \u{2014} b\u{2026} \u{201c}q\u{201d} \u{2022} \u{2713}\tx");
  check_eq "mono_text arrows and nbsp" "up down -> <-  x"
    (Mini.mono_text "\u{2191} \u{2193} \u{2192} \u{2190} \u{a0}x");
  check_eq "mono_text ballot box is unknown in cli-rs" "?"
    (Mini.mono_text "\u{2610}");
  check_eq "mono_text control" "?" (Mini.mono_text "\r");
  check_eq "mono_prefix" "-> Skill" (Mini.mono_prefix "\u{2192} Skill" true);
  check_eq "mono_prefix off" "\u{2192} Skill"
    (Mini.mono_prefix "\u{2192} Skill" false);
  check_eq "mono_prefix star" "* run" (Mini.mono_prefix "\u{2731} run" true);
  check_eq "mono_tool questions" "2 questions - done"
    (Mini.mono_tool_text "2 questions \u{b7} done" true);
  check_eq "mono_tool completed" "read completed - a.ts"
    (Mini.mono_tool_text "read completed \u{b7} a.ts" true);
  check_eq "mono_tool patch" "patch - a.ts"
    (Mini.mono_tool_text "patch \u{b7} a.ts" true);
  check_eq "mono_tool plain dot stays" "read \u{b7} a.ts"
    (Mini.mono_tool_text "read \u{b7} a.ts" true);
  check_eq "mono_tool last separator" "x completed \u{b7} y - z"
    (Mini.mono_tool_text "x completed \u{b7} y \u{b7} z" true);
  (* --- mono_snapshot_text cell map --- *)
  check_eq "snapshot cells" "a.b-c-d-e|f-g"
    (Mini.mono_snapshot_text
       "a\u{2026}b\u{2014}c\u{b7}d\u{2500}e\u{2502}f\u{2192}g");
  check_eq "snapshot wide keeps two cells" "? ? x"
    (Mini.mono_snapshot_text "\u{4e2d}\u{6587}x");
  check_eq "snapshot ballot" "?" (Mini.mono_snapshot_text "\u{2611}");
  check_eq "snapshot ascii untouched" "plain [O] > -"
    (Mini.mono_snapshot_text "plain [O] > -");
  (* --- entry bodies --- *)
  check "user leading newlines"
    (trimmed_lines ~width:40 ~mono:false Mini.User "\n\nhello"
     = [ ""; ""; "\u{203a} hello" ]);
  check "user mono snapshot"
    (trimmed_lines ~width:40 ~mono:true Mini.User "wait \u{2026} \u{4e2d}"
     = [ "> wait . ?" ]);
  check "user nbsp only is no entry"
    (Mini.entry_lines ~width:40 ~mono:false (entry Mini.User "\u{a0}") = []);
  check "reasoning thinking normalized"
    (trimmed_lines ~width:40 ~mono:false Mini.Reasoning
       "\nThinking:   deep thought"
     = [ ""; "Thinking: deep thought" ]);
  check "reasoning mono expands"
    (trimmed_lines ~width:40 ~mono:true Mini.Reasoning
       "Thinking: wait \u{2014} \u{2026}"
     = [ "Thinking: wait -- ..." ]);
  check "reasoning redacted stripped"
    (trimmed_lines ~width:40 ~mono:false Mini.Reasoning "[REDACTED]hm"
     = [ "hm" ]);
  check "assistant mono expands"
    (trimmed_lines ~width:40 ~mono:true Mini.Assistant
       "wait \u{2014} \u{2026} caf\u{e9}"
     = [ "wait -- ... caf?" ]);
  check "assistant non-mono untouched"
    (trimmed_lines ~width:40 ~mono:false Mini.Assistant "wait \u{2026}"
     = [ "wait \u{2026}" ]);
  check "system mono prefix"
    (trimmed_lines ~width:40 ~mono:true Mini.System
       "  \u{2192} Skill \"x\"  "
     = [ "-> Skill \"x\"" ]);
  check "error mono prefix and trim"
    (trimmed_lines ~width:40 ~mono:true Mini.Error_entry
       " \u{2716} broke \u{2026} "
     = [ "! broke ." ]);
  check "tool mono completed"
    (trimmed_lines ~width:40 ~mono:true Mini.Tool "read completed \u{b7} a.ts"
     = [ "read completed - a.ts" ]);
  check "summary mono snapshot"
    (trimmed_lines ~width:40 ~mono:true Mini.Summary "Build - caf\u{e9} - 1s"
     = [ "Build - caf? - 1s" ]);
  (* --- splashes in mono --- *)
  let session =
    Session.create ~title:"caf\u{e9} \u{4e2d}\u{6587}" "ses_par421"
  in
  let state =
    Mini.create
      ~options:
        {
          Mini.default_options with
          mono = true;
          directory = "/tmp/caf\u{e9}";
          version = "2.6.6";
        }
      session
  in
  let exit_lines = Mini.exit_splash_lines ~width:80 state in
  check "mono exit splash rows" (List.length exit_lines = 3);
  check "mono exit session snapshot"
    (contains (List.nth exit_lines 1) "Session  caf? ?");
  check "mono exit continue row"
    (contains (List.nth exit_lines 2) "Continue opencode mini -s ses_par421");
  check "mono exit continue indented to body"
    (String.sub (List.nth exit_lines 2) 0 5 = "     ");
  let entry_lines = Mini.entry_splash_lines ~width:80 state in
  check "mono entry splash snapshot"
    (contains (List.nth entry_lines 1) "[O] oc mini"
    && contains (List.nth entry_lines 1) "caf?"
    && not (contains (List.nth entry_lines 1) "\u{e9}"));
  (* --- trim_end whitespace set (Rust, not JS) --- *)
  check_eq "form label trims NEL" "abc\u{2026}"
    (Form_present.truncate_label 5 "abc\u{85}wxyz");
  check_eq "form label keeps FEFF" "abc\u{feff}\u{2026}"
    (Form_present.truncate_label 5 "abc\u{feff}wxyz");
  check_eq "form label trims NBSP" "abc\u{2026}"
    (Form_present.truncate_label 5 "abc\u{a0}wxyz");
  let groups =
    Mini.footer_statusline_policy ~width:20 ~mono:false
      ~status:("esc stop", None)
      ~model:("abcdefgh\u{feff}ijklm", None) ()
  in
  check_eq "identity keeps FEFF before ellipsis"
    "esc stop \u{b7} abcdefgh\u{feff}\u{2026}"
    (Mini.statusline_text ~mono:false groups);
  print_endline "test_par421 ok"
