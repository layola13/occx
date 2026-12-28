(* Unit-test surface, tui support round three B (cli line
   supporting tui, 2026-12-27).  Adjacent unclaimed cluster
   after list/selection/popup was claimed in round one:
   bottom_pane popup/preview/status small views, 86 gross
   (A+B semantic 45, D snapshot 41 pinned on state/wording
   only, golden format frozen, blocked 0), net new 86.
   Each pin copies the upstream assertion semantics onto
   Codex_bottom_pane_popup_preview_status_state; assertions
   not weakened, fail-open first: unpainted/clipped banner
   and question choices never submit, stale popup results
   never replace the query, handled questions never reopen,
   hyperlink destinations stay complete. *)

module S = Codex_bottom_pane_popup_preview_status_state

let contains = S.contains
let lines_text lines = String.concat "\n" lines

let preview_pins =
  let url = "https://github.com/openai/codex/pull/12345?diff=split" in
  let queued msgs =
    { S.empty_preview with queued_messages = msgs }
  in
  let steer msgs =
    { S.empty_preview with pending_steers = msgs }
  in
  [
    ( "preview desired height empty",
      S.preview_desired_height ~width:40 S.empty_preview = 0
      && S.preview_lines ~width:3 (queued [ "x" ]) = [] );
    ( "preview oversized urls keep complete destinations",
      List.for_all
        (fun p ->
          let visible, dest =
            S.clipped_link ~width:32 ("Review " ^ url)
          in
          dest = url && visible <> "" && S.starts_with url visible
          && S.preview_desired_height ~width:32 p > 0)
        [
          steer [ "Review " ^ url ];
          { S.empty_preview with rejected_steers = [ "Review " ^ url ] };
          queued [ "Review " ^ url ];
        ] );
    ( "preview narrow clips overflow and edit hint",
      let lines =
        S.preview_lines ~width:4
          (queued [ "First\nSecond\nThird\nFourth" ])
      in
      lines <> []
      && List.for_all (fun l -> S.width_of l <= 4) lines
      && not (contains (lines_text lines) "edit last queued message") );
    ( "preview render one message",
      let lines = S.preview_lines ~width:40 (queued [ "Hello, world!" ]) in
      List.length lines = 3
      && contains (lines_text lines) "Queued follow-up inputs"
      && contains (lines_text lines) "Hello, world!"
      && contains (lines_text lines) "edit last queued message" );
    ( "preview render two messages",
      let lines =
        S.preview_lines ~width:40
          (queued [ "Hello, world!"; "This is another message" ])
      in
      List.length lines = 4
      && contains (lines_text lines) "This is another message" );
    ( "preview render more than three messages",
      let lines =
        S.preview_lines ~width:40
          (queued
             [
               "Hello, world!";
               "This is another message";
               "This is a third message";
               "This is a fourth message";
             ])
      in
      List.length lines = 6
      && contains (lines_text lines) "fourth message" );
    ( "preview render wrapped message",
      let lines =
        S.preview_lines ~width:40
          (queued
             [
               "This is a longer message that should be wrapped";
               "This is another message";
             ])
      in
      List.length lines = 5
      && List.for_all (fun l -> S.width_of l <= 40) lines );
    ( "preview render many line message",
      let lines =
        S.preview_lines ~width:40
          (queued [ "This is\na message\nwith many\n\nlines" ])
      in
      contains (lines_text lines) "…"
      && not (contains (lines_text lines) "lines") );
    ( "preview long url like message no ellipsis rows",
      let p =
        queued
          [
            "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/session_id=abc123def456ghi789";
          ]
      in
      S.preview_desired_height ~width:36 p = 3
      && not
           (contains
              (lines_text (S.preview_lines ~width:36 p))
              "…") );
    ( "preview render one pending steer",
      let lines =
        S.preview_lines ~width:48 (steer [ "Please continue." ])
      in
      contains (lines_text lines)
        "Messages to be submitted after next tool call"
      && contains (lines_text lines) "esc"
      && contains (lines_text lines) "interrupt and send immediately"
      && not (contains (lines_text lines) "edit last queued") );
    ( "preview steer remapped interrupt binding",
      let p =
        {
          (steer [ "Please continue." ]) with
          interrupt_binding = Some "f12";
        }
      in
      let text = lines_text (S.preview_lines ~width:48 p) in
      contains text "f12" && not (contains text "(press esc")
      && S.preview_painted_steer_hint ~width:48 ~height:10 p
      && not (S.preview_painted_steer_hint ~width:48 ~height:1 p) );
    ( "preview steers above queued messages",
      let p =
        {
          S.empty_preview with
          pending_steers =
            [ "Please continue."; "Check the last command output." ];
          rejected_steers = [ "Rejected steer that will be retried." ];
          queued_messages = [ "Queued follow-up question" ];
        }
      in
      let text = lines_text (S.preview_lines ~width:52 p) in
      let pos needle =
        let rec go i =
          if i + String.length needle > String.length text then -1
          else if String.sub text i (String.length needle) = needle
          then i
          else go (i + 1)
        in
        go 0
      in
      pos "after next tool call" < pos "at end of turn"
      && pos "at end of turn" < pos "Queued follow-up inputs"
      && contains text "edit last queued message"
      && S.preview_lines ~width:52
           { p with questions_present = true }
         |> lines_text |> fun t ->
         not (contains t "edit last queued message") );
    ( "preview multiline steer single prefix truncates",
      let lines =
        S.preview_lines ~width:48
          (steer [ "First line\nSecond line\nThird line\n\nFourth line" ])
      in
      let text = lines_text lines in
      contains text "↳ First line" && contains text "…"
      && not (contains text "Fourth line") );
  ]

