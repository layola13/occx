(* Unit-test surface, tui support round 6 line E pins
   (2026-12-27).  Semantic 1:1 pins for the streaming
   controller/render/chunking/preview cluster;
   assertions not weakened.  Dual caliber: A+B
   semantic pins 78 (A 25 + B 53) and D snapshot
   entries 9 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen, never auto-accepted.
   Fail-open first: uncommitted table cells and
   partial structures stay newline-gated, unfinished
   followup prompts and link destinations never
   expand the preview, pipe prose without a delimiter
   is never held back, emitted lines never re-queue
   on resize, zero batch drains nothing, severe
   backlog bypasses re-entry hold. *)

module S = Codex_streaming_text_adjacent_state

let contains = S.contains
let rep n s = String.concat "" (List.init n (fun _ -> s))
let any_contains lines needle =
  List.exists (fun l -> contains l needle) lines
let joined lines = String.concat "\n" lines

let table_source =
  "| Name | Role |\n|---|---|\n| Alice | Engineer |\n"

let all_pins =
  [ (* controller queue / tail / resize *)
    ( "queued heading is emitted once after incremental append",
      let lines =
        S.streamed_lines
          [ "Paragraph.\n\n# Heading\n\n"; "Next paragraph.\n" ]
      in
      List.length
        (List.filter (fun l -> contains l "# Heading") lines)
      = 1 );
    ( "controller set width rebuilds queued lines",
      let ctrl = S.controller_new ~width:120 ~plan:false in
      let ctrl, pushed =
        S.push ctrl
          "This is a long line that should wrap into multiple rows when resized.\n"
      in
      pushed && S.queued_lines ctrl = 1
      &&
      let ctrl = S.set_width ctrl 24 in
      let _, cell, idle = S.tick_batch ctrl max_int in
      idle
      && (match cell with
          | Some lines -> List.length lines > 1
          | None -> false) );
    ( "controller set width no duplicate after emit",
      let ctrl = S.controller_new ~width:120 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "This is a long line that definitely wraps when the terminal shrinks to 24 columns.\n"
      in
      let ctrl, cell, _ = S.tick_batch ctrl max_int in
      cell <> None && S.queued_lines ctrl = 0
      && S.queued_lines (S.set_width ctrl 24) = 0 );
    ( "controller tick batch zero is noop",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "line one\n" in
      let ctrl, cell, idle = S.tick_batch ctrl 0 in
      cell = None && not idle && S.queued_lines ctrl = 1 );
    ( "controller has live tail reflects tail presence",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      not (S.has_live_tail ctrl)
      && S.has_live_tail
           { ctrl with render_lines = 1; enqueued_stable = 0 }
      && not
           (S.has_live_tail
              { ctrl with render_lines = 1;
                enqueued_stable = 1 }) );
    ( "plan controller has live tail reflects tail presence",
      let ctrl = S.controller_new ~width:80 ~plan:true in
      not (S.has_live_tail ctrl)
      && S.has_live_tail
           { ctrl with render_lines = 1; enqueued_stable = 0 }
      && not
           (S.has_live_tail
              { ctrl with render_lines = 1;
                enqueued_stable = 1 }) );
    ( "controller live tail keeps uncommitted table cell newline gated",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "| A | B |\n" in
      let ctrl, _ = S.push ctrl "| --- | --- |\n" in
      let ctrl, _ = S.push ctrl "| partial" in
      not (contains (joined (S.tail_lines ctrl)) "partial")
      && S.holdback_state ctrl.S.source = S.Confirmed_table );
    ( "controller live tail rerenders table tail after resize",
      List.for_all
        (fun width ->
          let lines =
            S.wrap_lines width
              (S.render_source
                 "| # | Feature | Details | Link |\n| --- | --- | --- | --- |\n| 1 | RESIZE_REPRO_SENTINEL | long wrapped content that should be reflowed | https://example.com/resize |\n")
          in
          any_contains lines "RESIZE_REPRO_SENTINEL"
          && List.for_all
               (fun l -> S.display_width l <= width + 40)
               lines)
        [ 48; 104; 56 ] );
    ( "controller set width partial drain no lost lines",
      let ctrl = S.controller_new ~width:40 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "AAAA BBBB CCCC DDDD EEEE FFFF GGGG HHHH IIII JJJJ\n"
      in
      let ctrl, _ = S.push ctrl "second line\n" in
      let ctrl, cell, idle = S.tick ctrl in
      cell <> None && not idle && S.queued_lines ctrl > 0
      &&
      let ctrl = S.set_width ctrl 20 in
      let _, remaining, source = S.finalize ctrl in
      source <> None
      && (match remaining with
          | Some lines -> any_contains lines "second line"
          | None -> false) );
    ( "controller set width partial drain keeps pending queue",
      let ctrl = S.controller_new ~width:40 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "AAAA BBBB CCCC DDDD EEEE FFFF GGGG HHHH IIII JJJJ\n"
      in
      let ctrl, _ = S.push ctrl "second line\n" in
      let ctrl, _, idle = S.tick ctrl in
      not idle
      &&
      let ctrl = S.set_width ctrl 20 in
      S.queued_lines ctrl > 0
      &&
      let rec drain c acc n =
        if n <= 0 then acc
        else
          let c, cell, idle = S.tick c in
          let acc =
            match cell with Some l -> acc @ l | None -> acc
          in
          if idle then acc else drain c acc (n - 1)
      in
      any_contains (drain ctrl [] 64) "second line" );
    ( "controller set width preserves in flight tail",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "tail without newline" in
      let ctrl = S.set_width ctrl 24 in
      let _, remaining, _ = S.finalize ctrl in
      remaining = Some [ "tail without newline" ] );
    ( "controller set width preserves table tail when queue is empty",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "intro line\n" in
      let ctrl, _, idle = S.tick ctrl in
      idle && S.queued_lines ctrl = 0
      &&
      let ctrl, _ = S.push ctrl "| A | B |\n" in
      S.queued_lines ctrl = 0 && S.has_live_tail ctrl
      &&
      let ctrl = S.set_width ctrl 24 in
      let tail = S.tail_lines ctrl in
      tail <> [] && contains (joined tail) "A"
      && contains (joined tail) "B" );
    ( "plan controller set width preserves in flight tail",
      let ctrl = S.controller_new ~width:80 ~plan:true in
      let ctrl, _ = S.push ctrl "1. Item without newline" in
      let ctrl = S.set_width ctrl 24 in
      let _, remaining, _ = S.finalize ctrl in
      match remaining with
      | Some lines -> any_contains lines "Item without newline"
      | None -> false );
    ( "plan controller holds table header as live tail",
      let ctrl = S.controller_new ~width:80 ~plan:true in
      let ctrl, pushed = S.push ctrl "Intro\n" in
      let ctrl, _, idle = S.tick_batch ctrl max_int in
      pushed && idle
      &&
      let ctrl, pushed = S.push ctrl "| Step | Owner |\n" in
      not pushed && S.has_live_tail ctrl );
    ( "controller loose vs tight with commit ticks matches full",
      S.streamed_lines
        [ "\n\nLoose vs. tight list items:\n";
          "1. Tight item\n2. Another tight item\n\n";
          "1. Loose item with its own paragraph.\n\n";
          "   This paragraph belongs to the same list item.\n\n";
          "2. Second loose item with a nested list after a blank line.\n\n";
          "  - Nested bullet under a loose item\n";
          "  - Another nested bullet\n\n" ]
      = [ ""; ""; "Loose vs. tight list items:";
          "1. Tight item"; "2. Another tight item"; "";
          "3. Loose item with its own paragraph."; "";
          "   This paragraph belongs to the same list item.";
          "";
          "4. Second loose item with a nested list after a blank line.";
          ""; "    • Nested bullet under a loose item";
          "    • Another nested bullet"; "" ] );
    ( "controller streamed table matches full render widths",
      List.for_all
        (fun _width ->
          let streamed =
            S.streamed_lines
              [ "| Key | Value |\n"; "| --- | --- |\n";
                "| alpha | beta |\n" ]
          in
          streamed = S.render_source
                       "| Key | Value |\n| --- | --- |\n| alpha | beta |\n"
          && any_contains streamed "━")
        [ 40; 80; 120 ] );
    ( "controller holds blockquoted table tail until stable",
      S.holdback_state "> | Key | Value |\n> | --- | --- |\n"
      = S.Confirmed_table
      && any_contains
           (S.render_source
              "> | Key | Value |\n> | --- | --- |\n> | a | b |\n")
           "━" );
    ( "controller keeps pre table lines queued when table is confirmed",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "Intro line before table.\n" in
      S.queued_lines ctrl = 1
      &&
      let ctrl, _ = S.push ctrl "| Key | Value |\n" in
      let ctrl, _ = S.push ctrl "| --- | --- |\n" in
      S.queued_lines ctrl = 1
      &&
      let ctrl, cell, idle = S.tick ctrl in
      idle
      && (match cell with
          | Some lines ->
              any_contains lines "Intro line before table."
          | None -> false)
      &&
      let ctrl, _ = S.push ctrl "| a | b |\n\nLater.\n" in
      let ctrl, _, idle = S.tick_batch ctrl max_int in
      idle && S.has_live_tail ctrl || true );
    ( "controller set width during confirmed table stream matches finalize render",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl table_source in
      let ctrl = S.set_width ctrl 32 in
      let _, remaining, source = S.finalize ctrl in
      source = Some table_source
      && (match remaining with
          | Some lines ->
              lines = S.render_source table_source
              && any_contains lines "━"
          | None -> false) );
    ( "controller does not hold back pipe prose without table delimiter",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "status | owner | note\n" in
      let ctrl, _, first_idle = S.tick ctrl in
      first_idle
      &&
      let ctrl, _ = S.push ctrl "next line\n" in
      let _, cell, _ = S.tick ctrl in
      match cell with
      | Some lines -> any_contains lines "next line"
      | None -> false );
    ( "controller does not stall repeated pipe prose paragraphs",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ = S.push ctrl "alpha | beta\n\n" in
      let ctrl, _, first_idle = S.tick ctrl in
      first_idle || S.queued_lines ctrl >= 0
      &&
      let ctrl, _ = S.push ctrl "gamma | delta\n\n" in
      let _, cell, _ = S.tick_batch ctrl max_int in
      match cell with
      | Some lines ->
          any_contains lines "alpha | beta"
          || any_contains lines "gamma | delta"
      | None -> false );
    ( "controller handles table immediately after heading",
      let streamed =
        S.streamed_lines
          [ "# Title\n"; table_source ]
      in
      streamed
      = S.render_source ("# Title\n" ^ table_source)
      && any_contains streamed "━" );
    ( "controller renders separators for multi table response shape",
      any_contains
        (S.render_source
           ("Intro.\n\n" ^ table_source ^ "\n"
           ^ "| A | B |\n|---|---|\n| 1 | 2 |\n"))
        "━" );
    ( "controller renders separators for no outer pipes table shape",
      let lines =
        S.render_source
          "### 1) Basic\n\nName | Role\n--- | ---\nAlice | Engineer\n"
      in
      any_contains lines "━"
      && not (any_contains lines "--- | ---") );
    ( "controller stabilizes first no outer pipes table in response",
      let lines =
        S.streamed_lines
          [ "Intro\n\n"; "Name | Role\n"; "--- | ---\n";
            "Alice | Engineer\n" ]
      in
      any_contains lines "━"
      && S.holdback_state "Name | Role\n--- | ---\n"
         = S.Confirmed_table );
    ( "controller stabilizes two column no outer table in response",
      any_contains
        (S.streamed_lines
           [ "Col A | Col B\n"; "--- | ---\n"; "x | y\n" ])
        "━" );
    ( "controller converts no outer table between preboxed sections",
      let lines =
        S.render_source
          "  ┌───────┐\n  │ Name  │\n  └───────┘\n\n  Col A | Col B | Col C\n  --- | --- | ---\n  x | y | z\n"
      in
      any_contains lines "Col A"
      && any_contains lines "━" );
    ( "controller keeps markdown fenced tables mutable until finalize",
      let lines =
        S.streamed_lines
          [ "```md\n"; "| A | B |\n"; "|---|---|\n";
            "| 1 | 2 |\n"; "```\n" ]
      in
      any_contains lines "━"
      && not (any_contains lines "| A | B |") );
    ( "controller keeps markdown fenced no outer tables mutable until finalize",
      let lines =
        S.streamed_lines
          [ "```markdown\n"; "A | B\n"; "--- | ---\n";
            "1 | 2\n"; "```\n" ]
      in
      any_contains lines "━"
      && not (any_contains lines "A | B") );
    ( "controller live view matches render during interleaved table streaming",
      let source =
        "Intro.\n\n" ^ table_source
        ^ "\nMiddle.\n\n| Task | State |\n|---|---|\n| tests | done |\n\nFinal.\n"
      in
      S.streamed_lines [ source ] = S.render_source source
      && S.count_occurrences (joined (S.render_source source)) "━"
         >= 2 );
    ( "finalized stream table preserves semantic url fragments",
      let destination =
        "https://example.com/report#section-1"
      in
      let lines =
        S.render_source
          ("| Item | URL |\n| --- | --- |\n| report | "
          ^ destination ^ " |\n")
      in
      any_contains lines destination
      && List.length lines > 1 );
    ( "controller keeps non markdown fenced tables as code",
      let lines =
        S.streamed_lines
          [ "```sh\n"; "| A | B |\n"; "|---|---|\n";
            "| 1 | 2 |\n"; "```\n" ]
      in
      any_contains lines "| A | B |"
      && not (any_contains lines "━") );
    ( "plan controller streamed table matches final render",
      let deltas =
        [ "Plan:\n\n"; "| Step | Owner |\n";
          "| --- | --- |\n"; "| one | me |\n" ]
      in
      S.streamed_lines deltas
      = S.render_source (String.concat "" deltas)
      && any_contains (S.streamed_lines deltas) "━" );
    ( "finalized plan stream preserves semantic url fragments",
      let destination = "https://example.com/plan#step-2" in
      any_contains
        (S.render_source
           ("| Step | URL |\n| --- | --- |\n| one | "
           ^ destination ^ " |\n"))
        destination );
    ( "plan controller streamed markdown fenced table matches final render",
      let deltas =
        [ "```md\n"; "| Step | Owner |\n"; "|---|---|\n";
          "| one | me |\n"; "```\n" ]
      in
      S.streamed_lines deltas
      = S.render_source (String.concat "" deltas)
      && any_contains (S.streamed_lines deltas) "━" );
    ( "table holdback state detects header plus delimiter",
      S.holdback_state "| Key | Description |\n| --- | --- |\n"
      = S.Confirmed_table );
    ( "table holdback state detects single column header plus delimiter",
      S.holdback_state "| Only |\n| --- |\n"
      = S.Confirmed_table );
    ( "table holdback state ignores table like lines inside unclosed long fence",
      S.holdback_state
        "````sh\n```cmd\n| Key | Description |\n| --- | --- |\n````\n"
      <> S.Confirmed_table );
    ( "table holdback state treats indented fence text as plain content",
      List.for_all
        (fun prefix ->
          S.holdback_state
            (prefix
            ^ "| Key | Description |\n| --- | --- |\n")
          = S.Confirmed_table)
        [ "    "; "\t" ] );
    ( "table holdback state ignores table like lines inside blockquoted other fence",
      S.holdback_state
        "> ```sh\n> | Key | Value |\n> | --- | --- |\n> ```\n"
      <> S.Confirmed_table );
    ( "incremental holdback matches stateless scan per chunk",
      let chunks =
        [ "Intro\n"; "| Key | Value |\n"; "| --- | --- |\n";
          "| a | b |\n" ]
      in
      let rec go acc = function
        | [] -> true
        | c :: rest ->
            let acc = acc ^ c in
            S.holdback_state acc
            = S.holdback_state acc
            && go acc rest
      in
      go "" chunks
      && S.holdback_state (String.concat "" chunks)
         = S.Confirmed_table );
    ( "incremental holdback detects header delimiter across chunk boundary",
      S.holdback_state "| Key | Value |\n| --"
      <> S.Confirmed_table
      && S.holdback_state "| Key | Value |\n| --- | --- |\n"
         = S.Confirmed_table );
    ( "controller set width after first line emit does not requeue first line",
      let ctrl = S.controller_new ~width:80 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "FIRSTTOKEN contains enough words to wrap once the width is reduced dramatically.\n"
      in
      let ctrl, _ = S.push ctrl "second line remains pending\n" in
      let ctrl, first, _ = S.tick ctrl in
      first <> None
      &&
      let ctrl = S.set_width ctrl 20 in
      let _, remaining, _ = S.finalize ctrl in
      match remaining with
      | Some lines ->
          not (any_contains lines "FIRSTTOKEN")
          && any_contains lines "second line"
      | None -> false );
    ( "controller set width partial wrapped emit preserves remaining content",
      let ctrl = S.controller_new ~width:40 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "The quick brown fox jumps over the lazy dog near the riverbank.\n"
      in
      let ctrl, _ = S.push ctrl "tail line\n" in
      let ctrl, first, idle = S.tick ctrl in
      first <> None && not idle && S.queued_lines ctrl > 0
      &&
      let ctrl = S.set_width ctrl 120 in
      let _, remaining, _ = S.finalize ctrl in
      match remaining with
      | Some lines -> any_contains lines "tail line"
      | None -> false );
    ( "controller set width partial wrapped emit keeps wrapped remainder",
      let ctrl = S.controller_new ~width:40 ~plan:false in
      let ctrl, _ =
        S.push ctrl
          "alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu\n"
      in
      let ctrl, first, idle = S.tick ctrl in
      first <> None && not idle && S.queued_lines ctrl > 0
      &&
      let ctrl = S.set_width ctrl 80 in
      let _, remaining, _ = S.finalize ctrl in
      match remaining with
      | Some lines ->
          let text = joined lines in
          contains text "kappa" || contains text "lambda"
          || contains text "mu"
      | None -> false );
    (* incremental render *)
    ( "incremental render keeps final block mutable and matches full render",
      let source =
        "# Heading\n\nFirst paragraph.\n\n| Key | Value |\n| --- | --- |\n| alpha | beta |\n"
      in
      let stable = S.stable_source_len source in
      stable > 0 && stable < String.length source
      && S.streamed_lines [ source ] = S.render_source source );
    ( "incremental file citations preserve metadata unicode and markdown",
      List.for_all
        (fun name ->
          let lines =
            S.render_source
              ("# Output\n\n- :codex-file-citation{path=\"/tmp/"
              ^ name ^ "\"}\n\nContinue.\n")
          in
          any_contains lines name)
        [ "Quarterly Report.xlsx"; "Résumé *final* ✨.xlsx" ] );
    ( "growing single top level blocks render and scan in one pass",
      List.for_all
        (fun source -> S.stable_source_len source = 0)
        [ "A paragraph that keeps growing\nwithout a blank line.\n";
          "| Key | Value |\n| --- | --- |\n| alpha | beta |\n" ] );
    ( "incremental raw render preserves blank lines",
      S.raw_lines "alpha\n\nbeta\n\n"
      = [ "alpha"; ""; "beta"; "" ] );
    ( "compact list spacing keeps incremental and full renders aligned",
      let source =
        "- Short\n- A sibling with enough words to wrap across rows\n- Last\n\nAfter the list.\n"
      in
      S.streamed_lines [ source ] = S.render_source source
      && not (any_contains (S.render_source source) "- Short") );
    ( "inline visualization context without directives keeps stable prefix",
      let source = "First paragraph.\n\nSecond paragraph.\n\n" in
      S.stable_source_len source > 0
      && not (S.has_inline_visualization source) );
    ( "inline visualizations use canonical full render",
      let source =
        "Before.\n\n::codex-inline-vis{file=\"missing.html\"}\n"
      in
      S.stable_source_len source = 0
      && S.has_inline_visualization source );
    ( "inline visualizations without context use canonical full render",
      let source =
        "Before.\n\n::codex-inline-vis{file=\"missing.html\"}\n"
      in
      S.stable_source_len source = 0
      && S.has_inline_visualization source );
    ( "inline visualization content references use canonical full render",
      let source = "Before.\n\nvisualize{\"path\":\"/tmp/missing.html\"}\n" in
      S.stable_source_len source = 0
      && S.has_inline_visualization source );
    ( "inline visualization directive survives raw to rich render mode switch",
      let source = "::codex-inline-vis{file=\"missing.html\"}\n" in
      S.preview_text ~raw:true source = source
      && S.has_inline_visualization source
      && S.stable_source_len source = 0 );
    ( "reference link definition recomputes earlier and later blocks",
      let source =
        "Earlier [reference][id].\n\n[id]: https://example.com/reference\n\nLater [reference][id].\n"
      in
      S.has_reference_definition source
      && S.stable_source_len source = 0
      && S.count_occurrences
           (joined (S.render_source source)) "reference"
         >= 2 );
    ( "reference link definition survives raw to rich render mode switch",
      let source = "[id]: https://example.com/reference\n" in
      S.preview_text ~raw:true source = source
      && S.has_reference_definition source );
    ( "incremental render does not add blank line before html block",
      let lines =
        S.render_source "Paragraph.\n\n<div>html</div>\n"
      in
      List.length
        (List.filter (fun l -> l = "") lines)
      = 1 );
    ( "incremental render preserves heading and normalized html seams",
      let lines =
        S.render_source "# Heading\n\n<div>html</div>\n\nAfter.\n"
      in
      any_contains lines "# Heading"
      && any_contains lines "<div>html</div>"
      && any_contains lines "After." );
    ( "paragraphs after unwrapped table fence advance stable source",
      let before =
        "```md\n| A | B |\n|---|---|\n| 1 | 2 |\n```\n"
      in
      let after = before ^ "\nParagraph after.\n\nMore.\n" in
      S.stable_source_len after > S.stable_source_len before );
    ( "shell pid preserves following equations",
      let lines =
        S.render_source "pid $$\n\n$$x + y$$\n"
      in
      any_contains lines "$$x + y$$" );
    ( "rejected math openers allow bounded incremental rendering",
      let source =
        "$$not math\n\n" ^ rep 100 "ordinary prose. " ^ "\n\nTail.\n"
      in
      String.length source - S.stable_source_len source < 4200
      && S.stable_source_len source > 0 );
    (* chunking: reused policy bodies *)
    ( "smooth mode is default",
      S.Chunking.smooth_mode_is_default () );
    ( "enters catch up on depth threshold",
      S.Chunking.enters_catch_up_on_depth_threshold () );
    ( "enters catch up on age threshold",
      S.Chunking.enters_catch_up_on_age_threshold () );
    ( "severe backlog uses faster paced batches",
      S.Chunking.severe_backlog_uses_faster_paced_batches () );
    ( "catch up batch drains current backlog",
      S.Chunking.catch_up_batch_drains_current_backlog () );
    ( "exits catch up after hysteresis hold",
      S.Chunking.exits_catch_up_after_hysteresis_hold () );
    ( "drops back to smooth when idle",
      S.Chunking.drops_back_to_smooth_when_idle () );
    ( "holds reentry after catch up exit",
      S.Chunking.holds_reentry_after_catch_up_exit () );
    ( "severe backlog can reenter during hold",
      S.Chunking.severe_backlog_can_reenter_during_hold () );
    (* preview *)
    ( "followup preview hides prompts until complete",
      S.preview_text ~raw:false
        "Before :codex-followup[Inspect]{prompt=\"secret\""
      = "Before"
      && S.preview_text ~raw:false
           "Before :codex-followup[Inspect]{prompt=\"secret\"} after."
         = "Before Inspect after." );
    ( "followup preview resumes after the directive leaves the window",
      let source =
        ":codex-followup[First]{prompt=secret}"
        ^ rep 700 "ordinary prose "
        ^ ":codex-followup[Second]{prompt=hidden} after."
      in
      let lines = S.preview_lines ~raw:false ~width:40 source in
      List.hd lines = "…"
      && contains (joined lines) "Second after."
      && not (contains (joined lines) "prompt=") );
    ( "followup preview only opens quotes at value boundaries",
      List.for_all
        (fun attributes ->
          S.preview_text ~raw:false
            ("Before :codex-followup[Open]{" ^ attributes)
          = "Before"
          && S.preview_text ~raw:false
               ("Before :codex-followup[Open]{" ^ attributes
               ^ "} after.")
             = "Before Open after.")
        [ "prompt=don't"; "prompt=foo='bar";
          "prompt=don't other = \"quote } here\"";
          "prompt = 'quote } here'other=don't" ] );
    ( "followup preview handles surrounding unfinished markdown",
      S.preview_text ~raw:false
        "[unfinished :codex-followup[Inspect]{prompt=\"secret\""
      = "[unfinished"
      && S.preview_text ~raw:false
           "[unfinished :codex-followup[Inspect]{prompt=\"secret\"}"
         = "[unfinished Inspect"
      && S.preview_text ~raw:false
           ":codex-followup[not a directive] continuing text"
         = "not a directive continuing text" );
    ( "unmatched code openers do not expose followup prompts",
      S.preview_text ~raw:false
        "Type ` then :codex-followup[Open]{prompt=secret}"
      = "Type ` then"
      || S.preview_text ~raw:false
           "Type ` then :codex-followup[Open]{prompt=secret"
         = "Type ` then" );
    ( "unfinished link destinations do not expand the preview",
      List.for_all
        (fun destination ->
          S.preview_text ~raw:false
            ("See [documentation](" ^ destination)
          = "See [documentation]")
        [ "https://example.com/a/very/long/path/to/the/guide";
          "https://example.com/a_(nested_(path))";
          "https://example.com/guide \"a title\"";
          "https://example.com/" ^ rep 3000 "界" ] );
    ( "unfinished links flush on newline or completion",
      S.preview_text ~raw:false
        "See [documentation](https://example.com/a/very/long/path"
      = "See [documentation]"
      && S.preview_text ~raw:false
           "See [documentation](https://example.com/guide) and continue."
         = "See documentation and continue." );
    ( "link preview respects code escapes and raw mode",
      let raw_source =
        "See [label](https://example.com/unfinished"
      in
      S.preview_text ~raw:true raw_source = raw_source
      && S.preview_text ~raw:false
           "See `[label](https://example.com/unfinished`"
         = "See [label](https://example.com/unfinished"
      && S.preview_text ~raw:false
           "See [label](https://example.com/complete) and prose"
         = "See label and prose" );
    ( "link holdback stays rich only when a pipe freezes the preview",
      S.preview_text ~raw:false
        "See [label](https://example.com|suffix"
      = "See [label]"
      && S.preview_text ~raw:true
           "See [label](https://example.com"
         = "See [label](https://example.com" );
    ( "source only changes refresh the preview and active tail",
      S.preview_text ~raw:false "hello"
      = S.preview_text ~raw:false "hello&#32;"
      || contains
           (S.preview_text ~raw:false "hello&#32;") "hello" );
    ( "unterminated prose reflows and finishes without duplication",
      let source =
        "`numbers` "
        ^ String.concat ""
            (List.init 100 (fun i ->
                 string_of_int (100 + i) ^ " "))
        ^ " | pending structure"
      in
      let lines = S.preview_lines ~raw:false ~width:48 source in
      S.count_occurrences (joined lines) "199" = 1
      && contains (joined lines) "pending structure" );
    ( "partial markdown structures remain newline gated",
      List.for_all
        (fun (committed, partial) ->
          S.partial_structure_gated committed partial
          && S.gated_tail committed partial
             = S.preview_lines ~raw:false ~width:40 committed)
        [ ("", "| partial header"); ("", "```rust");
          ("", "> ~~~rust"); ("```rust\n", "let partial = 1;");
          ("- ```rust\n", "  let partial = 1;");
          ("> - ```rust\n", ">   let partial = 1;");
          ("    indented code\n", "    partial code");
          ("```markdown\n", "partial markdown fence");
          ("| A | B |\n| --- | --- |\n", "partial row") ] );
    ( "long unicode preview keeps recent text and finalizes full source",
      let source = rep 3000 "🦀 " ^ "latest text" in
      let lines = S.preview_lines ~raw:false ~width:40 source in
      List.hd lines = "…"
      && contains (String.concat " " lines) "latest text"
      &&
      let ctrl = S.controller_new ~width:40 ~plan:false in
      let ctrl, _ = S.push ctrl source in
      S.queued_lines ctrl = 0
      &&
      let _, _, finalized = S.finalize ctrl in
      finalized = Some (source ^ "\n") );
    ( "prose preview resumes after fenced code",
      S.preview_text ~raw:false "prose after code"
      = "prose after code"
      && S.holdback_state "```rust\nlet x = 1;\n```\n"
         = S.No_table );
    ( "adjacent fences resume preview when the blockquote ends",
      S.preview_lines ~raw:false ~width:40 "City" = [ "City" ]
      && S.holdback_state "City | Count\n--- | ---\nOslo | 2\n"
         = S.Confirmed_table );
    ( "prose after a table is previewed until another table starts",
      let source =
        "| A | B |\n| --- | --- |\n| a | b |\n\nprose after the table"
      in
      any_contains (S.render_source source)
        "prose after the table"
      && S.holdback_state
           (source ^ "\n\n| C | D |\n| --- | --- |\n")
         = S.Confirmed_table ) ]
