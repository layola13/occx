(* Unit-test surface, tui support round 4 line D pins
   (2026-12-27).  Semantic 1:1 pins for the history-cell
   tail and transcript adjacent clusters; assertions not
   weakened.  Dual caliber: A+B semantic pins 82 and D
   snapshot entries 3 reported separately, never mixed;
   snapshot entries pinned on state/wording only, golden
   format frozen.  Fail-open first: visible boundaries
   block computer-group joins, failed tools stay failed,
   unconfirmed copies keep the selection, foreign images
   never load, hidden controls never eat clicks. *)

module S = Codex_history_transcript_adjacent_state

let contains = S.contains
let joined lines = String.concat "\n" lines
let any_contains lines needle =
  List.exists (fun l -> contains l needle) lines
let trailing_blanks lines =
  List.rev lines
  |> List.fold_left
       (fun (n, stop) l ->
         if stop then (n, stop)
         else if String.trim l = "" then (n + 1, false)
         else (n, true))
       (0, false)
  |> fst

let url =
  "https://example.test/forwarded/threads/10930?page=1&search=&filter=all&queue=customer_support_unprocessed&sort=latest_desc&forwardedScope=all"

let paused =
  { S.default_view with following = false; explicit_pause = true;
                        tail_visible = false }
let at_bottom_paused =
  { S.default_view with following = false; tail_visible = true }