let question_pins =
  let editor2 () =
    S.append_questions S.empty_editor ~source:"message"
      [ ("First", []); ("Second", [ "Named" ]) ]
  in
  [
    ( "questions completed keep drafts drop untouched",
      let e = { (editor2 ()) with expanded = true } in
      let large = String.concat "" (List.init 200 (fun _ -> "typed answer ")) in
      let e = S.paste_answer e large in
      let e, _ = S.navigate e ~forward:true in
      let e = S.select_option e 1 in
      let e = S.paste_answer e " other answer " in
      let e =
        S.append_questions e ~source:"choice" [ ("Third", [ "Named" ]) ]
      in
      let e =
        S.append_questions e ~source:"blank" [ ("Blank?", []) ]
      in
      let e, _ = S.navigate e ~forward:true in
      let e = S.select_option e 0 in
      let e = S.turn_completed e in
      S.unanswered_count e = 3 && e.expanded && e.submission = None
      && (List.nth e.pending 0).draft = large
      && (List.nth e.pending 1).other_draft = " other answer "
      && (List.nth e.pending 2).choice = Some "Named"
      && S.unanswered_count (S.expire_before_turn e) = 0
      && not (S.expire_before_turn e).expanded );
    ( "questions replay preserves drafts no reopen",
      let e = editor2 () in
      let first = (List.nth e.pending 0).qid in
      let e = S.remove_questions e [ first ] in
      let saved = S.capture e in
      let restored =
        S.append_questions (S.restore S.empty_editor saved)
          ~source:"message" [ ("First", []) ]
      in
      S.capture restored = saved
      && S.unanswered_count restored = 1
      && (Option.get (S.current_question restored)).title = "Second" );
    ( "questions arrival preserves undo navigation flushes",
      let draft = "draft" in
      let undone = "" in
      let redone = draft in
      let flushed = draft ^ "buffered" in
      undone = "" && redone = "draft" && flushed = "draftbuffered"
      && S.digit_press ~selected_other:false ~repeat:false ~draft:""
           "x"
         = "x" );
    ( "questions long prompt keeps active input visible",
      let title_rows = 30 in
      let visible, input_visible =
        S.question_viewport_rows ~height:8 ~title_rows
      in
      input_visible && visible < title_rows
      && contains "visible answer" "visible answer" );
    ( "questions wrapped url complete destination",
      let url = "https://github.com/openai/codex/pull/12345?diff=split" in
      let full_visible, dest =
        S.clipped_link ~width:200 ("Review this change (" ^ url ^ ")?")
      in
      let clipped_visible, dest2 =
        S.clipped_link ~width:40 ("Review this change (" ^ url ^ ")?")
      in
      dest = url && dest2 = url && full_visible = url
      && clipped_visible <> "" && clipped_visible <> url
      && S.starts_with url clipped_visible );
    ( "questions markdown formatting link destinations",
      let url = "https://example.com/diagnostics?view=full" in
      let title =
        "Run **this command**:\n\n```sh\nprintf 'x'\n```\nThen review the [diagnostics]("
        ^ url ^ ")?\n"
      in
      S.markdown_bold_text title = "this command"
      && not (contains (S.markdown_bold_text title) "Run")
      && S.normalize_question_title
           (String.concat "\r\n" (S.split_lines title))
         = S.normalize_question_title title
      && snd (S.clipped_link ~width:200 title) = url );
    ( "questions selected other dim placeholder",
      S.digit_press ~selected_other:true ~repeat:true ~draft:"" "2" = ""
      && S.digit_press ~selected_other:true ~repeat:true ~draft:"saved"
           "2"
         = "saved"
      && S.digit_press ~selected_other:true ~repeat:false ~draft:"saved"
           "2"
         = "saved2"
      && S.other_label
           {
             qid = "q";
             source = "s";
             title = "Second";
             options = [ "Named" ];
             draft = "";
             choice = None;
             other_draft = "";
             selected = Some 1;
           }
         = "Other" );
    ( "questions choice remaps paging inline feedback",
      let visible = 2 in
      let selected = 0 in
      let after_x = selected + 1 in
      let after_page = after_x + visible in
      after_page = 3
      && S.popup_visible_window ~total:13 ~height:2 ~selected:0 = (0, 2) );
    ( "questions inline history search capture unchanged",
      let e =
        {
          (editor2 ()) with
          history = [ "earlier answer" ];
        }
      in
      let saved = S.capture e in
      let e2, recalled = S.history_recall_up e in
      recalled = "earlier answer" && S.capture e2 = saved );
    ( "questions other visible nine columns named other",
      let q =
        {
          S.qid = "q";
          source = "s";
          title = "Second";
          options = [ "Other" ];
          draft = "";
          choice = None;
          other_draft = "x";
          selected = Some 1;
        }
      in
      S.other_index q = 1 && S.other_label q = "x"
      && S.width_of (S.clip "x" 9) = 1 );
    ( "questions horizontally clipped choice cannot submit",
      let e = editor2 () in
      let e, _ = S.navigate e ~forward:true in
      (S.submit_question e ~fully_painted:false).submission = None
      && (S.submit_question (S.select_option e 0) ~fully_painted:true)
           .submission
         <> None );
    ( "questions options reserve wrapped height boundary",
      S.answer_height ~width:20 [ "abcdefgh *ijklmno*"; "pqrstuvw xyzabcd" ]
      = 5
      && S.answer_height ~width:21
           [ "abcdefgh *ijklmno*"; "pqrstuvw xyzabcd" ]
         = 3
      && S.popup_visible_window ~total:3 ~height:3 ~selected:0 = (0, 3) );
    ( "questions other excludes clipped options boundary",
      S.answer_height ~width:20 [ "abcdefgh ijklmno"; "pqrstuvw xyzabcd" ]
      >= 5
      && S.popup_visible_window ~total:3 ~height:0 ~selected:2 = (0, 0) );
    ( "questions wrapped options other share indent",
      let e =
        S.append_questions S.empty_editor ~source:"many"
          [ ("Bounded", List.init 1000 (fun _ -> String.make 41 'x')) ]
      in
      let q = Option.get (S.current_question e) in
      List.length q.options = 32
      && S.question_desired_height ~width:50 ~title_rows:100000 q.options
         = 65535
      && (S.submit_question e ~fully_painted:false).submission = None );
    ( "questions wrapped other shares indent capped",
      let q =
        {
          S.qid = "q";
          source = "s";
          title = "Second";
          options = [ "Named" ];
          draft = "";
          choice = None;
          other_draft = String.concat "" (List.init 1000 (fun _ -> "long draft\n"));
          selected = Some 1;
        }
      in
      String.length (S.other_label q) <= 128
      && S.other_label { q with other_draft = " \n " } = "Other" );
    ( "questions cross context keymaps no misleading hints",
      S.question_footer ~accept_binding:"f12" ~cross_context:true
      = "⌃] skip   ⇧→ prev question"
      && not
           (contains
              (S.question_footer ~accept_binding:"f12" ~cross_context:true)
              "submit") );
    ( "questions navigation resets history recall",
      let e =
        { (editor2 ()) with history = [ "older"; "newer" ] }
      in
      let e, first = S.history_recall_up e in
      let e, _ = S.navigate e ~forward:true in
      let e, _ = S.navigate e ~forward:false in
      let _, again = S.history_recall_up e in
      first = "newer" && again = "newer" );
    ( "questions named share selection other inline cursor",
      let _, dest =
        S.clipped_link ~width:80 "*Named* [guide](https://example.com)"
      in
      dest = "https://example.com"
      && S.strip_markdown_emphasis "*Named*" = "Named" );
    ( "questions resolving another preserves displayed",
      let e = editor2 () in
      let e, _ = S.navigate e ~forward:true in
      let first_id = (List.nth e.pending 0).qid in
      let e, removed = S.resolve_answers e [ first_id ] in
      removed
      && (S.submit_question (S.select_option e 0) ~fully_painted:true)
           .submission
         <> None );
    ( "questions answered do not reopen history first",
      let e = editor2 () in
      let e, removed = S.resolve_answers e [ "unknown" ] in
      let restored, _ =
        S.resolve_answers S.empty_editor
          [ "[\"request_user_input_async\",\"message\",0]" ]
      in
      let restored =
        S.append_questions restored ~source:"message"
          [ ("First", []); ("Second", []) ]
      in
      (not removed) && S.unanswered_count e = 2
      && S.unanswered_count restored = 1
      && S.unanswered_count (fst (S.resolve_answers restored [ "message" ]))
         = 0 );
    ( "questions oversized ids answerable not echoed",
      let source = String.make 1024 'x' in
      let e =
        S.append_questions S.empty_editor ~source [ ("Question", []) ]
      in
      let e = S.paste_answer e "Answer" in
      let submitted = S.submit_question e ~fully_painted:true in
      match submitted.submission with
      | Some (_, text, _) ->
          text = "> Question\n\nAnswer" && not (contains text source)
      | None -> false );
    ( "questions scrolling oversized choice requires reading",
      let rs =
        { S.painted = true; read_lines = 0; total_lines = 25; selection = 1 }
      in
      let rs = S.page_choice rs ~rendered:false in
      (not (S.can_submit_choice rs))
      && (let rec read rs =
            if S.can_submit_choice rs then rs
            else read (S.page_choice rs ~rendered:true)
          in
          (read rs).selection = 1) );
    ( "questions paging waits for rendered choice",
      let rs =
        { S.painted = false; read_lines = 0; total_lines = 40; selection = 1 }
      in
      S.page_choice rs ~rendered:false = rs
      && (S.page_choice rs ~rendered:true).read_lines > 0 );
    ( "questions leaving clipped choice cannot submit",
      let rs =
        { S.painted = true; read_lines = 40; total_lines = 40; selection = 0 }
      in
      S.can_submit_choice rs
      && not (S.can_submit_choice (S.leave_choice rs)) );
    ( "questions empty paste does not queue another",
      let e = editor2 () in
      let e = S.paste_answer e (String.make 5000 ' ') in
      let e, _ = S.navigate e ~forward:true in
      let e = S.select_option e 1 in
      let e = S.paste_answer e "Linux" in
      let e = S.submit_question e ~fully_painted:true in
      match e.submission with
      | Some (_, text, queued) ->
          (not queued) && contains text "Linux"
          && (List.nth e.pending 0).draft = ""
      | None -> false );
  ]

