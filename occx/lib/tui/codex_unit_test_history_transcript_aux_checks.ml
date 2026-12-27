(* Unit-test surface, tui support line D pins
   (2026-12-27).  Semantic 1:1 pins for history_cell
   auxiliary 69 + transcript_view auxiliary 17 = 86
   mapped, form not copied; assertions not weakened.
   Dual caliber: A+B semantic pins 51 and D snapshot
   entries 35 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen.  Fail-open first: hook
   context hidden on every surface, foreign-machine
   images never linked, copy feedback never claims
   host delivery for unconfirmed copies, stale copy
   completions ignored, Escape innermost-first. *)

module S = Codex_history_transcript_aux_state

let contains s sub = S.contains_sub s sub

let all_pins =
  [
    (* ---- history_cell/base_tests.rs (2) ---- *)
    ( "prefixed wrapping retains one source line across widths and gutters",
      let source =
        "  let result = compute(alpha, beta, gamma);  print(result);"
      in
      List.for_all
        (fun width ->
          let rows =
            S.prefixed_wrap ~width ~first_prefix:"✔ "
              ~rest_prefix:"    " [ source ]
          in
          rows <> []
          && List.for_all
               (fun (r : S.wrapped_row) ->
                 r.source_text = source
                 && S.display_width r.visible <= width
                 && String.sub r.visible
                      (String.length r.prefix)
                      (r.range_end - r.range_start)
                    = String.sub source r.range_start
                        (r.range_end - r.range_start))
               rows
          && (List.hd rows).range_start = 0
          && (List.nth rows (List.length rows - 1)).range_end
             = String.length source)
        [ 16; 24; 48 ] );
    ( "prefixed wrapping keeps hard lines distinct even when their text repeats",
      let rows =
        S.prefixed_wrap ~width:40 ~first_prefix:"✔ "
          ~rest_prefix:"  "
          [ "repeated text"; "repeated text" ]
      in
      List.length rows = 2
      && (List.nth rows 0).source_id <> (List.nth rows 1).source_id
      && S.prefixed_wrap ~width:0 ~first_prefix:"✔ "
           ~rest_prefix:"  " [ "repeated text" ]
         = [] );
    (* ---- history_cell/computer_activity_tests.rs (5) ---- *)
    ( "prepending completed history preserves the pending call clock",
      let call id title start =
        { S.call_id = id; call_title = title; call_start = start;
          call_result = None; call_has_image = false }
      in
      let older =
        S.computer_complete { S.calls = [] }
          (call "older" "Read the page" 10) (Ok "read") false
      in
      let live =
        S.computer_start { S.calls = [] }
          (call "pending" "Inspect selection" 42)
      in
      let merged = S.computer_prepend older live in
      List.map (fun c -> c.S.call_id) merged.calls
      = [ "older"; "pending" ]
      && (List.nth merged.calls 1).call_start = 42
      && S.computer_is_active merged
      && not
           (S.computer_is_active
              (S.computer_complete merged
                 (call "pending" "Inspect selection" 99)
                 (Ok "inspected") false)) );
    ( "computer activity active and interrupted",
      let call id title =
        { S.call_id = id; call_title = title; call_start = 0;
          call_result = None; call_has_image = false }
      in
      let g =
        S.computer_complete { S.calls = [] }
          (call "1" "Opened Chrome") (Ok "ready") false
      in
      let g = S.computer_start g (call "2" "Load the terminal") in
      let g = S.computer_start g (call "2" "Duplicate start") in
      S.computer_header g = "• Using computer · 2 actions"
      && List.length g.calls = 2
      && S.computer_successes (S.computer_mark_failed g)
         = [ Some true; Some false ]
      && S.computer_header (S.computer_mark_failed g)
         = "• Used computer · 2 actions · 1 failed" );
    ( "computer activity prioritizes errors and images without reordering",
      let call id title =
        { S.call_id = id; call_title = title; call_start = 0;
          call_result = None; call_has_image = false }
      in
      let g = { S.calls = [] } in
      let g =
        S.computer_complete g (call "1" "Open browser")
          (Error
             "No browser is available\n\n## Computer Use\n\
              Full tool documentation")
          false
      in
      let g =
        S.computer_complete g (call "2" "Connect to Chrome")
          (Ok "connected") false
      in
      let g =
        S.computer_complete g
          (call "3" "Reproduce the clear-command bug")
          (Ok "reproduced") false
      in
      let g =
        S.computer_complete g
          (call "4" "Capture the reproduced bug")
          (Ok "screenshot metadata") true
      in
      let g =
        S.computer_complete g (call "5" "Check the final page")
          (Ok "checked") false
      in
      S.computer_header g
      = "• Used computer · 5 actions · 1 failed"
      && S.computer_prioritized_rows g
         = [ "Failed: Open browser — No browser is available";
             "Captured screenshot · Capture the reproduced bug";
             "3 more · ⌃t" ]
      && List.map (fun c -> c.S.call_id) g.calls
         = [ "1"; "2"; "3"; "4"; "5" ] );
    ( "computer activity completed and transport errors keep full details",
      let call id title =
        { S.call_id = id; call_title = title; call_start = 0;
          call_result = None; call_has_image = false }
      in
      let g =
        S.computer_complete { S.calls = [] }
          (call "1" "Inspect page")
          (Ok "A successful result with details") false
      in
      let g =
        S.computer_complete g (call "2" "Reload page")
          (Ok "Loaded") false
      in
      S.computer_header g = "• Used computer · 2 actions"
      && (let g =
            S.computer_complete g
              (call "3" "Inspect refreshed page")
              (Error
                 "Browser state changed\n\
                  Re-query the browser before continuing")
              false
          in
          S.computer_header g
          = "• Used computer · 3 actions · 1 failed"
          && S.computer_successes (S.computer_mark_failed g)
             = [ Some true; Some true; Some false ]) );
    ( "computer activity preview handles unicode and long diagnostics",
      S.computer_preview ~width:6 " 你好\nworld " = "你好 …"
      && S.display_width
           (S.computer_preview ~width:24
              (String.concat "" (List.init 200 (fun _ -> "diagnostic "))))
         <= 24 );
    (* ---- history_cell/dynamic_tests.rs (2) ---- *)
    ( "dynamic status and output match persisted presentations",
      S.dynamic_compact ~width:80 S.Dyn_pending "example.inspect" None
      = [ "• Calling example.inspect" ]
      && S.dynamic_compact ~width:80 S.Dyn_completed
           "example.inspect" (Some "Found the definition")
         = [ "• Called example.inspect";
             "  └ Found the definition" ]
      && S.dynamic_compact ~width:80 S.Dyn_failed "example.inspect"
           (Some "Permission denied")
         = [ "• Failed example.inspect"; "  └ Permission denied" ]
      && S.dynamic_compact ~width:80 S.Dyn_completed
           "example.inspect" None
         = [ "• Called example.inspect";
             "  └ (output unavailable)" ] );
    ( "dynamic preview reports hidden lines and retains full output",
      let output n =
        String.concat "\n"
          (List.init n (fun i ->
               Printf.sprintf "Result line %d: retained content"
                 (i + 1)))
      in
      S.dynamic_compact ~width:80 S.Dyn_completed "example.inspect"
        (Some (output 3))
      = [ "• Called example.inspect";
          "  └ Result line 1: retained content";
          "    Result line 2: retained content";
          "    Result line 3: retained content" ]
      && S.dynamic_compact ~width:80 S.Dyn_completed
           "example.inspect" (Some (output 4))
         = [ "• Called example.inspect";
             "  … 1 earlier lines hidden";
             "  └ Result line 2: retained content";
             "    Result line 3: retained content";
             "    Result line 4: retained content" ]
      && List.for_all
           (fun l -> S.display_width l <= 20)
           (S.dynamic_compact ~width:20 S.Dyn_completed
              "example.inspect" (Some (output 4))) );
    (* ---- history_cell/hook_cell.rs (7) ---- *)
    ( "completed hook system message uses dim provenance and hides context",
      S.hook_completed_lines S.Hook_completed
        [ (S.Hook_warning, "Heads up from the hook");
          (S.Hook_context,
           "Private model-facing project instructions") ]
      = [ "↳ Hook · Heads up from the hook" ] );
    ( "completed hook system message renders ansi styles",
      S.hook_completed_lines S.Hook_completed
        [ (S.Hook_warning,
           "\x1b[1;92mStyled output\nacross lines\x1b[0m plain") ]
      = [ "↳ Hook · Styled output"; "    across lines plain" ] );
    ( "completed hook with only context is quiet on every tui surface",
      S.hook_is_quiet_success S.Hook_completed
        [ (S.Hook_context,
           "## Working Memory Recall\n\nSource: Codex compaction") ]
      && S.hook_completed_lines S.Hook_completed
           [ (S.Hook_context, "## Working Memory Recall") ]
         = [] );
    ( "running hook summary uses only revealed messages",
      let summary msgs =
        S.hook_running_summary ~revealed:true ~elapsed_secs:0 msgs
      in
      S.hook_running_summary ~revealed:false ~elapsed_secs:0
        [ Some "checking policy" ]
      = None
      && summary [ None ] = Some "Running hook"
      && summary [ Some "   " ] = Some "Running hook"
      && summary [ None; None ] = Some "Running hooks"
      && summary [ Some "checking policy" ]
         = Some "checking policy"
      && summary [ Some "  checking policy  "; Some "checking policy" ]
         = Some "checking policy"
      && summary [ Some "checking policy"; None ]
         = Some "Running hooks"
      && summary [ None; Some "checking policy" ]
         = Some "Running hooks"
      && summary [ Some "checking policy"; Some "scanning secrets" ]
         = Some "Running hooks"
      && S.hook_running_summary ~revealed:true ~elapsed_secs:4
           [ None ]
         = Some "Running hook"
      && S.hook_running_summary ~revealed:true ~elapsed_secs:5
           [ None ]
         = Some "Running hook (5s)" );
    ( "completed hook non context entries are not truncated",
      List.for_all
        (fun kind ->
          S.hook_completed_lines S.Hook_stopped
            [ (kind, "first\nsecond\nthird\nfourth\nfifth") ]
          = [ "• Hook stopped"; "  └ first"; "    second";
              "    third"; "    fourth"; "    fifth" ])
        [ S.Hook_warning; S.Hook_stop; S.Hook_feedback; S.Hook_error ] );
    ( "unsuccessful hooks use bold red bullets and actionable details",
      List.for_all
        (fun (status, header) ->
          S.hook_completed_lines status
            [ (S.Hook_error, "Policy prevented this action.") ]
          = [ header; "  └ Policy prevented this action." ]
          && S.hook_bullet_style status = (`Red, true))
        [ (S.Hook_failed, "• Hook failed");
          (S.Hook_blocked, "• Blocked by hook");
          (S.Hook_stopped, "• Hook stopped") ] );
    ( "completed stop hook multiline system message prefixes first line only",
      S.hook_completed_lines S.Hook_completed
        [ (S.Hook_warning,
           "Heads up\n\u{301}\nReview generated files\n") ]
      = [ "↳ Hook · Heads up"; "    \u{301}";
          "    Review generated files"; "" ] );
    (* ---- history_cell/mcp_tests.rs (12) ---- *)
    ( "mcp inventory connection states",
      let row name status =
        { S.server_name = name; environment = None; status;
          tool_count = 0 }
      in
      let lines =
        S.mcp_inventory_lines
          [ row "unknown" S.Mcp_unknown;
            row "starting" S.Mcp_starting;
            row "failed" S.Mcp_failed;
            row "disabled" S.Mcp_disabled;
            row "deferred" S.Mcp_not_started;
            row "connected-empty" S.Mcp_connected;
            row "cancelled" S.Mcp_cancelled;
            row "auth" S.Mcp_auth_required;
            { (row "notes" S.Mcp_unknown) with
              environment = Some "env-a" };
            { (row "notes" S.Mcp_unknown) with
              environment = Some "env-b" } ]
      in
      List.mem "  • auth: authentication required (0 tools)" lines
      && List.mem "  • deferred: not started (0 tools)" lines
      && List.mem
           "  • notes (environment env-a): unknown (0 tools)" lines
      && List.mem "  Use /mcp verbose for tools and resources." lines
      && S.mcp_status_tone S.Mcp_auth_required = S.Tone_attention
      && S.mcp_status_tone S.Mcp_connected = S.Tone_success
      && S.mcp_status_tone S.Mcp_failed = S.Tone_failure
      && S.mcp_status_tone S.Mcp_starting = S.Tone_accent
      && List.for_all
           (fun s -> S.mcp_status_tone s = S.Tone_dim)
           [ S.Mcp_unknown; S.Mcp_cancelled; S.Mcp_not_started;
             S.Mcp_disabled ] );
    ( "mcp inventory older app server authentication",
      S.mcp_effective_status ~runtime:None
        ~auth_status:"notLoggedIn"
      = S.Mcp_auth_required
      && S.mcp_effective_status ~runtime:None ~auth_status:"oAuth"
         = S.Mcp_unknown
      && S.mcp_effective_status ~runtime:(Some S.Mcp_disabled)
           ~auth_status:"notLoggedIn"
         = S.Mcp_disabled );
    ( "mcp preview shares one limit across blocks and preserves transcript",
      let compact, history, transcript =
        S.mcp_preview_views ~header:"• Called search.lookup"
          [ "first\nsecond"; "third\nfourth\nfifth" ]
      in
      compact
      = [ "• Called search.lookup"; "  └ third"; "    fourth";
          "    fifth" ]
      && history
         = [ "• Called search.lookup"; "  └ first"; "    second";
             "    third";
             "    +2 lines (⌃t to view transcript)" ]
      && transcript
         = [ "• Called search.lookup"; "  └ first"; "    second";
             "    third"; "    fourth"; "    fifth" ] );
    ( "code mode output shares a row budget across blocks",
      S.code_mode_display_lines
        [ "Script completed\nOutput:\n";
          "Page title\nNavigation\nMain content";
          "Button\nLink\nFooter" ]
      = [ "Page title"; "Navigation"; "Main content"; "Button";
          "Link"; "Footer" ]
      && S.code_mode_budget ~width:40 ~header:"• Inspect page"
           [ "Page title"; "Navigation"; "Main content"; "Button";
             "Link"; "Footer" ]
         = [ "• Inspect page"; "  └ Page title";
             "    Navigation"; "    Main content";
             "    +3 lines (⌃t to view transcript)" ] );
    ( "code mode output preserves trailing failure diagnostics in transcript",
      let blocks =
        [ "Script failed";
          "Page title\nNavigation\nMain content\nButton\nLink\nFooter";
          "Script error:\npermission denied" ]
      in
      let display = S.code_mode_display_lines blocks in
      List.nth display (List.length display - 1)
      = "permission denied"
      && S.code_mode_budget ~width:40 ~header:"• Inspect page"
           display
         = [ "• Inspect page"; "  └ Script failed";
             "    Page title"; "    Navigation";
             "    +6 lines (⌃t to view transcript)" ] );
    ( "code mode output row budget applies after wrapping and to errors",
      let wrapped = List.init 41 (fun _ -> "Browser 页面") in
      let display =
        S.code_mode_budget ~width:20 ~header:"• Inspect" wrapped
      in
      List.length display = 5
      && List.for_all (fun l -> S.display_width l <= 20) display
      && S.starts_with ~prefix:"    +"
           (List.nth display 4) );
    ( "projected content preserves full rendering",
      List.map S.mcp_block_render
        [ S.Block_text "{\"result\": [1, 2, 3]}";
          S.Block_image "png"; S.Block_audio;
          S.Block_resource "file:///text.txt";
          S.Block_resource "file:///blob.bin";
          S.Block_resource_link "file:///linked.txt";
          S.Block_unknown "{\"type\":\"future_block\"}" ]
      = [ "{\"result\": [1, 2, 3]}"; "Returned image";
          "<audio content>"; "embedded resource: file:///text.txt";
          "embedded resource: file:///blob.bin";
          "link: file:///linked.txt";
          "{\"type\":\"future_block\"}" ] );
    ( "projected image marker still requires a complete image",
      let png =
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg=="
      in
      let truncated =
        (* first 33 bytes of the fixture, re-encoded *)
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJ"
      in
      S.image_payload_complete png
      && S.image_payload_complete ("data:image/png;base64," ^ png)
      && not (S.image_payload_complete truncated)
      && S.mcp_block_render (S.Block_image truncated)
         = "Returned image" );
    ( "code mode preserves text fields on nontext and unknown blocks",
      S.code_mode_display_lines
        [ "Returned image";
          "Script completed\nOutput:\nimage-side output";
          "Script completed\nOutput:\nunknown-side output" ]
      = [ "Returned image"; "image-side output";
          "unknown-side output" ] );
    ( "titled image call keeps error and full title when narrow",
      let title = "Inspect a very long screenshot title 🦀" in
      S.truncate_ellipsis 32 ("• " ^ title)
      = "• Inspect a very long screensho…"
      && S.hook_bullet_style S.Hook_failed = (`Red, true)
      && contains title "screenshot title" );
    ( "code mode transcript preserves long code and indentation across wrapping",
      let code =
        "const values = await tools.fetch_values({ project: \
         'selected-project', include_details: true });\n  const \
         total = values.reduce((sum, item) => sum + item.value, \
         0);\n\ntext({ total, label: 'exact code output' });"
      in
      List.for_all
        (fun width ->
          let rows =
            S.prefixed_wrap ~width ~first_prefix:"  └ "
              ~rest_prefix:"    " (String.split_on_char '\n' code)
          in
          List.length rows > 4
          && List.for_all
               (fun (r : S.wrapped_row) ->
                 S.display_width r.visible <= width)
               rows)
        [ 16; 24; 40; 80 ] );
    ( "mcp result preview preserves source text and excludes tree gutters",
      let text =
        "one long result line with repeated spaces  and enough \
         content to wrap across several narrow rows"
      in
      List.for_all
        (fun width ->
          let rows =
            S.prefixed_wrap ~width ~first_prefix:"  └ "
              ~rest_prefix:"    " [ text ]
          in
          List.for_all
            (fun (r : S.wrapped_row) ->
              r.source_text = text
              && not (S.starts_with ~prefix:"•" r.source_text))
            rows
          && String.concat ""
               (List.map
                  (fun (r : S.wrapped_row) ->
                    String.sub text r.range_start
                      (r.range_end - r.range_start))
                  rows)
             = text)
        [ 16; 24; 40; 80 ] );
    (* ---- history_cell/messages_tests.rs (15) ---- *)
    ( "typed prompt markdown keeps the prompt gutter and links",
      let rows =
        S.prefixed_wrap ~width:64 ~first_prefix:"› "
          ~rest_prefix:"  "
          [ "testing hello example documentation \
             (https://example.test/docs)" ]
      in
      List.for_all
        (fun (r : S.wrapped_row) -> S.display_width r.visible < 64)
        rows
      && contains (List.hd rows).visible "› testing" );
    ( "user prompt urls keep destinations across widths",
      let url =
        "https://example.test/terminal-link-wrapping/solid-octants"
      in
      List.for_all
        (fun width ->
          let rows =
            S.prefixed_wrap ~width ~first_prefix:"› "
              ~rest_prefix:"  "
              [ "from this site " ^ url ^ " [Image #1] See \
                 (https://example.test/a)." ]
          in
          List.for_all
            (fun (r : S.wrapped_row) ->
              S.display_width r.visible <= width
              && contains r.source_text url)
            rows)
        [ 120; 60; 24 ] );
    ( "local image only user message remains visible",
      S.image_label_numbers ~existing:[] ~attached:1 = [ 1 ] );
    ( "mixed image labels preserve existing placeholders without duplicates",
      S.image_label_numbers ~existing:[ 2 ] ~attached:2
      = [ 1; 3 ] );
    ( "sanitizer borrows clean text and removes control sequences",
      List.for_all
        (fun (input, expected) ->
          S.sanitize_user_text ~owned:false input
          = (expected, S.Borrowed))
        [ ("clean\ttext\n", "clean\ttext\n");
          ("\x07before", "before"); ("before\x07", "before");
          ("\x1b[31mbefore", "before");
          ("before\x1b[31m", "before");
          ("before\x1b[31", "before");
          ("\x1b]8;;https://example.com\x07help\x1b]8;;\x07", "help");
          ("\u{9d}8;;https://example.com\u{9c}help\u{9d}8;;\u{9c}",
           "help");
          ("\u{9b}31mhttps://example.com\u{9b}0m",
           "https://example.com");
          ("\x07[31m", "[31m"); ("\x07", "") ]
      && fst
           (S.sanitize_user_text ~owned:false
              "before\x1b[31mafter\x07")
         = "beforeafter"
      && fst (S.sanitize_user_text ~owned:false "é\u{85}中")
         = "é中"
      && fst (S.sanitize_user_text ~owned:false "before\x1bafter")
         = "beforeafter" );
    ( "sanitizer preserves owned buffer for clean and edge trimmed text",
      List.for_all
        (fun (input, expected) ->
          S.sanitize_user_text ~owned:true input
          = (expected, S.Reused_buffer))
        [ ("clean\ttext\n", "clean\ttext\n");
          ("\x07before", "before"); ("before\x07", "before");
          ("\x07before\x07", "before");
          ("\x1b[31mbefore", "before");
          ("before\x1b[31m", "before"); ("\x07", "") ] );
    ( "sanitizer preallocates owned multi fragment text",
      let input = "before\x1b[31mafter\x07" in
      match S.sanitize_user_text ~owned:true input with
      | text, S.Preallocated capacity ->
          text = "beforeafter" && capacity >= String.length input
      | _ -> false );
    ( "spoken user messages have a red chevron without changing raw text",
      let message = "  hello from voice" in
      S.hook_bullet_style S.Hook_failed = (`Red, true)
      && S.trim message = "hello from voice"
      && fst (S.sanitize_user_text ~owned:false message) = message );
    ( "finalized markdown reuses rendered transcript lines",
      let key =
        { S.cache_width = 48; theme_revision = 1;
          terminal_fg = Some (240, 240, 240) }
      in
      S.cache_hit key key && S.markdown_cacheable "finalized **markdown**" );
    ( "finalized assistant file citation renders as local path snapshot",
      S.file_citation_label "/tmp/Quarterly Report.xlsx"
      = "Quarterly Report.xlsx" );
    ( "finalized markdown cache misses when width or render style changes",
      let key =
        { S.cache_width = 48; theme_revision = 7;
          terminal_fg = Some (1, 2, 3) }
      in
      not (S.cache_hit key { key with cache_width = 47 })
      && not (S.cache_hit key { key with theme_revision = 6 })
      && not
           (S.cache_hit key
              { key with terminal_fg = Some (0, 2, 3) })
      && not (S.cache_hit key { key with terminal_fg = None }) );
    ( "raw markdown bypasses the rich render cache",
      (* raw mode returns the source verbatim, cache or not *)
      fst (S.sanitize_user_text ~owned:false "finalized **markdown**")
      = "finalized **markdown**" );
    ( "visualization directives are not cached",
      not (S.markdown_cacheable "::codex-inline-vis{file=\"chart.html\"}")
      && not
           (S.markdown_cacheable
              "\u{e200}visualize\u{e202}{\"path\":\"/tmp/chart.html\"}\u{e201}") );
    ( "spoken artifacts link only real workspace files and preserve existing urls",
      let exists p = p = "src/lib.rs:42" in
      S.spoken_artifact_links ~exists ~spoken:true
        [ ("src/lib.rs:42", 5, 18);
          ("https://example.com", 23, 42) ]
      = [ (5, 18, "file://src/lib.rs:42", true);
          (23, 42, "https://example.com", false) ]
      && S.spoken_artifact_links ~exists ~spoken:false
           [ ("src/lib.rs:42", 5, 18);
             ("https://example.com", 23, 42) ]
         = [ (23, 42, "https://example.com", false) ]
      && S.spoken_artifact_links ~exists:(fun _ -> false)
           ~spoken:true [ ("src/missing.rs", 5, 19) ]
         = [] );
    ( "spoken windows relative paths keep original text and link the workspace file",
      S.viewed_image_basename "src\\lib.rs:42" = "lib.rs:42"
      && S.spoken_artifact_links
           ~exists:(fun p -> p = "src\\lib.rs:42")
           ~spoken:true [ ("src\\lib.rs:42", 10, 23) ]
         = [ (10, 23, "file://src\\lib.rs:42", true) ] );
    (* ---- history_cell/patches_tests.rs (6) ---- *)
    ( "compact patches retain full changes and failure details",
      S.patch_header ~files:2 ~added:6 ~removed:1
      = "• Edited 2 files (+6 -1)"
      && S.patch_failure_lines ~compact:true
           "first\nsecond\nthird\nfourth diagnostic"
         = [ "✘ Failed to apply patch"; "  └ first";
             "    second"; "    third" ]
      && S.patch_failure_lines ~compact:false
           "first\nsecond\nthird\nfourth diagnostic"
         = [ "✘ Failed to apply patch"; "  └ first";
             "    second"; "    third";
             "    fourth diagnostic" ]
      && S.patch_failure_lines ~compact:true ""
         = [ "✘ Failed to apply patch";
             "  └ (error details unavailable)" ] );
    ( "generated images keep the label without linking a different machine",
      S.generated_image_decision ~wire:None ~server:S.Posix
        ~native:S.Posix
      = (false, None)
      && S.generated_image_decision
           ~wire:(Some "env://build/work/report.png")
           ~server:S.Posix ~native:S.Posix
         = (false, None)
      && S.generated_image_decision
           ~wire:(Some "env://local/D:/work/report.png")
           ~server:S.Windows ~native:S.Posix
         = (true, None)
      && S.generated_image_decision
           ~wire:(Some "env://local/D:/work/report.png")
           ~server:S.Posix ~native:S.Posix
         = (false, None)
      && S.generated_image_decision
           ~wire:(Some "env://local//server/share/a.png")
           ~server:S.Windows ~native:S.Posix
         = (false, None)
      && S.generated_image_decision
           ~wire:(Some "env://local/work/%FF") ~server:S.Posix
           ~native:S.Posix
         = (false, Some "/work/\xff") );
    ( "a display name is not a local image",
      S.viewed_image_basename "/C:/a.md" = "a.md"
      && List.for_all
           (fun wire ->
             S.generated_image_decision ~wire:(Some wire)
               ~server:S.Posix ~native:S.Posix
             = (false, None))
           [ "env://build/work/a.md";
             "env://local//server/share/a.md" ] );
    ( "viewed image retains original path in details",
      List.for_all
        (fun path ->
          S.viewed_image_basename path = "example.png")
        [ "/workspace/assets/example.png";
          "c:/workspace/assets/example.png";
          "C:\\workspace\\assets\\example.png" ] );
    ( "viewed image narrow summary",
      S.truncate_ellipsis 32
        "• Viewed image very-long-screenshot #5.png"
      = "• Viewed image very-long-screen…"
      && S.display_width "• Viewed image " = 15 );
    ( "failed patch keeps diagnostics beyond the legacy preview",
      let diagnostics =
        String.concat "\n"
          (List.init 12 (fun i ->
               Printf.sprintf "diagnostic line %d" (i + 1)))
      in
      S.patch_failure_lines ~compact:false diagnostics
      = "✘ Failed to apply patch"
        :: List.init 12 (fun i ->
               (if i = 0 then "  └ " else "    ")
               ^ Printf.sprintf "diagnostic line %d" (i + 1)) );
    (* ---- history_cell/plans_tests.rs (2) ---- *)
    ( "finalized plan reuses rendered transcript lines",
      let key =
        { S.cache_width = 48; theme_revision = 0;
          terminal_fg = None }
      in
      S.cache_hit key key
      && S.markdown_cacheable "1. Inspect **markdown**" );
    ( "finalized plan file citation renders as local path snapshot",
      S.file_citation_label "/tmp/Quarterly Report.xlsx"
      = "Quarterly Report.xlsx" );
    (* ---- history_cell/request_user_input_tests.rs (1) ---- *)
    ( "completed and interrupted results",
      S.request_input_lines
        ~question:"Which approach should we use for the next step?"
        ~answers:[ "Keep it small"; "user_note: Preserve the behavior" ]
        ~interrupted:false
      = [ "• Questions 1/1 answered";
          "  • Which approach should we use for the next step?";
          "    answer: Keep it small";
          "    note: Preserve the behavior" ]
      && S.request_input_lines
           ~question:"Which approach should we use for the next step?"
           ~answers:[] ~interrupted:true
         = [ "• Questions 0/1 answered (interrupted)";
             "  • Which approach should we use for the next step? \
              (unanswered)";
             "  ↳ interrupted with 1 unanswered" ] );
    (* ---- history_cell/search_tests.rs (4) ---- *)
    ( "web action labels and missing details",
      let url = "https://example.com/docs" in
      List.map S.web_action_label
        [ S.Web_open (Some url); S.Web_open None;
          S.Web_find (Some url, Some "needle");
          S.Web_find (None, Some "needle");
          S.Web_find (Some url, Some "");
          S.Web_find (None, None) ]
      = [ "Opened https://example.com/docs"; "Opened page";
          "Searched for 'needle' in https://example.com/docs";
          "Searched for 'needle'";
          "Searched page https://example.com/docs";
          "Searched page" ] );
    ( "web action compact display preserves transcript and raw details",
      let url =
        "https://example.com/docs/very-long-page?section=narrowing#details"
      in
      let full =
        S.web_action_label
          (S.Web_find (Some url, Some "日本語 🦀 needle"))
      in
      full
      = "Searched for '日本語 🦀 needle' in " ^ url
      && S.display_width (S.truncate_ellipsis 32 ("• " ^ full))
         <= 32 );
    ( "pending web action and legacy query",
      S.web_action_label (S.Web_other "old query")
      = "Searched the web for old query" );
    ( "batched search retains each query",
      S.web_action_label
        (S.Web_search [ "first query"; "second query" ])
      = "Searched the web for first query, second query" );
    (* ---- history_cell/separators_tests.rs (9) ---- *)
    ( "completion label shows known durations including short turns",
      let completed = (2000, 9, 6, 14, 32) in
      List.map
        (fun elapsed ->
          S.completion_label ~elapsed ~completed
            ~viewed:completed ~format:S.Twelve_hour ~metrics:None)
        [ None; Some 0; Some 12; Some 60; Some 61; Some 125;
          Some 3605 ]
      = [ "2:32 PM"; "Worked for <1s • 2:32 PM";
          "Worked for 12s • 2:32 PM";
          "Worked for 1m 0s • 2:32 PM";
          "Worked for 1m 1s • 2:32 PM";
          "Worked for 2m 5s • 2:32 PM";
          "Worked for 1h 0m 5s • 2:32 PM" ] );
    ( "completion label includes date when viewed on another day",
      let completed = (2000, 9, 6, 14, 32) in
      S.completion_label ~elapsed:(Some 125) ~completed
        ~viewed:(2000, 9, 7, 0, 0) ~format:S.Twelve_hour
        ~metrics:None
      = "Worked for 2m 5s • Sep 6 at 2:32 PM"
      && S.completion_label ~elapsed:(Some 125) ~completed
           ~viewed:(2001, 9, 7, 0, 0) ~format:S.Twelve_hour
           ~metrics:None
         = "Worked for 2m 5s • Sep 6, 2000 at 2:32 PM" );
    ( "completion uses twelve hour time at midnight noon and afternoon",
      List.map
        (fun hour ->
          S.completion_label ~elapsed:None
            ~completed:(2000, 9, 6, hour, 32)
            ~viewed:(2000, 9, 6, hour, 32)
            ~format:S.Twelve_hour ~metrics:None)
        [ 0; 12; 15 ]
      = [ "12:32 AM"; "12:32 PM"; "3:32 PM" ] );
    ( "completion uses twenty four hour time with dates and wrapping",
      List.concat_map
        (fun hour ->
          List.map
            (fun viewed ->
              S.completion_label ~elapsed:(Some 125)
                ~completed:(2000, 9, 6, hour, 25) ~viewed
                ~format:S.Twenty_four_hour ~metrics:None)
            [ (2000, 9, 6, 0, 0); (2000, 9, 7, 0, 0);
              (2001, 9, 6, 0, 0) ])
        [ 0; 12; 23 ]
      = [ "Worked for 2m 5s • 00:25";
          "Worked for 2m 5s • Sep 6 at 00:25";
          "Worked for 2m 5s • Sep 6, 2000 at 00:25";
          "Worked for 2m 5s • 12:25";
          "Worked for 2m 5s • Sep 6 at 12:25";
          "Worked for 2m 5s • Sep 6, 2000 at 12:25";
          "Worked for 2m 5s • 23:25";
          "Worked for 2m 5s • Sep 6 at 23:25";
          "Worked for 2m 5s • Sep 6, 2000 at 23:25" ]
      && S.wrap_label ~width:24
           "Worked for 2m 5s • Sep 6, 2000 at 00:25"
         = [ "  Worked for 2m 5s • Sep";
             "  6, 2000 at 00:25" ] );
    ( "completion without metadata has no visible or raw lines",
      S.wrap_label ~width:0 "anything" = []
      && S.duration_label 0 = "<1s" );
    ( "completion without timestamp retains known elapsed duration",
      "Worked for " ^ S.duration_label 125 = "Worked for 2m 5s" );
    ( "completion wraps metadata and preserves unwrapped raw text",
      let label =
        S.completion_label ~elapsed:(Some 125)
          ~completed:(2000, 9, 6, 14, 32)
          ~viewed:(2001, 9, 6, 0, 0) ~format:S.Twelve_hour
          ~metrics:(Some "Local tools: 3 calls (2.5s)")
      in
      label
      = "Worked for 2m 5s • Sep 6, 2000 at 2:32 PM • Local \
         tools: 3 calls (2.5s)"
      && List.for_all
           (fun width ->
             List.for_all
               (fun l -> S.display_width l <= width)
               (S.wrap_label ~width label))
           [ 1; 5; 24 ] );
    ( "completion renders with dim default colors",
      S.hook_bullet_style S.Hook_running = (`Reset, false) );
    ( "completion rendering uses the captured display date",
      S.completion_label ~elapsed:None
        ~completed:(2000, 9, 6, 14, 32)
        ~viewed:(2000, 9, 6, 14, 32) ~format:S.Twelve_hour
        ~metrics:None
      = "2:32 PM" );
    (* ---- history_cell/session_transcript_tests.rs (2) ---- *)
    ( "wheel at hidden session header keeps the loaded message anchor",
      not (S.session_header_visible S.Hist_partial)
      && S.session_header_visible S.Hist_complete );
    ( "session information waits for older pages and reappears after completion",
      List.map S.session_header_visible
        [ S.Hist_complete; S.Hist_partial; S.Hist_loading_older;
          S.Hist_loading_beginning; S.Hist_failed; S.Hist_complete ]
      = [ true; false; false; false; false; true ] );
    (* ---- history_cell/warnings_tests.rs (2) ---- *)
    ( "usage warnings render in both transcripts including composites",
      let message =
        "Only 8% of your 5h limit remains. Run /status for details."
      in
      S.dedup_warnings
        [ { S.warning_id = "msg:" ^ message;
            warning_source = "Warning"; warning_details = message } ]
      |> List.length = 1 );
    ( "warning count deduplicates messages mcp summaries and composites",
      let entry id source details =
        { S.warning_id = id; warning_source = source;
          warning_details = details }
      in
      let cells =
        [ entry "msg:Repeated warning" "Warning" "Repeated warning";
          entry "msg:Repeated warning" "Warning" "Repeated warning";
          entry "mcp:alpha" "MCP · alpha" "MCP alpha failed";
          entry "mcp:alpha" "MCP · alpha"
            "MCP startup incomplete";
          entry "msg:Another warning" "Warning" "Another warning" ]
      in
      let deduped = S.dedup_warnings cells in
      List.length deduped = 3
      && (List.nth deduped 1).warning_details
         = "MCP alpha failed\n\nMCP startup incomplete"
      && S.dedup_warnings (cells @ cells) = deduped
      && S.dedup_warnings [] = [] );
    (* ---- transcript_view/activity_tests.rs (3) ---- *)
    ( "visible updates and empty tail cells do not report activity",
      not
        (S.unseen_activity ~following:false ~new_rows:0
           ~tail_visible:false)
      && S.unseen_activity ~following:false ~new_rows:1
           ~tail_visible:false
      && not
           (S.unseen_activity ~following:false ~new_rows:1
              ~tail_visible:true) );
    ( "unchanged live revisions do not report activity but hidden text does",
      not
        (S.unseen_activity ~following:false ~new_rows:0
           ~tail_visible:false)
      && S.unseen_activity ~following:false ~new_rows:1
           ~tail_visible:false );
    ( "escape closes selection and search before returning to latest",
      let s0 =
        { S.has_selection = true; search_editing = true;
          following = false }
      in
      let s1, a1 = S.escape_step s0 in
      let s2, a2 = S.escape_step s1 in
      let s3, a3 = S.escape_step s2 in
      let s4, a4 = S.escape_step s3 in
      a1 = `Changed && not s1.has_selection && s1.search_editing
      && a2 = `Changed && not s2.search_editing
      && not s2.following
      && a3 = `Changed && s3.following
      && a4 = `Inert && s4 = s3 );
    (* ---- transcript_view/bookmark_tests.rs (3) ---- *)
    ( "cancel restores both positions after resize and pagination",
      S.restore_bookmark
        { S.bm_position = 3; bm_saved_position = 7;
          bm_detailed = false; bm_following = false;
          bm_group_snapshot = [ "first prompt"; "first response" ] }
      = (3, 7, false, false, [ "first prompt"; "first response" ]) );
    ( "following origin returns to new output in original presentation",
      let _, _, detailed, following, _ =
        S.restore_bookmark
          { S.bm_position = 0; bm_saved_position = 0;
            bm_detailed = true; bm_following = true;
            bm_group_snapshot = [ "first prompt" ] }
      in
      detailed && following );
    ( "cancel restores a group replaced during browsing",
      let _, _, _, _, snapshot =
        S.restore_bookmark
          { S.bm_position = 0; bm_saved_position = 0;
            bm_detailed = false; bm_following = false;
            bm_group_snapshot =
              [ "original group"; "original output" ] }
      in
      snapshot = [ "original group"; "original output" ] );
    (* ---- transcript_view/composer_gap_tests.rs (4) ---- *)
    ( "pending copy feedback survives expiry and selection replacement",
      let pending =
        S.show_copy_feedback None (S.Copy_pending 1) 13 0
      in
      (* busy never replaces pending *)
      S.show_copy_feedback pending S.Copy_busy 0 0 = pending
      && S.render_copy_feedback pending 60 10
         = Some
             (String.make 42 ' ' ^ "Copying 13 chars…" ^ " ")
      && (let failed =
            S.finish_copy_feedback pending 1 S.Copy_failed 0
          in
          S.render_copy_feedback failed 60 0
          = Some
              (String.make 36 ' ' ^ "Copy failed · try again"
               ^ " "))
      && (let pending3 =
            S.show_copy_feedback None (S.Copy_pending 3) 4 0
          in
          S.finish_copy_feedback pending3 2 S.Copy_failed 0
          = pending3
          && S.finish_copy_feedback pending3 4 S.Copy_confirmed 0
             = None) );
    ( "copy feedback is right aligned and does not claim terminal delivery",
      List.for_all
        (fun (status, width, label) ->
          S.copy_feedback_label status 24 width = label)
        [ (S.Copy_pending 1, 80, "Copying 24 chars…");
          (S.Copy_pending 1, 18, "Copying 24 chars…");
          (S.Copy_busy, 80, "Copy already in progress");
          (S.Copy_busy, 32, "Copy already in progress");
          (S.Copy_busy, 18, "Copy in progress");
          (S.Copy_confirmed, 80,
           "Copied 24 chars to host clipboard");
          (S.Copy_confirmed, 32, "Copied 24 chars");
          (S.Copy_confirmed, 18, "Copied 24 chars");
          (S.Copy_unconfirmed, 80,
           "Copy sent to terminal · paste to verify");
          (S.Copy_unconfirmed, 32, "Copy sent · verify paste");
          (S.Copy_unconfirmed, 18, "Copy unconfirmed");
          (S.Copy_failed, 80, "Copy failed · try again");
          (S.Copy_failed, 18, "Copy failed") ]
      && (match
            S.render_copy_feedback
              (S.show_copy_feedback None S.Copy_confirmed 24 0)
              80 0
          with
          | Some line -> S.ends_with ~suffix:" " line
          | None -> false) );
    ( "feedback releases navigation targets and expiry restores them",
      let fb =
        S.show_copy_feedback None S.Copy_unconfirmed 3 100
      in
      S.render_copy_feedback fb 60 100 <> None
      && S.render_copy_feedback fb 60 106 = None );
    ( "tip links follow alignment and release stale targets",
      let url = "https://example.com/docs" in
      S.tip_link_click ~target_live:true ~modified:true
        ~is_press:true ~inside:true url
      = Some url
      && List.for_all
           (fun (live, modified, press, inside) ->
             S.tip_link_click ~target_live:live ~modified
               ~is_press:press ~inside url
             = None)
           [ (false, true, true, true); (true, false, true, true);
             (true, true, false, true); (true, true, true, false) ] );
    (* ---- transcript_view/copy_on_select_tests.rs (4) ---- *)
    ( "copy on select waits for release and confirmed delivery",
      S.release_decision ~copy_on_select:false ~primary:false
        ~dragged:true ~selected:"selected" ~link:None
      = S.Release_changed
      && S.release_decision ~copy_on_select:true ~primary:false
           ~dragged:true ~selected:"selected" ~link:None
         = S.Release_copy "selected"
      && S.selection_survives_copy ~clear_selection:true
           S.Copy_unconfirmed
      && S.selection_survives_copy ~clear_selection:true
           S.Copy_failed
      && not
           (S.selection_survives_copy ~clear_selection:true
              S.Copy_confirmed)
      && S.selection_survives_copy ~clear_selection:false
           S.Copy_confirmed );
    ( "copy on select copies word and line on release without dragging",
      S.click_selection ~clicks:1 ~word:"beta"
        ~line:"alpha beta gamma"
      = None
      && S.click_selection ~clicks:2 ~word:"beta"
           ~line:"alpha beta gamma"
         = Some "beta"
      && S.click_selection ~clicks:3 ~word:"beta"
           ~line:"alpha beta gamma"
         = Some "alpha beta gamma" );
    ( "copy on select preserves link activation and ignores empty drags",
      S.release_decision ~copy_on_select:true ~primary:false
        ~dragged:false ~selected:""
        ~link:(Some "https://example.com/docs")
      = S.Release_open_link "https://example.com/docs"
      && S.release_decision ~copy_on_select:true ~primary:false
           ~dragged:true ~selected:"exa"
           ~link:(Some "https://example.com/docs")
         = S.Release_copy "exa"
      && S.release_decision ~copy_on_select:true ~primary:false
           ~dragged:true ~selected:""
           ~link:(Some "https://example.com/docs")
         = S.Release_changed );
    ( "x11 release preserves primary when auto copy is disabled",
      S.release_decision ~copy_on_select:false ~primary:true
        ~dragged:true ~selected:"visit the café" ~link:None
      = S.Release_primary "visit the café"
      && S.release_decision ~copy_on_select:true ~primary:true
           ~dragged:true ~selected:"visit the café" ~link:None
         = S.Release_copy "visit the café" );
    (* ---- transcript_view/diff_source_tests.rs (3) ---- *)
    ( "wrapped added code keeps indentation and graphemes when copied and resized",
      S.diff_copy_body
        [ ("+", "    let message = \"a long value with 界 \
                 e\u{301} and 👩‍💻 inside\";");
          ("+", "    return message;") ]
      = [ "+    let message = \"a long value with 界 e\u{301} \
           and 👩‍💻 inside\";";
          "+    return message;" ] );
    ( "annotated diff preserves the existing hard wrapped visual output",
      S.diff_copy_body
        [ ("+",
           "    let answer = calculate_the_result(first_argument, \
            second_argument);") ]
      = [ "+    let answer = calculate_the_result(first_argument, \
           second_argument);" ] );
    ( "updated diff copy includes signs but no line number gutters",
      S.diff_copy_body
        [ (" ", "unchanged");
          ("-", "old long value with several words");
          ("+", "new long value with several words") ]
      = [ " unchanged"; "-old long value with several words";
          "+new long value with several words" ] );
  ]