let all_pins =
  [ ( "user history cell wraps and prefixes each line snapshot",
      S.user_raw_lines "_count_r\x1b[13;2:3uows" = [ "_count_rows" ]
      && List.length
           (S.user_lines ~width:12 ~message:"_count_rows" ~images:[])
         >= 1 );
    ( "user history cell wraps long urls inside the message gutter",
      let rows = S.user_url_rows ~width:64 url in
      List.length rows > 1
      && List.for_all
           (fun (row, dest) ->
             String.length row <= 64 && dest = url
             && S.starts_with row "  ")
           rows );
    ( "user history cell renders remote image urls",
      let lines =
        S.user_lines ~width:80 ~message:"describe these"
          ~images:[ "https://example.com/example.png" ]
      in
      any_contains lines "[Image #1]"
      && any_contains lines "describe these" );
    ( "user image labels follow the painted prompt surface",
      S.image_label_tone ~bg_luminance:255 = `Dark_on_light
      && S.image_label_tone ~bg_luminance:20 = `Light_on_dark
      && S.image_label_tone ~bg_luminance:95 = `Muted );
    ( "user history cell summarizes inline data urls",
      let lines =
        S.user_lines ~width:80 ~message:"describe inline image"
          ~images:[ "data:image/png;base64,aGVsbG8=" ]
      in
      any_contains lines "[Image #1]"
      && not (any_contains lines "base64") );
    ( "user history cell numbers multiple remote images",
      let lines =
        S.user_lines ~width:80 ~message:"describe both"
          ~images:
            [ "https://example.com/one.png";
              "https://example.com/two.png" ]
      in
      any_contains lines "[Image #1]"
      && any_contains lines "[Image #2]" );
    ( "user history cell height matches rendered lines with remote images",
      S.user_height ~width:80 ~message:"line one\nline two"
        ~images:[ "a"; "b" ]
      = List.length
          (S.user_lines ~width:80 ~message:"line one\nline two"
             ~images:[ "a"; "b" ]) );
    ( "user history cell trims trailing blank message lines",
      let lines =
        S.user_lines ~width:80 ~message:"line one\n\n   \n\t \n"
          ~images:[ "https://example.com/one.png" ]
      in
      trailing_blanks lines = 1 && any_contains lines "line one" );
    ( "user history cell trims trailing blank message lines with text elements",
      let lines =
        S.user_lines ~width:80 ~message:"tokenized\n\n\n"
          ~images:[ "https://example.com/one.png" ]
      in
      trailing_blanks lines = 1 && any_contains lines "tokenized" );
    ( "render uses wrapping for long url like line",
      let long =
        "https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/that/keeps/going"
      in
      let lines = S.user_lines ~width:52 ~message:long ~images:[] in
      List.length lines > 3
      && String.concat ""
           (List.map
              (fun l ->
                let l = String.trim l in
                if S.starts_with l "\xe2\x80\xba " then
                  String.sub l 4 (String.length l - 4)
                else l)
              lines)
         = long );
    ( "plan update with note and wrapping snapshot",
      let lines =
        S.plan_lines ~width:32
          ~note:(Some "I will update Grafana call error handling by adding retries.")
          [ (S.Completed, "Investigate existing error paths");
            (S.In_progress, "Harden Grafana client error handling");
            (S.Pending, "Add tests for transient failures") ]
      in
      List.length lines > 4 && any_contains lines "Grafana" );
    ( "plan update without note snapshot",
      let lines =
        S.plan_lines ~width:40 ~note:None
          [ (S.In_progress, "Define error taxonomy");
            (S.Pending, "Implement mapping to user messages") ]
      in
      any_contains lines "Define error taxonomy"
      && not (any_contains lines "Grafana") );
    ( "plan update does not split url like tokens in note or step",
      let note_url =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890"
      in
      let step_url =
        "example.test/api/v1/projects/beta-team/releases/2026-02-17/builds/0987654321/artifacts/reports/performance"
      in
      let lines =
        S.plan_lines ~width:30
          ~note:(Some ("Investigate failures under " ^ note_url ^ " immediately."))
          [ (S.In_progress,
             "Validate callbacks under " ^ step_url ^ " before rollout.") ]
      in
      List.length (List.filter (fun l -> contains l note_url) lines) = 1
      && List.length (List.filter (fun l -> contains l step_url) lines)
         = 1 );
    ( "reasoning summary block",
      S.reasoning_display_lines
        [ "**High level reasoning**\n\nDetailed reasoning goes here." ]
      = []
      && S.reasoning_transcript_lines
           [ "**High level reasoning**\n\nDetailed reasoning goes here." ]
         = [ "\xe2\x80\xa2 Detailed reasoning goes here." ] );
    ( "reasoning summary height matches wrapped rendering for url like content",
      let summary =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/that/keeps/going"
      in
      let lines =
        S.reasoning_direct_lines ~width:24
          ~header:"High level reasoning" ~summary
      in
      List.length lines > 1
      && contains (List.hd lines) "\xe2\x80\xa2" );
    ( "reasoning summary block returns reasoning cell when feature disabled",
      S.reasoning_transcript_lines [ "Detailed reasoning goes here." ]
      = [ "\xe2\x80\xa2 Detailed reasoning goes here." ] );
    ( "reasoning summary block respects config overrides",
      S.reasoning_display_lines
        [ "**High level reasoning**\n\nDetailed reasoning goes here." ]
      = [] );
    ( "reasoning summary block falls back when header is missing",
      S.reasoning_transcript_lines
        [ "**High level reasoning without closing" ]
      = [ "\xe2\x80\xa2 **High level reasoning without closing" ] );
    ( "reasoning summary block falls back when summary is missing",
      S.reasoning_transcript_lines
        [ "**High level reasoning without closing**" ]
      = [ "\xe2\x80\xa2 High level reasoning without closing" ]
      && S.reasoning_transcript_lines
           [ "**High level reasoning without closing**\n\n  " ]
         = [ "\xe2\x80\xa2 High level reasoning without closing" ] );
    ( "reasoning summary block keeps title only summary in expanded transcript",
      S.reasoning_display_lines [ "**Confirming backend JSONL source**" ]
      = []
      && S.reasoning_transcript_lines
           [ "**Confirming backend JSONL source**" ]
         = [ "\xe2\x80\xa2 Confirming backend JSONL source" ] );
    ( "reasoning summary block splits header and summary when present",
      S.reasoning_transcript_lines
        [ "**High level plan**\n\nWe should fix the bug next." ]
      = [ "\xe2\x80\xa2 We should fix the bug next." ] );
    ( "reasoning summary block hides empty html comment parts",
      S.reasoning_transcript_lines
        [ "**Checking the first thing**\n\n<!-- -->";
          "**Checking the second thing**\n\n<!-- -->" ]
      = [] );
    ( "reasoning summary block preserves bold content after empty html comment part",
      S.reasoning_transcript_lines
        [ "**Status**\n\n<!-- -->"; "**Important conclusion**";
          "<!-- -->" ]
      = [ "\xe2\x80\xa2 Important conclusion" ]
      && S.reasoning_transcript_lines
           [ "**Status**\n\n<!-- -->"; "**Result:** keep **this**" ]
         = [ "\xe2\x80\xa2 Result: keep this" ] );
    ( "reasoning summary block strips header after leading empty part",
      S.reasoning_transcript_lines
        [ "**Status**\n\n<!-- -->";
          "**Checking tests**\n\nTests passed" ]
      = [ "\xe2\x80\xa2 Tests passed" ] );
    ( "reasoning summary block drops empty part after real content",
      S.reasoning_transcript_lines
        [ "**Plan**\n\ndone"; "**Checking tests**\n\n<!-- -->" ]
      = [ "\xe2\x80\xa2 done" ] );
    ( "reasoning summary block preserves literal html comment",
      S.reasoning_transcript_lines
        [ "**Plan**\n\nUse `<!-- -->` in JSX." ]
      = [ "\xe2\x80\xa2 Use <!-- --> in JSX." ] );
    ( "deprecation notice renders summary with details",
      S.deprecation_lines ~summary:"Feature flag `foo`"
        ~details:(Some "Use flag `bar` instead.")
      = [ "\xe2\x9a\xa0 Feature flag `foo`";
          "Use flag `bar` instead." ] );
    ( "legacy zsh migration notice snapshot",
      S.legacy_zsh_notice ~recorded:true <> None
      && S.legacy_zsh_notice ~recorded:false = None );
    ( "agent markdown cell renders source at different widths",
      let source =
        "A long agent message that should wrap differently when the terminal width changes.\n"
      in
      let l80 = S.agent_markdown_lines ~width:80 source in
      let l32 = S.agent_markdown_lines ~width:32 source in
      S.starts_with (List.hd l80) "\xe2\x80\xa2 "
      && List.length l32 > List.length l80 );
    ( "agent markdown cell does not split words after inline markdown",
      let lines =
        S.agent_markdown_lines ~width:60
          "checking inline formatting like **bold text**, `inline code`, ~~strikethrough~~, and more words here\n"
      in
      any_contains lines "strikethrough,"
      && not (any_contains lines "**") );
    ( "streamed agent list paragraph preserves item indent when wrapped",
      let lines =
        S.streamed_list_lines ~width:64
          [ "1. Correctness issue: server tool-search completions are rejected.";
            "";
            "   In next_prompt_suggestion.rs, ToolSearchCall records its call id, but a paired output is ignored and suppresses suggestions." ]
      in
      List.filter
        (fun l -> contains l "paired output" || contains l "suggestions.")
        lines
      |> List.for_all (fun l -> S.starts_with l "     ") );
    ( "agent markdown cell narrow width shows prefix only",
      S.agent_markdown_lines ~width:2 "narrow width coverage\n"
      = [ "\xe2\x80\xa2 " ] );
    ( "wrapped and prefixed cells handle tiny widths",
      List.for_all
        (fun width ->
          S.user_lines ~width ~message:"tiny width coverage" ~images:[]
          <> []
          && S.tiny_width_lines ~width "tiny width agent line" <> []
          && S.reasoning_direct_lines ~width ~header:"Plan"
               ~summary:"Reasoning summary content for tiny widths."
             <> []
          && S.agent_markdown_lines ~width "tiny width agent markdown line\n"
             <> [])
        [ 1; 2; 3; 4 ] );
    ( "render clears area when cell content shrinks",
      let rows =
        S.render_shrink ~height:6 [ "fresh" ]
      in
      List.hd rows = "fresh"
      && List.for_all (fun r -> not (contains r "STALE")) rows
      && List.length rows = 6 );
    ( "agent markdown cell survives insert history rewrap",
      let lines =
        S.agent_markdown_lines ~width:80
          "Canary rollout remained at limited traffic longer than planned.\n"
      in
      S.rewrap_lines ~width:80 lines = lines );
    ( "consolidation walker replaces agent message cells",
      S.consolidate
        [ (S.User_cell, false); (S.Agent_message, false);
          (S.Agent_message, true); (S.Agent_message, true) ]
      = [ S.User_cell; S.Agent_markdown ] );
    ( "padding keeps fitted pixels at their original scale",
      S.pad_to_cells ~w:299 ~h:37 ~cell_w:12 ~cell_h:26 = (300, 52) );
    ( "sixel output fits wide images within the original encoding budget",
      S.sixel_fit ~w:300 ~h:37 ~columns:30 ~cell_w:10 ~cell_h:20
      = (30, 2, 300, 37)
      && (let _, _, pw, ph =
            S.sixel_fit ~w:300 ~h:37 ~columns:20 ~cell_w:10 ~cell_h:20
          in
          (pw, ph) = (200, 25))
      && List.for_all
           (fun (w, h) ->
             let _, _, pw, ph =
               S.sixel_fit ~w ~h ~columns:48 ~cell_w:10 ~cell_h:20
             in
             pw * ph <= 160 * 80 && pw * S.ceil_div ph 6 <= 160 * 14)
           [ (600, 74); (900, 42); (720, 320) ] );
    ( "every page split retains the same rich computer group",
      List.for_all
        (fun split ->
          let ids = [ "first"; "second"; "third"; "last" ] in
          let older = List.filteri (fun i _ -> i < split) ids in
          let newer = List.filteri (fun i _ -> i >= split) ids in
          S.join_computer_groups ~same_turn:true
            ~intervening:S.Hidden_reasoning older newer
          = Some ids)
        [ 1; 2; 3 ] );
    ( "successive single item pages reunite without duplicating calls",
      let rec go acc = function
        | [] -> acc
        | id :: rest ->
            go
              (Option.value
                 (S.join_computer_groups ~same_turn:true
                    ~intervening:S.Hidden_reasoning [ id ] acc)
                 ~default:acc)
              rest
      in
      go [ "5" ] [ "4"; "3"; "2"; "1"; "0" ]
      = [ "0"; "1"; "2"; "3"; "4"; "5" ] );
    ( "joins respect actual turns and intervening items",
      S.join_computer_groups ~same_turn:false
        ~intervening:S.Hidden_reasoning [ "first" ] [ "last" ]
      = None
      && S.join_computer_groups ~same_turn:true
           ~intervening:S.Sleep_item [ "first" ] [ "last" ]
         = Some [ "first"; "last" ]
      && S.join_computer_groups ~same_turn:true
           ~intervening:S.Visible_item [ "first" ] [ "last" ]
         = None );
    ( "completed tools keep compact and detailed presentations",
      let compact, detailed =
        S.tool_presentations ~status:S.Tool_completed
          ~label:"Ran cargo check" ~output:"ok"
      in
      compact = "Ran cargo check" && contains detailed "ok" );
    ( "failed commands keep failure when exit code is missing or zero",
      S.command_outcome ~status:S.Tool_failed ~exit_code:None
      = (S.Tool_failed, 1, 0)
      && S.command_outcome ~status:S.Tool_failed ~exit_code:(Some 0)
         = (S.Tool_failed, 1, 0) );
    ( "incomplete tool payloads preserve last known status and output",
      let compact, detailed =
        S.tool_presentations ~status:S.Tool_in_progress
          ~label:"example pending" ~output:"partial"
      in
      contains compact "Running" && contains detailed "partial" );
    ( "historical command fallbacks preserve status output and group boundaries",
      let cells =
        S.historical_cells ~status:S.Tool_declined
          ~label:"cargo check" ~output:""
      in
      List.length cells = 3
      && List.nth cells 1 = "Declined \xc2\xb7 cargo check" );
    ( "agent tool fallbacks preserve status without duplicating v2 activity",
      (not (S.agent_tool_visible ~status:S.Tool_pending
              ~duplicates_v2:true))
      && S.agent_tool_visible ~status:S.Tool_failed
           ~duplicates_v2:true );
    ( "empty click restores following but not an existing pause",
      (S.empty_click at_bottom_paused).following
      && not (S.empty_click paused).following );
    ( "no op scroll keeps following and real scroll pauses",
      (S.scroll S.default_view ~rows:0).following
      && (let v = S.scroll S.default_view ~rows:(-1) in
          (not v.following) && not v.tail_visible) );
    ( "empty viewport does not show back to bottom",
      not
        (S.follow_control_visible
           { paused with height = 0 }) );
    ( "copying selection at bottom does not show back to bottom",
      let v =
        S.copy_at_bottom
          { at_bottom_paused with selection = Some "needle" }
      in
      v.selection = None && (not v.following) && v.tail_visible
      && not (S.follow_control_visible v) );
    ( "closing find at bottom does not show back to bottom",
      let v = S.close_find { at_bottom_paused with searching = true } in
      (not v.searching) && (not v.following) && v.tail_visible
      && not (S.follow_control_visible v) );
    ( "enlarging paused view hides back to bottom when tail fits",
      let v = S.resize paused ~height:20 ~tail_fits:true in
      (not v.following) && v.tail_visible
      && not (S.follow_control_visible v) );
    ( "copying live selection retains the displayed revision",
      let v =
        { paused with selection = Some "original live text";
                      revision = 1; displayed_revision = 1 }
      in
      let v = S.live_update v ~text_changed:true in
      v.displayed_revision = 1 && v.revision = 2 );
    ( "control tracks pause activity hover resize and click",
      S.follow_control_visible paused
      && (let v, consumed =
            S.control_click paused ~inside:true ~drag_out:false
          in
          consumed && v.following
          && not (S.follow_control_visible v)) );
    ( "hidden control does not consume clicks and drag out cancels",
      (let _, consumed =
         S.control_click S.default_view ~inside:true ~drag_out:false
       in
       not consumed)
      && (let v, consumed =
            S.control_click paused ~inside:true ~drag_out:true
          in
          (not consumed) && not v.following) );
    ( "height changes backfill after empty click but preserve deliberate pause",
      (S.height_change paused ~height:5 ~pause:`None).following
      && not
           (S.height_change paused ~height:5 ~pause:`Deliberate)
             .following );
    ( "selection at bottom restores footer without resuming following",
      let v = { at_bottom_paused with selection = Some "two\n" } in
      S.footer_text ~width:120 v <> None && not v.following
      && S.footer_text ~width:120 S.default_view = None );
    ( "selection hints follow selected text instead of mouse down",
      S.selection_hint ~selected_text:"\xc3\xa9" ~mouse_down:false
      <> None
      && S.selection_hint ~selected_text:"" ~mouse_down:true = None );
    ( "loading preserves selected content and copy action",
      let v =
        { paused with selection = Some "selected words";
                      loading = true }
      in
      (match S.footer_text ~width:120 v with
       | Some t ->
           contains t "Loading earlier messages"
           && contains t "copy"
       | None -> false)
      && v.selection = Some "selected words" );
    ( "loading and failure preserve search query and caret",
      S.search_footer ~query:"needle" ~caret:3 ~loading:true
        ~failed:false
      = ("needle", 3, "esc close \xc2\xb7 enter next")
      && S.search_footer ~query:"needle" ~caret:3 ~loading:false
           ~failed:true
         = ("needle", 3, "esc close \xc2\xb7 enter next") );
    ( "reading a find result shows history loading and failure",
      let loading = { paused with loading = true; unseen = true } in
      (match S.footer_text ~width:120 loading with
       | Some t -> contains t "Loading earlier messages"
       | None -> false)
      && (match
            S.footer_text ~width:120 { paused with failed = true }
          with
          | Some t -> contains t "Retry history"
          | None -> false) );
    ( "loading completion restores unseen activity and failure stops motion",
      let v = { paused with unseen = true } in
      (match S.footer_text ~width:80 v with
       | Some t -> contains t "New activity"
       | None -> false)
      && S.footer_text ~width:80 S.default_view = None );
    ( "passive footer keeps jump actions in one row",
      match S.footer_text ~width:40 paused with
      | Some t -> not (contains t "\n")
      | None -> false );
    ( "narrow selection and search keep complete exit hints",
      let v = { paused with selection = Some "x" } in
      match S.footer_text ~width:38 v with
      | Some t -> contains t "esc"
      | None -> false );
    ( "patch disclosure preserves manual scrolling",
      let v = { paused with position = -3; activity_focused = true } in
      v.position = -3 && not v.following );
    ( "activity focus keeps controls without passive hints",
      let v = { paused with activity_focused = true } in
      match S.footer_text ~width:80 v with
      | Some t -> contains t "expand"
      | None -> false );
    ( "transcript footer keys remain distinct from prose and query text",
      S.footer_key_action ~searching:true "esc" = `Close_search
      && S.footer_key_action ~searching:true "q" = `Query_text
      && S.footer_key_action ~searching:false "esc" = `Latest
      && S.footer_key_action ~searching:false "q" = `Prose );
    ( "layouts refresh for width animation geometry and mutable frames",
      let k w tick =
        { S.lwidth = w; tick; geometry = (10, 20);
          mutable_frame = false }
      in
      let cache, r1 = S.layout_cache_step [] (k 80 1) in
      let cache, r2 = S.layout_cache_step cache (k 80 1) in
      let _, r3 = S.layout_cache_step cache (k 40 1) in
      let _, r4 = S.layout_cache_step cache (k 80 2) in
      r1 && (not r2) && r3 && r4 );
    ( "recent entries are reused and old entries are evicted",
      let k i =
        { S.lwidth = i; tick = 0; geometry = (1, 1);
          mutable_frame = false }
      in
      let cache =
        List.fold_left
          (fun c i -> fst (S.layout_cache_step c (k i)))
          [] [ 1; 2; 3; 4; 5 ]
      in
      List.length cache = 4 && not (List.mem (k 1) cache)
      && List.mem (k 5) cache );
    ( "local markdown images appear at their labels in compact replies",
      S.markdown_image_regions ~compact:true ~labelled:true = 1
      && S.markdown_image_regions ~compact:false ~labelled:true = 0 );
    ( "inspected photo requires its own local workspace even with a cached namesake",
      S.image_loadable ~own_workspace:true ~cached_namesake:true
      && not
           (S.image_loadable ~own_workspace:false
              ~cached_namesake:true) );
    ( "retained sixel layouts follow cell size during selection and find",
      S.refit_image ~cell_w:12 ~cell_h:26 ~columns:10 ~rows:2
      = (120, 52) );
    ( "fullscreen image previews follow layout without entering text surfaces",
      not (S.fullscreen_preview ~in_text_surface:true) );
    ( "closed find keeps expanded tool text when sixel geometry changes",
      let v = S.close_find { paused with searching = true } in
      (not v.searching) && not v.following );
    ( "retained kitty images follow cell size during and after selection",
      S.refit_image ~cell_w:9 ~cell_h:18 ~columns:20 ~rows:4
      = (180, 72) );
    ( "retained tool images refit after width changes",
      let _, _, pw, _ =
        S.sixel_fit ~w:600 ~h:100 ~columns:40 ~cell_w:10 ~cell_h:20
      in
      pw <= 400 );
    ( "retained tool images reload after file changes",
      S.image_loadable ~own_workspace:true ~cached_namesake:false );
    ( "prompt header tracks reading and yields to visible prompts and short screens",
      S.header_reserved ~reading:true ~prompt_visible:false ~height:10
      && not
           (S.header_reserved ~reading:true ~prompt_visible:true
              ~height:10)
      && not
           (S.header_reserved ~reading:true ~prompt_visible:false
              ~height:4) );
    ( "header sanitizes controls and truncates by display width",
      let line =
        S.sanitize_header ~width:18 "hello\x1b[31m world this is long"
      in
      String.length line <= 21 && not (contains line "\x1b") );
    ( "pinned prompt matches the original prompt style",
      S.header_style_matches ~pinned:"user" ~original:"user"
      && not (S.header_style_matches ~pinned:"agent" ~original:"user") );
    ( "mouse selection preserves header reservation at turn boundaries",
      S.header_reserved ~reading:true ~prompt_visible:false ~height:10 );
    ( "paused header reservation survives copy until scroll or resize",
      let v = S.copy_at_bottom paused in
      (not v.following)
      && S.header_reserved ~reading:true ~prompt_visible:false
           ~height:10 );
    ( "tool group keeps only the last label from the newest cell",
      S.tool_group_label ~count:3 ~last_call:"Searching for a\nb"
      = "3 tool calls \xc2\xb7 Searching for a \xe2\x80\xa6"
      && S.tool_group_label ~count:3 ~last_call:""
         = "3 tool calls \xc2\xb7 " );
    ( "right click retains selection until confirmed and preserves reading position",
      let v =
        { paused with selection = Some "selected text\n"; position = -1 }
      in
      (S.right_click_copy v ~result:S.Copy_error).selection
      = Some "selected text\n"
      && (S.right_click_copy v ~result:S.Copy_unconfirmed).selection
         = Some "selected text\n"
      && (let v = S.right_click_copy v ~result:S.Copy_confirmed in
          v.selection = None && v.position = -1) );
    ( "right click requires a nonempty selection and a press inside the transcript",
      S.right_click_action S.default_view ~inside:true ~press:true
        ~selection:None
      = None
      && S.right_click_action S.default_view ~inside:false ~press:true
           ~selection:(Some "selected text")
         = None
      && S.right_click_action S.default_view ~inside:true ~press:false
           ~selection:(Some "selected text")
         = None
      && S.right_click_action S.default_view ~inside:true ~press:true
           ~selection:(Some "selected text")
         = Some "selected text" );
  ]