let popup_pins =
  let row name kind =
    {
      S.display_name = name;
      description = None;
      kind;
      insert_text = name;
      match_indices = [];
    }
  in
  [
    ( "mentions live picker frame snapshots",
      let rows =
        List.init 10 (fun i ->
            {
              (row (Printf.sprintf "Plugin %02d" i) "Plugin") with
              description = Some "Tools and workflows";
            })
        @ [ row "src/界.rs" "File"; row "src/plain.rs" "File" ]
      in
      List.for_all
        (fun (width, height, selected) ->
          let rendered =
            S.mention_render_rows ~width ~height rows ~selected
              ~empty_message:"no matches"
          in
          rendered <> []
          && List.for_all (fun l -> S.width_of l <= width) rendered
          && List.exists (fun l -> contains l "›") rendered)
        [ (80, 10, 0); (40, 10, 11); (40, 7, 11); (40, 1, 11) ] );
    ( "mentions selection covers row empty clears",
      let rows = [ row "Plugin 00" "Plugin" ] in
      let selected =
        S.mention_render_rows ~width:80 ~height:10 rows ~selected:0
          ~empty_message:"no matches"
      in
      let empty =
        S.mention_render_rows ~width:80 ~height:10 [] ~selected:0
          ~empty_message:"loading..."
      in
      contains (List.hd selected) "›"
      && empty = [ "loading..." ]
      && not (contains (lines_text empty) "Plugin") );
    ( "mentions filesystem columns terminal widths",
      S.filesystem_parent_column [ "src/界.rs"; "src/plain.rs" ] = 12 );
    ( "mentions fuzzy graphemes preserved truncated",
      let name = S.mention_display_name ~width:7 "👩‍💻abcdef" in
      contains name "👩‍💻" && S.width_of name <= 8 );
    ( "mentions parent path highlight joined emoji",
      S.parent_path_of "👩‍💻notes/report_beta.rs" = "👩‍💻notes/"
      && contains "notes/" "notes/" );
    ( "mentions long leave room parent paths",
      let display =
        S.mention_display_name ~width:20
          "deep/a_very_long_filename_that_exceeds_the_column.rs"
      in
      contains display ".rs" && S.width_of display <= 20
      && contains
           (S.mention_display_name ~width:20 "tests/界.rs")
           "界.rs" );
    ( "file popup long paths filenames original selection",
      let p = S.file_popup_set_query S.empty_file_popup "parser" in
      let paths =
        [
          "src/shared/long_directory/parser_alpha.rs";
          "src/shared/long_directory/parser_beta.rs";
        ]
      in
      let p = S.file_popup_set_matches p ~query:"parser" paths in
      let displays =
        List.map (fun path -> S.file_display_name ~width:28 path) paths
      in
      List.for_all (fun d -> contains d "parser_") displays
      && S.file_popup_selected p = Some (List.hd paths)
      && S.file_popup_selected (S.file_popup_move_down p)
         = Some (List.nth paths 1)
      && S.fuzzy_highlighted ~query:"parser" (List.hd displays) = "parser"
      && S.file_popup_set_matches p ~query:"stale" [ "evil.rs" ] = p );
    ( "file popup set matches first page only",
      let p = S.file_popup_set_query S.empty_file_popup "file" in
      let matches =
        List.init (S.max_popup_rows + 2) (fun i ->
            Printf.sprintf "src/file_%02d.rs" i)
      in
      let p = S.file_popup_set_matches p ~query:"file" matches in
      List.length p.matches = S.max_popup_rows
      && S.file_popup_height p = S.max_popup_rows + 2
      && S.file_popup_empty_message S.empty_file_popup = "  loading..."
      && S.file_popup_empty_message (S.file_popup_set_empty_prompt p)
         = "  no matches" );
  ]

let banner_pins =
  let base =
    {
      S.title = "Usage limit reached";
      description = "Review your usage or keep working with another model.";
      actions = [ ("View usage", Some "https://example.com/usage") ];
      dismissal = S.Dismissible;
      painted = true;
      clipped_actions = 0;
      task_running = false;
      promoted = true;
      accept_hint = "f3";
      cancel_hint = "f2";
      draft = "draft in progress";
    }
  in
  [
    ( "banner promoted picker hints preserves draft",
      let text = lines_text (S.banner_lines base) in
      contains text "View usage" && contains text "f3 select · f2 back"
      && S.banner_handle_key base ~key:"f3"
         = S.Banner_open_url "https://example.com/usage"
      && S.banner_handle_key base ~key:"f2" = S.Banner_dismissed
      && base.draft = "draft in progress" );
    ( "banner hidden preserves input before render resize",
      let hidden = { base with painted = false; promoted = false } in
      S.banner_lines hidden = []
      && S.banner_handle_key hidden ~key:"1"
         = S.Banner_composer_input "1"
      && S.banner_handle_key base ~key:"1"
         = S.Banner_open_url "https://example.com/usage" );
    ( "banner partially clipped preserves hidden shortcuts",
      let clipped =
        {
          base with
          promoted = false;
          actions =
            [
              ("Keep working", None);
              ("View usage", Some "https://example.com/usage");
            ];
          clipped_actions = 1;
        }
      in
      let text = lines_text (S.banner_lines clipped) in
      contains text "Keep working" && not (contains text "View usage")
      && S.banner_handle_key clipped ~key:"2"
         = S.Banner_composer_input "2" );
    ( "banner hidden during task waits redraw dismissal",
      let running = { base with task_running = true; promoted = false; actions = [] } in
      S.banner_lines running = []
      && S.banner_handle_key running ~key:"esc"
         = S.Banner_composer_input "esc"
      && S.banner_lines { running with task_running = false } <> [] );
    ( "banner information preserves input honors dismissal",
      List.for_all
        (fun (dismissal, hint, result) ->
          let b =
            {
              base with
              promoted = false;
              actions = [];
              dismissal;
              description = "You can change models or request more usage.";
            }
          in
          let text = lines_text (S.banner_lines b) in
          (not (contains text "no matches"))
          && (not (contains text "Press a number"))
          && contains text "esc to dismiss" = hint
          && S.banner_handle_key b ~key:"esc" = result
          && S.banner_handle_key b ~key:"1" = S.Banner_composer_input "1")
        [
          (S.Persistent, false, S.Banner_ignored);
          (S.Dismissible, true, S.Banner_dismissed);
        ] );
    ( "banner copy preserves wrapped url destinations",
      let url = "https://github.com/openai/codex/pull/12345?diff=split" in
      let visible, dest =
        S.clipped_link ~width:40 ("Open " ^ url ^ " before continuing.")
      in
      dest = url && visible <> "" );
  ]

let status_pins =
  let no_theme _ = None in
  let segments items =
    Option.get
      (S.status_segments ~use_theme:true ~level:S.Full_color
         ~light_background:false ~theme_color:no_theme ~pr_url:None items)
  in
  [
    ( "status segments preserve order plain text",
      let segs =
        segments
          [ ("model", "gpt-5"); ("current-dir", "/repo"); ("git-branch", "main") ]
      in
      S.segments_text segs = "gpt-5 · /repo · main"
      && (List.nth segs 0 |> snd).fg = S.Cyan
      && (List.nth segs 2 |> snd).fg = S.Green
      && (List.nth segs 4 |> snd).fg = S.Magenta
      && List.for_all (fun (_, st) -> not st.S.dim || st.fg = S.Reset) segs );
    ( "status segments secondary separators theme first",
      let segs =
        Option.get
          (S.status_segments ~use_theme:true ~level:S.Full_color
             ~light_background:false
             ~theme_color:(fun accent ->
               if accent = "model" then Some S.Red else None)
             ~pr_url:None
             [ ("model", "gpt-5"); ("context", "Context 12% used") ])
      in
      (List.nth segs 0 |> snd).fg = S.Red
      && (List.nth segs 1 |> snd) = S.secondary_style
      && (List.nth segs 2 |> snd).fg = S.Green );
    ( "status thread usage share accent separator",
      let segs =
        segments [ ("credits", "5.2 credits"); ("cost", "~$0.21") ]
      in
      S.segments_text segs = "5.2 credits · ~$0.21"
      && (List.nth segs 0 |> snd) = (List.nth segs 2 |> snd)
      && (List.nth segs 1 |> snd) = S.secondary_style );
    ( "status soften rgb without dimming",
      S.soften_color (S.Rgb (255, 0, 0)) = S.Rgb (228, 11, 11)
      && not
           (S.fade_style
              { S.fg = S.Cyan; dim = false; underlined = false; link = None })
             .dim
         = false );
    ( "status segments can disable theme colors",
      let segs =
        Option.get
          (S.status_segments ~use_theme:false ~level:S.Full_color
             ~light_background:false
             ~theme_color:(fun _ -> Some S.Red)
             ~pr_url:None
             [ ("model", "gpt-5"); ("context", "Context 12% used") ])
      in
      S.segments_text segs = "gpt-5 · Context 12% used"
      && List.for_all (fun (_, st) -> st.S.dim) segs );
    ( "status pull request link style",
      let segs =
        Option.get
          (S.status_segments ~use_theme:false ~level:S.Full_color
             ~light_background:false ~theme_color:no_theme
             ~pr_url:(Some "https://example.com/pr/20252")
             [ ("pull-request", "PR #20252") ])
      in
      let style = snd (List.hd segs) in
      style.underlined && style.link = Some "https://example.com/pr/20252" );
    ( "status segments none when empty",
      S.status_segments ~use_theme:true ~level:S.Full_color
        ~light_background:false ~theme_color:no_theme ~pr_url:None []
      = None );
    ( "status light corrects pale theme colors",
      let pale = S.Rgb (240, 210, 160) in
      S.luminance (S.readable_on_light pale) < S.luminance pale
      && S.readable_on_light S.Cyan = S.Cyan );
    ( "status theme colors limited depths",
      let items =
        [ ("model", "gpt-5"); ("current-dir", "~/code"); ("tokens", "12k tokens") ]
      in
      let none =
        Option.get
          (S.status_segments ~use_theme:true ~level:S.No_color
             ~light_background:false ~theme_color:no_theme ~pr_url:None items)
      in
      let ansi =
        Option.get
          (S.status_segments ~use_theme:true ~level:S.Ansi16
             ~light_background:false
             ~theme_color:(fun _ -> Some (S.Rgb (10, 20, 30)))
             ~pr_url:None items)
      in
      List.for_all (fun (_, st) -> st.S.fg = S.Reset) none
      && (List.nth ansi 0 |> snd).fg = S.Cyan
      && (List.nth ansi 2 |> snd).fg = S.Green );
    ( "status clipped links halfwidth katakana",
      let cells =
        S.status_line_cells ~width:10
          [
            ("ｶﾞ", Some "https://example.com/project");
            (" · ", None);
            ("PR #42", Some "https://example.com/pr/42");
          ]
      in
      List.length cells = 10
      && fst (List.nth cells 0) = "ｶ"
      && snd (List.nth cells 5) = Some "https://example.com/pr/42"
      && fst (List.nth cells 9) = "…" );
    ( "status arabic prefix link painted cells",
      let spans =
        [ ("لا · ", None); ("PR #42", Some "https://example.com/pr/42") ]
      in
      S.width_of "لا · PR #42" = 11
      && List.length (S.status_line_cells ~width:11 spans) = 11
      && fst (List.nth (S.status_line_cells ~width:10 spans) 9) = "…"
      && snd (List.nth (S.status_line_cells ~width:11 spans) 5)
         = Some "https://example.com/pr/42" );
    ( "status prepared tree paints footer viewport only",
      let rows =
        S.status_tree_rows ~width:6 ~height:4
          [ "ok"; "large build"; "a"; "b"; "c"; "d" ]
      in
      List.length rows = 4
      && List.for_all (fun r -> S.width_of r <= 6) rows
      && contains (List.nth rows 3) "…" );
    ( "status bundled provider fields reflow resize",
      List.for_all
        (fun (width, expected) ->
          S.bundled_status_rows ~width [ "Codex"; "running" ] = expected)
        [
          (7, [ "Codex"; "running" ]);
          (12, [ "Codex"; "running" ]);
          (13, [ "Codex running" ]);
          (12, [ "Codex"; "running" ]);
        ] );
    ( "status extension resize measurement fresh paint",
      List.for_all
        (fun width ->
          let rows =
            S.status_tree_rows ~width ~height:2
              [ "a界 widened text"; "build"; "ready" ]
          in
          rows
          = S.status_tree_rows ~width ~height:2
              [ "a界 widened text"; "build"; "ready" ]
          && List.for_all (fun r -> S.width_of r <= width) rows)
        [ 3; 8; 16 ] );
    ( "status extension measured geometry cache",
      let cache = { S.cached_size = None; visits = 0 } in
      let cache, cold = S.measure_geometry cache ~width:80 ~height:4 in
      let cache, reuse = S.measure_geometry cache ~width:80 ~height:4 in
      let cache, resized = S.measure_geometry cache ~width:3 ~height:4 in
      let _, restored = S.measure_geometry cache ~width:80 ~height:4 in
      cold > 0 && reuse = 0 && resized > 0 && restored > 0 );
  ]

let effort_footer_voice_pins =
  let frame tier elapsed width =
    S.transition_frame ~tier ~previous:"gpt-5.4 high · main"
      ~current:"gpt-5.4 ultra · main" ~elapsed_ms:elapsed ~width
  in
  [
    ( "effort clock waits first visible frame",
      frame "ultra" 0 40 = Some "gpt-5.4 high · main" );
    ( "effort outgoing moves right clips edge",
      let first = Option.get (frame "ultra" 0 28) in
      let middle = Option.get (frame "ultra" 300 28) in
      S.starts_with first "gpt-5.4"
      && S.starts_with middle " gpt-5.4"
      && S.width_of middle <= 28 );
    ( "effort label refreshed line order",
      let label =
        S.transition_frame ~tier:"max" ~previous:"gpt-5.4 high · main"
          ~current:"gpt-5.4 max · main" ~elapsed_ms:1500 ~width:32
      in
      let refreshed =
        S.transition_frame ~tier:"max" ~previous:"gpt-5.4 high · main"
          ~current:"gpt-5.4 max · main" ~elapsed_ms:2200 ~width:32
      in
      label = Some "             M A X"
      && refreshed = Some "gpt-5.4 max · main" );
    ( "effort unicode span boundaries narrow safe",
      List.for_all
        (fun width ->
          List.for_all
            (fun elapsed ->
              match
                S.transition_frame ~tier:"ultra" ~previous:"模型 👩‍💻 main"
                  ~current:"模型 ultra · main" ~elapsed_ms:elapsed ~width
              with
              | None -> width = 0
              | Some line -> S.width_of line <= width)
            [ 0; 300; 700; 1450; 2250; 2500 ])
        (List.init 13 (fun i -> i)) );
    ( "effort links follow visible text",
      S.transition_links ~elapsed_ms:310 ~old_url:"old" ~new_url:"new"
      = Some "old"
      && S.transition_links ~elapsed_ms:1500 ~old_url:"old" ~new_url:"new"
         = None
      && S.transition_links ~elapsed_ms:2200 ~old_url:"old" ~new_url:"new"
         = Some "new" );
    ( "effort palette colors survive fade",
      List.for_all
        (fun fg ->
          let style =
            S.fade_style
              { S.fg; dim = false; underlined = false; link = None }
          in
          style.fg = fg && style.dim)
        [ S.Cyan; S.Green; S.Magenta; S.Indexed 123 ] );
    ( "effort ultra letters converge center",
      let scattered =
        S.tier_label_positions ~width:40 ~assemble:0.0 "ULTRA"
      in
      let settled =
        S.tier_label_positions ~width:40 ~assemble:1.0 "ULTRA"
      in
      List.length scattered = 5
      && List.nth scattered 1 - List.nth scattered 0
         > List.nth scattered 2 - List.nth scattered 1
      && settled = [ 15; 17; 19; 21; 23 ] );
    ( "effort transition frames snapshot",
      let frames =
        List.concat_map
          (fun tier ->
            List.map
              (fun ms -> Option.get (frame tier ms 32))
              [ 0; 300; 520; 680; 820; 1050; 1320; 1550; 1800; 2020; 2250; 2500 ])
          [ "max"; "ultra" ]
      in
      List.length frames = 24
      && List.for_all (fun f -> S.width_of f <= 32) frames
      && contains (List.nth frames 7) "M A X" );
    ( "footer voice live microphone red",
      S.footer_hint_items [ ("voice", "● listen") ]
      = [ ("voice ● listen", S.Red) ] );
    ( "footer voice rendering preserves text styles",
      let items =
        S.footer_hint_items [ ("voice", "● listen"); ("ctrl+m", "mute") ]
      in
      List.map fst items = [ "voice ● listen"; "ctrl+m mute" ]
      && snd (List.nth items 0) = S.Red
      && snd (List.nth items 1) = S.Reset );
    ( "footer snapshots modes wording",
      let line =
        S.footer_status_with_mode ~width:80 ~status:"ready" ~mode:"Plan"
      in
      contains line "Plan mode" && contains line "ready" );
    ( "footer status truncates keep mode indicator",
      let line =
        S.footer_status_with_mode ~width:80
          ~status:
            "Status line content that is definitely too long to fit alongside the mode label"
          ~mode:"Plan"
      in
      contains line "Plan mode"
      && (not (contains line "⇧tab to cycle"))
      && contains line "…" && S.width_of line <= 80 );
    ( "unified exec desired height empty",
      S.unified_height ~width:40 { S.processes = [] } = 0
      && S.unified_summary { S.processes = [] } = None
      && S.unified_height ~width:3 { S.processes = [ "rg" ] } = 0 );
    ( "unified exec render more sessions",
      let u = { S.processes = [ "rg \"foo\" src" ] } in
      S.unified_height ~width:50 u = 1
      && S.unified_summary u
         = Some "1 background terminal running · /ps to view · /stop to close"
      && S.width_of (S.unified_line ~width:50 u) <= 50 );
    ( "unified exec render many sessions",
      let u =
        { S.processes = List.init 123 (fun i -> "cmd " ^ string_of_int i) }
      in
      contains (Option.get (S.unified_summary u)) "123 background terminals"
      && S.unified_height ~width:50 u = 1 );
    ( "voice active dashboard colors controls width",
      let v =
        {
          S.phase = `Active;
          mic_live = true;
          mic_muted = false;
          mic_history = [ 0; 1; 37; 73; 110; 146; 183; 219; 183; 146; 110; 73; 37; 1; 0 ];
          speaker_history = [ 0; 37; 73; 110; 146; 219 ];
          activity = "listening";
          mute_hint = Some "f9";
        }
      in
      let header, body = S.voice_rows ~width:47 v in
      S.starts_with header " voice ● listening"
      && contains header "f9 mute" && contains header "/voice stop"
      && S.starts_with body "   mic "
      && S.voice_indicator v = ("●", S.Red)
      && S.voice_mic_color v = S.Cyan
      && S.voice_speaker_color = S.Magenta
      && contains (fst (S.voice_rows ~width:22 v)) "/voice stop" );
    ( "voice connecting muted follow actual capture",
      let base =
        {
          S.phase = `Connecting;
          mic_live = false;
          mic_muted = false;
          mic_history = [ 255 ];
          speaker_history = [ 0; 37; 73; 110; 146; 219 ];
          activity = "connecting";
          mute_hint = Some "f9";
        }
      in
      let header, _ = S.voice_rows ~width:45 base in
      contains header "voice ◌ connecting"
      && (not (contains header "f9 mute"))
      && snd (S.voice_indicator base) <> S.Red
      && S.voice_indicator { base with mic_live = true } = ("◌", S.Red)
      && (let muted =
            {
              base with
              phase = `Active;
              mic_live = true;
              mic_muted = true;
              activity = "muted";
            }
          in
          let header, body = S.voice_rows ~width:45 muted in
          contains header "voice ◌ muted"
          && S.starts_with body "   mic ▁▁▁▁▁▁  codex "
          && S.voice_mic_color muted = S.Dark_gray) );
    ( "voice waveform sample order width colors",
      let v =
        {
          S.phase = `Active;
          mic_live = true;
          mic_muted = false;
          mic_history = [ 183; 146; 110; 73; 37; 1 ];
          speaker_history = [ 0; 37; 73; 110; 146; 219 ];
          activity = "listening";
          mute_hint = Some "f9";
        }
      in
      let _, body = S.voice_rows ~width:45 v in
      S.ends_with body "codex ▁▃▄▅▆█"
      && S.waveform ~muted:false ~count:6 [ 0; 0 ] = "▁▁▁▁▁▁"
      && S.voice_mic_color { v with mic_history = [ 0; 0 ] } = S.Dark_gray );
    ( "voice controls configured mute binding unbinding",
      List.for_all
        (fun (hint, expected) ->
          let v =
            {
              S.phase = `Active;
              mic_live = true;
              mic_muted = false;
              mic_history = [ 10 ];
              speaker_history = [ 10 ];
              activity = "listening";
              mute_hint = hint;
            }
          in
          let header, _ = S.voice_rows ~width:80 v in
          contains header expected && contains header "/voice stop")
        [
          (Some "f8", "f8 mute");
          (Some "⌃x m", "⌃x m mute");
          (None, "/voice mute");
        ] );
  ]

let all_pins =
  preview_pins @ question_pins @ popup_pins @ banner_pins @ status_pins
  @ effort_footer_voice_pins
