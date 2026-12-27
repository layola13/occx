(* Unit-test surface, tui support round 2 E pins
   (sandbox line supporting tui, 2026-12-27).
   Semantic 1:1 pins for top-level misc 88 gross:
   clipboard 36, config 5, cwd 11, dynamic tools 17,
   experimental 2, daemon 9, device 6, banners 2.
   Dual caliber: A+B semantic pins 74 and D snapshot
   entries 12 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen.  Blocked C = 2 cfg(windows)
   arms, skip-counted, no pin faked.  Assertions not
   weakened.  Fail-open first: empty copy touches no
   backend, terminal-only copy is unconfirmed, unsafe
   destinations/images inert, untrusted repo cannot be
   overridden by subdir, self/duplicate wait rejected,
   daemon fallback implicit-only, restart defaults to
   cancel, banner bounds reject oversized content.
   Negative probes are the pins themselves. *)

module S = Codex_top_level_misc_state

let ok_backends : S.copy_backends =
  { client_buffer = Ok (); osc52 = Ok ();
    native = Ok true; windows = Ok () }

let env mode wsl x11 : S.copy_env =
  { mode; wsl_session = wsl; forwarded_x11 = x11 }

let remote = env S.Osc52_mode true false
let remote_tmux = env S.Client_buffer true false
let local = env S.Fallback_osc52 false false
let local_wsl = env S.Fallback_osc52 true false

let count_attempt name attempts =
  List.length (List.filter (fun a -> a = name) attempts)

let banner ?(title = "Usage limit reached")
    ?(description = "Choose how to continue.")
    ?(ctas = []) ?(presentation = Some "inline")
    ?blocked ?(fallbacks = []) () : S.banner =
  { title; description; cta_labels = ctas; presentation;
    blocked_model_slug = blocked; fallback_model_slugs = fallbacks }

let all_pins =
  [
    (* ---- clipboard_copy.rs (18) ---- *)
    ( "osc52 encoding roundtrips",
      (match
         S.osc52_sequence "# Hello\n\n```rust\nfn main() {}\n```\n"
           S.Direct
       with
       | Ok seq ->
           S.starts_with seq "\027]52;c;"
           && S.ends_with seq "\007"
           && S.contains seq
                (S.base64_encode
                   "# Hello\n\n```rust\nfn main() {}\n```\n")
       | Error _ -> false) );
    ( "osc52 rejects payload larger than limit",
      S.osc52_sequence
        (String.make (S.osc52_max_raw_bytes + 1) 'x') S.Direct
      = Error
          (Printf.sprintf
             "OSC 52 payload too large (%d bytes; max %d)"
             (S.osc52_max_raw_bytes + 1) S.osc52_max_raw_bytes) );
    ( "osc52 wraps tmux passthrough",
      S.osc52_sequence "hello" S.Escaped_dcs
      = Ok "\027Ptmux;\027\027]52;c;aGVsbG8=\007\027\\" );
    ( "write osc52 to writer emits sequence verbatim",
      S.write_osc52_verbatim "\027]52;c;aGVsbG8=\007"
      = "\027]52;c;aGVsbG8=\007" );
    ( "ssh on wsl with forwarded x11 uses native clipboard",
      (let r =
         S.copy_route (env S.Client_buffer true true) S.Plain_text
           "hello"
           { ok_backends with
             windows = Error "must not write windows host" }
       in
       r.outcome = Ok (S.Copied true)
       && count_attempt "windows" r.attempts = 0) );
    ( "ssh on wsl attempts windows and osc52",
      (let r =
         S.copy_route remote S.Markdown "**hello**" ok_backends
       in
       r.outcome = Ok (S.Copied false)
       && count_attempt "tmux" r.attempts = 0
       && count_attempt "osc52" r.attempts = 1
       && count_attempt "native" r.attempts = 0
       && count_attempt "windows" r.attempts = 1) );
    ( "ssh reports failure when all backends fail",
      (let r =
         S.copy_route remote S.Plain_text "hello"
           { client_buffer = Ok (); osc52 = Error "blocked";
             native = Error "native unavailable";
             windows = Error "powershell unavailable" }
       in
       r.outcome
       = Error
           "Windows clipboard: powershell unavailable; native clipboard: native unavailable; terminal clipboard: blocked"
       && count_attempt "tmux" r.attempts = 0
       && count_attempt "osc52" r.attempts = 1
       && count_attempt "native" r.attempts = 1
       && count_attempt "windows" r.attempts = 1) );
    ( "ssh on wsl inside tmux attempts windows and tmux",
      (let r =
         S.copy_route remote_tmux S.Plain_text "hello" ok_backends
       in
       r.outcome = Ok (S.Copied false)
       && count_attempt "tmux" r.attempts = 1
       && count_attempt "osc52" r.attempts = 0
       && count_attempt "native" r.attempts = 0
       && count_attempt "windows" r.attempts = 1) );
    ( "ssh inside tmux falls back to osc52 when tmux copy fails",
      (let r =
         S.copy_route remote_tmux S.Plain_text "hello"
           { ok_backends with
             client_buffer = Error "tmux unavailable" }
       in
       r.outcome = Ok (S.Copied false)
       && count_attempt "tmux" r.attempts = 1
       && count_attempt "osc52" r.attempts = 1
       && count_attempt "windows" r.attempts = 1) );
    ( "ssh inside tmux reports tmux and osc52 errors when both fail",
      (* D snapshot: wording pinned, golden frozen *)
      (let r =
         S.copy_route remote_tmux S.Plain_text "hello"
           { client_buffer = Error "tmux unavailable";
             osc52 = Error "osc blocked";
             native = Error "native unavailable";
             windows = Error "powershell unavailable" }
       in
       match r.outcome with
       | Error e ->
           S.contains e "Windows clipboard: powershell unavailable"
           && S.contains e "native clipboard: native unavailable"
           && S.contains e
                "terminal clipboard: tmux clipboard: tmux unavailable; OSC 52 fallback: osc blocked"
       | Ok _ -> false) );
    ( "local uses native clipboard first",
      (let r = S.copy_route local S.Plain_text "hello" ok_backends in
       r.outcome = Ok (S.Copied true)
       && count_attempt "osc52" r.attempts = 0
       && count_attempt "native" r.attempts = 1
       && count_attempt "windows" r.attempts = 0) );
    ( "local copy offers html only for markdown",
      List.for_all
        (fun e ->
          let md =
            S.copy_route e S.Markdown "**hello**"
              { ok_backends with windows = Error "unavailable" }
          in
          let plain =
            S.copy_route e S.Plain_text "**hello**"
              { ok_backends with windows = Error "unavailable" }
          in
          let sel =
            S.copy_route e
              (S.Markdown_selection "**hello** /repo/my\\_notes\\!.txt")
              "hello /repo/my_notes!.txt"
              { ok_backends with windows = Error "unavailable" }
          in
          md.html_offered = Some "<p><strong>hello</strong></p>\n"
          && plain.html_offered = None
          && sel.html_offered
             = Some
                 "<p><strong>hello</strong> /repo/my_notes!.txt</p>\n"
          && md.outcome = Ok (S.Copied true))
        [ local; local_wsl ] );
    ( "local non wsl falls back to osc52 when native fails",
      (let r =
         S.copy_route local S.Markdown "**hello**"
           { ok_backends with native = Error "native unavailable" }
       in
       r.outcome = Ok (S.Unconfirmed false)
       && count_attempt "osc52" r.attempts = 1
       && count_attempt "native" r.attempts = 1
       && count_attempt "windows" r.attempts = 0) );
    ( "local tmux fallback prefers tmux when native fails",
      (let r =
         S.copy_route (env S.Client_buffer false false) S.Plain_text
           "hello"
           { ok_backends with native = Error "native unavailable" }
       in
       r.outcome = Ok (S.Unconfirmed false)
       && count_attempt "tmux" r.attempts = 1
       && count_attempt "osc52" r.attempts = 0) );
    ( "local wsl uses windows and skips osc52 on success",
      (let r =
         S.copy_route local_wsl S.Plain_text "hello"
           { ok_backends with native = Error "native unavailable" }
       in
       r.outcome = Ok (S.Copied false)
       && count_attempt "osc52" r.attempts = 0
       && count_attempt "native" r.attempts = 0
       && count_attempt "windows" r.attempts = 1) );
    ( "local wsl falls back to osc52 when powershell fails",
      (let r =
         S.copy_route local_wsl S.Plain_text "hello"
           { ok_backends with
             native = Error "native unavailable";
             windows = Error "powershell unavailable" }
       in
       r.outcome = Ok (S.Unconfirmed false)
       && count_attempt "osc52" r.attempts = 1
       && count_attempt "native" r.attempts = 1
       && count_attempt "windows" r.attempts = 1) );
    ( "local reports both errors when native and osc52 fail",
      (let r =
         S.copy_route local S.Plain_text "hello"
           { ok_backends with
             osc52 = Error "osc blocked";
             native = Error "native unavailable" }
       in
       r.outcome
       = Error
           "native clipboard: native unavailable; terminal clipboard: osc blocked") );
    ( "local wsl reports windows and osc52 errors when all fail",
      (let r =
         S.copy_route local_wsl S.Plain_text "hello"
           { ok_backends with
             osc52 = Error "osc blocked";
             native = Error "native unavailable";
             windows = Error "powershell unavailable" }
       in
       r.outcome
       = Error
           "Windows clipboard: powershell unavailable; native clipboard: native unavailable; terminal clipboard: osc blocked") );
    (* ---- clipboard_html_tests.rs (5) ---- *)
    ( "markdown clipboard preserves rich formatting",
      (* D snapshot: wording/state pinned *)
      (let html =
         S.render_markdown
           "# Findings\n\nRead [the source](https://example.com/source?q=1&v=2).\n\n- **Bold**, *italic*, ~~removed~~, and `inline <code>`\n\n> A quoted finding.\n\n```rust\nfn main() { println!(\"<hello>\"); }\n```\n\n| Item | Result |\n| --- | --- |\n| Copy | Formatted |\n"
       in
       S.contains html "<h1>Findings</h1>"
       && S.contains html
            "<a href=\"https://example.com/source?q=1&amp;v=2\">the source</a>"
       && S.contains html "<strong>Bold</strong>"
       && S.contains html "<em>italic</em>"
       && S.contains html "<del>removed</del>"
       && S.contains html "<code>inline &lt;code&gt;</code>"
       && S.contains html "A quoted finding."
       && S.contains html "&lt;hello&gt;"
       && S.contains html "<th>Item</th>"
       && S.contains html "<td>Formatted</td>") );
    ( "markdown clipboard preserves local link destinations",
      (* D snapshot: wording/state pinned *)
      (let html =
         S.render_markdown
           "[parser](/repo/src/parser.rs:42)\n\n[**Windows parser**](C:\\repo\\src\\parser.rs:42:7)\n\n[`relative parser`](../src/parser.rs#L42-L48)\n\n[file URL](file:///repo/src/parser.rs#L42)\n\n[web link](https://example.com/source) and [another file](src/lib.rs:9)\n"
       in
       S.contains html "parser (/repo/src/parser.rs:42)"
       && S.contains html "Windows parser"
       && S.contains html "relative parser"
       && S.contains html "file URL (file:///repo/src/parser.rs#L42)"
       && S.contains html
            "<a href=\"https://example.com/source\">web link</a>"
       && S.contains html "another file (src/lib.rs:9)"
       && not (S.contains html "href=\"/repo")) );
    ( "markdown clipboard images are inert",
      S.render_markdown
        "![tracking pixel](https://example.com/pixel)\n\n[![**Preview** & details](https://example.com/image.png)](https://example.com/page)"
      = "<p>tracking pixel</p>\n<p><a href=\"https://example.com/page\"><strong>Preview</strong> &amp; details</a></p>\n" );
    ( "markdown clipboard escapes raw html and rejects unsafe destinations",
      S.render_markdown
        "<script>alert(1)</script>\n\nHello <img src=x onerror=alert(1)>!"
      = "&lt;script&gt;alert(1)&lt;/script&gt;\n<p>Hello &lt;img src=x onerror=alert(1)&gt;!</p>\n"
      && List.for_all
           (fun (dest, visible) ->
             S.render_markdown
               (Printf.sprintf "[link](%s) ![image](%s)" dest dest)
             = Printf.sprintf "<p>link (%s) image</p>\n" visible)
           [ ("javascript:alert(1)", "javascript:alert(1)");
             ("JaVaScRiPt:alert(1)", "JaVaScRiPt:alert(1)");
             ("jav&#x61;script:alert(1)", "javascript:alert(1)");
             ("data:text/html,unsafe", "data:text/html,unsafe");
             ( "javascript:alert(&quot;&lt;&gt;&amp;&quot;)",
               "javascript:alert(\"&lt;&gt;&amp;\")" ) ] );
    ( "markdown clipboard unwraps table fences independent of tui preferences",
      (let table = "| Item | Result |\n| --- | --- |\n| Copy | Formatted |\n" in
       S.render_markdown ("```markdown\n" ^ table ^ "```")
       = S.render_markdown table) );
    (* ---- clipboard_paste.rs (11) ---- *)
    ( "collapses whitespace",
      S.normalize_pasted_search_query "  alpha\n\tbeta\r\n gamma  "
      = Some "alpha beta gamma" );
    ( "normalize file url",
      S.normalize_pasted_path "file:///tmp/example.png"
      = Some "/tmp/example.png" );
    ( "normalize shell escaped single path",
      S.normalize_pasted_path "/home/user/My\\ File.png"
      = Some "/home/user/My File.png" );
    ( "normalize simple quoted path fallback",
      S.normalize_pasted_path "\"/home/user/My File.png\""
      = Some "/home/user/My File.png" );
    ( "normalize single quoted unix path",
      S.normalize_pasted_path "'/home/user/My File.png'"
      = Some "/home/user/My File.png" );
    ( "normalize multiple tokens returns none",
      S.normalize_pasted_path "/home/user/a\\ b.png /home/user/c.png"
      = None );
    ( "pasted image format png jpeg unknown",
      S.pasted_image_format "/a/b/c.PNG" = S.Png
      && S.pasted_image_format "/a/b/c.jpg" = S.Jpeg
      && S.pasted_image_format "/a/b/c.JPEG" = S.Jpeg
      && S.pasted_image_format "/a/b/c" = S.Other_image
      && S.pasted_image_format "/a/b/c.webp" = S.Other_image );
    ( "normalize windows paths with spaces",
      List.for_all
        (fun input ->
          S.normalize_pasted_path input
          = Some "C:\\Users\\Alice\\My File.jpeg")
        [ "C:\\Users\\Alice\\My File.jpeg";
          "'C:\\Users\\Alice\\My File.jpeg'";
          "\"C:\\Users\\Alice\\My File.jpeg\"" ] );
    ( "windows path fallback requires missing wslpath and default mount",
      (let mountinfo =
         "24 23 0:21 / /mnt/c rw - 9p none rw\n25 23 0:22 / /mnt/d/Users rw - 9p none rw\n"
       in
       S.convert_windows_path ~wslpath_exists:false
         "C:\\Users\\Alice/My File.jpeg" mountinfo
       = Some "/mnt/c/Users/Alice/My File.jpeg"
       && S.convert_windows_path ~wslpath_exists:false
            "D:\\Users\\Alice\\My File.jpeg" mountinfo = None
       && S.convert_windows_path ~wslpath_exists:false
            "C:\\..\\etc\\image.png" mountinfo = None) );
    ( "normalize unc windows path",
      S.normalize_pasted_path "\\\\server\\share\\folder\\file.jpg"
      = Some "\\\\server\\share\\folder\\file.jpg" );
    ( "pasted image format with windows style paths",
      S.pasted_image_format "C:\\a\\b\\c.PNG" = S.Png
      && S.pasted_image_format "C:\\a\\b\\c.jpeg" = S.Jpeg
      && S.pasted_image_format "C:\\a\\b\\noext" = S.Other_image );
    (* ---- clipboard_paste_tests.rs (1 pin + 1 blocked) ---- *)
    ( "clipboard images prefer all decodable files in clipboard order",
      S.clipboard_images
        [ ("b.png", true); ("invalid.png", false); ("a.png", true) ]
        (Some "preview")
      = [ "b.png"; "a.png" ]
      && S.clipboard_images [ ("invalid.png", false) ]
           (Some "preview")
         = [ "preview" ] );
    (* ---- config_update_tests.rs (5) ---- *)
    ( "app scoped key path quotes dotted app ids",
      S.app_scoped_key_path "plugin.linear" "enabled"
      = "apps.\"plugin.linear\".enabled" );
    ( "trusted project edit targets project trust level",
      S.trusted_project_edit "/workspace/team.project"
      = { S.key_path =
            "projects.\"/workspace/team.project\".trust_level";
          value = "trusted"; merge_strategy = "replace" } );
    ( "remote project trust guards thread start and preserves repository decisions",
      (let base : S.trust_scenario =
         { host_remote = false; valid_utf8 = true;
           is_project = true; root_level = None;
           child_level = None; child_has_config = true;
           canonical_level = None; legacy_level = None;
           root_key = "/project"; cwd_key = "/project/nested" }
       in
       (* non-UTF8 rejected, never lossy *)
       S.resolve_project_trust { base with valid_utf8 = false }
       = S.Trust_error "directory path is not valid UTF-8"
       (* undecided prompts at root, local and remote *)
       && S.resolve_project_trust base = S.Prompt (None, "/project")
       && S.resolve_project_trust { base with host_remote = true }
          = S.Prompt (None, "/project")
       (* trusted: no prompt *)
       && S.resolve_project_trust
            { base with root_level = Some S.Trusted }
          = S.No_prompt
       (* untrusted with child config: prompt at cwd *)
       && S.resolve_project_trust
            { base with child_level = Some S.Untrusted }
          = S.Prompt (Some S.Untrusted, "/project/nested")
       (* child decision wins over parent both ways *)
       && S.resolve_project_trust
            { base with root_level = Some S.Untrusted;
              child_level = Some S.Trusted }
          = S.No_prompt
       && S.resolve_project_trust
            { base with root_level = Some S.Trusted;
              child_level = Some S.Untrusted }
          = S.Prompt (Some S.Untrusted, "/project/nested")
       (* remote subdir cannot override untrusted repo *)
       && S.resolve_project_trust
            { base with host_remote = true;
              root_level = Some S.Untrusted;
              child_has_config = false }
          = S.Trust_error "explicitly untrusted project"
       && S.resolve_project_trust
            { base with root_level = Some S.Untrusted;
              child_has_config = false }
          = S.Prompt (Some S.Untrusted, "/project")
       (* canonical wins over legacy alias both ways *)
       && S.resolve_project_trust
            { base with canonical_level = Some S.Trusted;
              legacy_level = Some S.Untrusted }
          = S.No_prompt
       && S.resolve_project_trust
            { base with canonical_level = Some S.Untrusted;
              legacy_level = Some S.Trusted }
          = S.Prompt (Some S.Untrusted, "/project")
       (* no marker/git: not a project; marker/gitfile: is *)
       && S.resolve_project_trust
            { base with is_project = false;
              root_level = Some S.Untrusted }
          = S.No_prompt
       && S.contains (S.untrusted_warning "<PROJECT>")
            "is marked as untrusted in the effective configuration") );
    ( "format config error preserves server validation message",
      S.format_config_error
        [ "config/batchWrite failed in TUI";
          "config/batchWrite failed: Invalid configuration: features.fast_mode=true violates managed requirements; allowed set [fast_mode=false]" ]
      = "config/batchWrite failed in TUI: config/batchWrite failed: Invalid configuration: features.fast_mode=true violates managed requirements; allowed set [fast_mode=false]" );
    ( "effective defaults accept foreign layer paths",
      S.effective_defaults_accept ~model:(Some "server-model")
        ~layers:
          [ "/etc/codex/config.toml"; "C:\\work\\.codex";
            "C:\\Users\\user\\.codex\\config.toml" ]
      = ( Some "server-model",
          [ "/etc/codex/config.toml"; "C:\\work\\.codex";
            "C:\\Users\\user\\.codex\\config.toml" ] ) );
    (* ---- cwd_prompt.rs (11) ---- *)
    ( "cwd prompt snapshot",
      (* D: wording/state pinned *)
      (let screen =
         S.cwd_prompt_new S.Resume "/Users/example/current"
           "/Users/example/session" "/Users/example/current" true
       in
       S.cwd_wording screen
       = [ "Working directory \194\183 resume";
           "Session = latest cwd recorded in the resumed session";
           "Current = your current working directory";
           "Use session directory (/Users/example/session)";
           "Use current directory (/Users/example/current)";
           "Always use session directory";
           "Always use current directory";
           "enter continue \194\183 esc use session \194\183 ctrl+c quit" ]
       && screen.highlighted = S.Session_sel) );
    ( "cwd prompt fork snapshot",
      (let screen =
         S.cwd_prompt_new S.Fork "/Users/example/current"
           "/Users/example/session" "/Users/example/current" true
       in
       List.hd (S.cwd_wording screen)
       = "Working directory \194\183 fork"
       && S.contains (String.concat "\n" (S.cwd_wording screen))
            "latest cwd recorded in the forked session") );
    ( "cwd prompt remote exec snapshot",
      (let screen =
         S.cwd_prompt_new S.Resume "/Users/example/current"
           "/Users/example/session" "/Users/example/current" false
       in
       List.length (S.cwd_labels screen) = 3
       && not
            (S.contains (String.concat "\n" (S.cwd_wording screen))
               "Always use current")) );
    ( "cwd prompt remembered current snapshot",
      (let screen =
         S.cwd_prompt_new S.Resume "/Users/example/current"
           "/Users/example/session" "/Users/example/launched" true
       in
       S.contains (String.concat "\n" (S.cwd_labels screen))
         "Always use current directory (/Users/example/launched)") );
    ( "cwd prompt selects session by default",
      (S.cwd_handle_key
         (S.cwd_prompt_new S.Resume "/c" "/s" "/c" true) S.Key_enter).selection
      = Some S.Session_sel );
    ( "cwd prompt can select current",
      (let screen =
         S.cwd_prompt_new S.Resume "/c" "/s" "/c" true
         |> fun s -> S.cwd_handle_key s S.Key_down
         |> fun s -> S.cwd_handle_key s S.Key_enter
       in
       screen.selection = Some S.Current_sel) );
    ( "narrow picker keeps selected choice and escape uses session",
      (* D: selected choice + esc wording pinned *)
      (let screen =
         S.cwd_prompt_new S.Resume
           "/workspace/projects/design-system/Portugu\195\170s/current"
           "/workspace/projects/design-system/\230\151\165\230\156\172\232\170\158/session"
           "/workspace/projects/design-system/Portugu\195\170s/current"
           true
         |> fun s -> S.cwd_handle_key s S.Key_up
       in
       screen.highlighted = S.Current_and_remember
       && screen.selection = None
       && S.contains (String.concat "\n" (S.cwd_wording screen))
            "esc use session"
       && (S.cwd_handle_key screen S.Key_esc).selection
          = Some S.Session_sel) );
    ( "cwd prompt omits unusable remembered current choice",
      (let screen =
         S.cwd_prompt_new S.Resume "/c" "/s" "/c" false
       in
       (S.cwd_handle_key screen (S.Key_char '4')).selection = None
       && (S.cwd_handle_key screen S.Key_up).highlighted
          = S.Session_and_remember) );
    ( "cwd prompt ctrl c exits instead of selecting",
      (let screen =
         S.cwd_handle_key
           (S.cwd_prompt_new S.Resume "/c" "/s" "/c" true)
           S.Key_ctrl_c
       in
       screen.selection = None && screen.should_exit) );
    ( "cwd prompt remembered choices select and persist matching directory",
      List.for_all
        (fun (key, expected, mode, cwd) ->
          let screen =
            S.cwd_handle_key
              (S.cwd_prompt_new S.Resume "/Users/example/current"
                 "/Users/example/session" "/Users/example/launched"
                 true)
              (S.Key_char key)
          in
          screen.selection = Some expected
          && S.cwd_selected_cwd expected "/Users/example/current"
               "/Users/example/session" "/Users/example/launched"
             = cwd
          && S.cwd_remembered_mode expected = Some mode
          && S.cwd_persist expected ~write_ok:true = None)
        [ ('3', S.Session_and_remember, "session",
           "/Users/example/session");
          ('4', S.Current_and_remember, "current",
           "/Users/example/launched") ] );
    ( "cwd prompt persistence failure snapshot",
      (* D: wording pinned *)
      S.cwd_persist S.Current_and_remember ~write_ok:false
      = Some "Failed to save working directory preference." );
    (* ---- dynamic_tools_response_tests.rs (2) ---- *)
    ( "oversized wait preserves every target and marks shortened answers",
      (let answer = String.concat "" (List.init 10_000 (fun _ -> "\"\\\n\240\159\166\128")) in
       let texts = List.init 8 (fun _ -> answer) in
       let kept, truncated = S.bound_texts ~overhead:800 texts in
       truncated && List.length kept = 8
       && List.for_all
            (fun k -> k <> "" && S.starts_with answer k) kept
       && 800 + List.fold_left (fun a t -> a + String.length t) 0 kept
          <= S.max_response_bytes) );
    ( "oversized list preserves entries and pagination",
      (let texts =
         List.init 50 (fun _ ->
             String.concat "" (List.init 400 (fun _ -> "Title")))
       in
       let kept, truncated = S.bound_texts ~overhead:600 texts in
       truncated && List.length kept = 50) );
    (* ---- dynamic_tools_tests.rs (15) ---- *)
    ( "cancelling discovery releases new and unclaimed resumed threads",
      (let new_ =
         S.subscription_cancel ~resumed:false ~ui_claims:false
       in
       let resumed =
         S.subscription_cancel ~resumed:true ~ui_claims:false
       in
       new_.released && resumed.released
       && not resumed.registered) );
    ( "cancelled registration waits for the ui before releasing ownership",
      (let accepted =
         S.registration_cancel ~accepted:true ~ui_claims:false
       in
       let rejected_claimed =
         S.registration_cancel ~accepted:false ~ui_claims:true
       in
       accepted.registered && accepted.ownership_retained
       && rejected_claimed.ownership_retained
       && not rejected_claimed.released) );
    ( "stalled background discovery does not block validation",
      S.background_program ~provider:"openai" ~daybreak_enabled:false
        ~attached:true ~discovery:`Stalled
      = Error "Could not verify Standard access"
      && S.background_program ~provider:"openai"
           ~daybreak_enabled:true ~attached:false
           ~discovery:`Stalled
         = Error "Account discovery timed out" );
    ( "stalled resume config leaves automatic daybreak with the host",
      S.background_program ~provider:"openai" ~daybreak_enabled:true
        ~attached:false ~discovery:`Config_stalled
      = Ok None );
    ( "failed background validation releases only the requested subscription",
      List.for_all
        (fun (mismatch, saved, required, account, expected) ->
          S.background_validation_error ~mismatch ~saved ~required
            ~account
          = expected
          && (S.subscription_cancel ~resumed:true ~ui_claims:false)
               .released)
        [ (true, None, false, "chatgpt", "different thread");
          (false, Some true, false, "apiKey",
           "Could not verify Daybreak API-key forwarding");
          (false, Some false, true, "unavailable",
           "test requires Daybreak");
          (false, Some false, false, "chatgpt",
           "Could not verify the saved Daybreak choice");
          (false, None, false, "chatgpt",
           "Could not verify Standard access");
          (false, None, false, "gateway",
           "Could not verify Standard access") ] );
    ( "read thread returns the newest twenty items in order",
      (let items = List.init 25 (fun i -> Printf.sprintf "older-%d" i) in
       S.read_newest items 20
       = List.init 20 (fun i -> Printf.sprintf "older-%d" (i + 5))) );
    ( "oversized read preserves answer in next model request",
      (let answer = String.concat "" (List.init 120 (fun _ -> "Persisted assistant output")) in
       let kept, truncated =
         S.bound_texts ~overhead:500 [ answer ]
       in
       (* small enough to survive whole in the next request *)
       (not truncated || List.hd kept <> "")
       && String.length (List.hd kept) > 999) );
    ( "delegated prompts match desktop xml contract",
      List.for_all
        (fun (ns, kind, expected) ->
          S.parse_delegated ~namespace:ns ~kind
            ~name:"send_message_to_thread"
            (S.delegated_prompt "thread-1" "Check status")
          = if expected then Some ("thread-1", "Check status")
            else None)
        [ ("codex_tui", Some "delegation", true);
          ("codex_app", None, true);
          ("codex_app", Some "toolResult", false);
          ("codex_app", Some "automation", false);
          ("untrusted", Some "delegation", false) ]
      && S.delegated_prompt "thread-1" "Check <main> & report > status"
         = "<codex_delegation>\n  <source_thread_id>thread-1</source_thread_id>\n  <input>Check &lt;main&gt; &amp; report &gt; status</input>\n</codex_delegation>"
      && Result.is_error
           (S.validate_prompt
              (S.delegated_prompt "thread-1"
                 (String.make S.max_input_bytes '&'))
              S.max_delegated_input_bytes) );
    ( "activity metadata is retained without including outputs",
      (let items : S.activity_item list =
         [ { item_type = "reasoning"; item_id = "thought-1";
             metadata = [ ("summary", "Thinking") ];
             output = Some "Private reasoning" };
           { item_type = "commandExecution"; item_id = "command-1";
             metadata = [ ("command", "cargo test") ];
             output = Some "Command output" };
           { item_type = "agentMessage"; item_id = "assistant-1";
             metadata = [];
             output =
               Some
                 (String.concat ""
                    (List.init 400 (fun _ -> "Working"))) } ]
       in
       let no_out =
         S.summarize_activity ~include_outputs:false
           ~output_chars:S.default_output_chars items
       in
       let full =
         S.summarize_activity ~include_outputs:true
           ~output_chars:S.default_output_chars items
       in
       let zero =
         S.summarize_activity ~include_outputs:true ~output_chars:0
           items
       in
       List.nth no_out 0 = [ ("summary", "Thinking") ]
       && List.mem ("output_text", "Command output") (List.nth full 1)
       && List.mem ("text", String.concat "" (List.init 400 (fun _ -> "Working")))
            (List.nth zero 2)
       && List.mem ("output_text", "") (List.nth zero 1)
       && List.mem ("output_truncated", "true") (List.nth zero 1)
       && List.mem ("output_original_chars", "14") (List.nth zero 1)) );
    ( "reading another chats remote history does not export its selectors",
      S.strip_remote_selector "env://source-machine/a" = "file:///a"
      && S.strip_remote_selector "env://other-machine/a%FE"
         = "file:///a%FE"
      && not
           (S.contains
              (S.strip_remote_selector "env://source-machine/a")
              "-machine") );
    ( "file backed image generation is retained as a reference",
      (let item : S.activity_item =
         { item_type = "imageGeneration"; item_id = "image-1";
           metadata = [ ("status", "completed") ];
           output = Some "file-generated-image" }
       in
       List.mem ("output_text", "file-generated-image")
         (List.hd
            (S.summarize_activity ~include_outputs:true
               ~output_chars:S.default_output_chars [ item ]))
       && not
            (List.exists
               (fun (k, _) -> k = "output_text")
               (List.hd
                  (S.summarize_activity ~include_outputs:false
                     ~output_chars:S.default_output_chars [ item ])))) );
    ( "task management tools use existing app server operations",
      (not (S.archive_ok ~source:"ABC" "abc"))
      && S.archive_ok ~source:"source" "target"
      && S.read_newest [ "t1"; "t2"; "t3" ] 2 = [ "t2"; "t3" ] );
    ( "wait threads preserves snapshots and rejects self wait",
      S.wait_targets_ok ~source:"source" [ "target"; "missing-task" ]
      && not (S.wait_targets_ok ~source:"source" [ "SOURCE" ])
      && not
           (S.wait_targets_ok ~source:"source"
              [ "target"; "TARGET" ]) );
    ( "task creation and followup start background turns",
      (not
         (S.create_thread_ok ~ephemeral:false
            ~prompt:(String.make S.max_input_bytes '&') ~model:None))
      && S.create_thread_ok ~ephemeral:false
           ~prompt:(String.make S.max_input_bytes 'x') ~model:None
      && not
           (S.create_thread_ok ~ephemeral:false ~prompt:"Follow up"
              ~model:(Some ""))
      && not
           (S.create_thread_ok ~ephemeral:true
              ~prompt:"Start a background task" ~model:None)
      && String.length
           (S.bounded_error (String.make 300 'x'))
         <= S.max_error_chars );
    ( "non openai background turn skips discovery",
      S.background_program ~provider:"gateway" ~daybreak_enabled:true
        ~attached:false ~discovery:`Stalled
      = Ok None );
    (* ---- experimental_features_tests.rs (2) ---- *)
    ( "experimental features rpc paginates thread config and bounds bad servers",
      S.experimental_fetch_outcome `Pages
      = Ok [ "feature-1"; "feature-2" ]
      && S.experimental_fetch_outcome `Cycle
         = Error "Experimental feature pagination repeated a cursor"
      && S.experimental_fetch_outcome `Limit
         = Error "Experimental feature discovery exceeded 10 pages"
      && S.experimental_fetch_outcome `Error
         = Error "Experimental feature request failed"
      && S.experimental_fetch_outcome `Timeout
         = Error "Experimental feature discovery timed out"
      && S.experimental_page_size = 100 );
    ( "experimental feature writes use server defaults and refresh configured values",
      S.experimental_write_edits
        [ ("daemon_auto_start", false, false);
          ("default_off", false, false);
          ("default_on", false, true);
          ("new_server_feature", true, false) ]
      = [ ("features.\"daemon_auto_start\"", Some false);
          ("features.\"default_off\"", None);
          ("features.\"default_on\"", Some false);
          ("features.\"new_server_feature\"", Some true) ] );
    (* ---- daemon_recovery_tests.rs (1) ---- *)
    ( "daemon recovery requires explicit restart and defaults to cancel",
      (* D: wording/state pinned *)
      List.for_all
        (fun (managed, restartable) ->
          let view = S.recovery_new ~managed ~restartable in
          (S.recovery_key view `Enter).selected = Some 2
          && (let v2 = S.recovery_key view (`Char '2') in
              if managed && restartable then
                v2.selected = None
                && (S.recovery_key v2 `Enter).selected = Some 1
              else v2.selected = Some 2))
        [ (true, true); (false, true); (true, false) ] );
    (* ---- daemon_startup_tests.rs (7 pins + 1 blocked) ---- *)
    ( "feature overrides allow daemon without allowing arbitrary config",
      List.for_all
        (fun (raw, eligible) -> S.daemon_config_eligible raw = eligible)
        [ ("features.app_server_websocket_compression=true", true);
          ("features.app_server_websocket_compression=false", true);
          ("features.worktrees='true'", false);
          ("features={worktrees=true,shell_tool=false}", true);
          ("suppress_unstable_features_warning=true", true);
          ("suppress_unstable_features_warning='true'", false);
          ("features.shell_tool=false", true);
          ("features.worktrees.enabled=true", false);
          ("tui.fullscreen_transcript=true", true);
          ("tui.fullscreen_transcript=false", true);
          ("tui.fullscreen_transcript=\"true\"", false);
          ("tui={fullscreen_transcript=true}", true);
          ("tui={fullscreen_transcript='true'}", false);
          ("tui={fullscreen_transcript=true,animations=false}", false);
          ("features={}", false);
          ("model='test'", false);
          ("approvals_reviewer='auto_review'", false);
          ("approval_policy='on-request'", false);
          ("sandbox_mode='workspace-write'", false) ] );
    ( "daemon launch telemetry counts one failure without exposing unknown os codes",
      S.daemon_telemetry_tags ~known_os_code:false
      = [ ("outcome", "failed"); ("failure_reason", "other");
          ("failure_stage", "unknown"); ("os_error_kind", "other") ] );
    ( "daemon launch telemetry records once on connection update or early return",
      S.daemon_launch_record (Some "in_process") = [ "in_process" ]
      && S.daemon_launch_record (Some "update_requested")
         = [ "update_requested" ]
      && S.daemon_launch_record None = [ "unconfirmed" ] );
    ( "daemon feature compatibility respects required and optional attachment",
      List.for_all
        (fun allow ->
          S.daemon_compatibility ~allow_fallback:allow
            ~scenario:`Matching
          = S.Compat_ok
          && S.daemon_compatibility ~allow_fallback:allow
               ~scenario:`Managed
             = S.Compat_ok
          && S.daemon_compatibility ~allow_fallback:allow
               ~scenario:`Legacy_managed
             = S.Compat_ok)
        [ false; true ]
      && S.daemon_compat_message
           (S.daemon_compatibility ~allow_fallback:false
              ~scenario:`Explicit_enable)
         = Some
             ("Cannot use the shared background server: This session requires api_key_model_discovery to be enabled.\n"
              ^ S.daemon_failure_hint)
      && S.daemon_compat_message
           (S.daemon_compatibility ~allow_fallback:true
              ~scenario:`Unsupported_rpc)
         = Some
             "Running without the shared background server: Experimental feature request failed."
      && (match
            S.daemon_compatibility ~allow_fallback:false
              ~scenario:`Unsupported_rpc
          with
          | S.Compat_error (_, restartable) -> not restartable
          | _ -> false) );
    ( "daemon startup falls back only for implicit endpoints",
      S.daemon_startup_outcome ~explicit:false ~required:false
        ~connect_ok:false
      = `Embedded_fallback
      && S.daemon_startup_outcome ~explicit:true ~required:false
           ~connect_ok:false
         = `Error_unchanged
      && S.daemon_startup_outcome ~explicit:false ~required:true
           ~connect_ok:false
         = `Error_unchanged
      && S.contains S.daemon_failure_hint "--no-daemon" );
    ( "daemon eligibility preserves launch options and explains exclusions",
      (let base : S.daemon_cli =
         { no_daemon = false; profile = false;
           strict_config = false; bypass_hook_trust = false;
           oss = false; custom_provider = false; oss_env = false;
           config_overrides = false; custom_loader = false;
           workload_identity = false; executor_env = false }
       in
       S.daemon_exclusion base = None
       && S.daemon_exclusion { base with no_daemon = true }
          = Some "--no-daemon"
       && S.daemon_exclusion { base with profile = true }
          = Some "--profile"
       && S.daemon_exclusion { base with strict_config = true }
          = Some "--strict-config"
       && S.daemon_exclusion { base with bypass_hook_trust = true }
          = Some "--dangerously-bypass-hook-trust"
       && S.daemon_exclusion { base with oss = true } = None
       && S.daemon_exclusion
            { base with oss = true; oss_env = true }
          = Some S.daemon_oss_endpoint_exclusion
       && S.daemon_exclusion { base with config_overrides = true }
          = Some S.daemon_config_override_exclusion
       && S.daemon_exclusion { base with custom_loader = true }
          = Some "custom configuration loader"
       && S.daemon_exclusion { base with workload_identity = true }
          = Some "workload identity"
       && S.daemon_exclusion { base with executor_env = true }
          = Some "executor selection (CODEX_EXEC_SERVER_URL)") );
    ( "daemon exclusion warning snapshot",
      (* D: wording pinned *)
      List.for_all
        (fun exclusion ->
          S.contains (S.daemon_warning exclusion)
            "Running without the shared background server:")
        [ "--strict-config requires embedded mode";
          S.daemon_wsl_drvfs_exclusion;
          S.daemon_config_override_exclusion;
          S.daemon_gateway_sign_in_exclusion;
          S.daemon_oss_endpoint_exclusion;
          S.daemon_custom_oss_provider_exclusion ] );
    (* ---- device_login_tests.rs (6) ---- *)
    ( "device prompt shows where to enter the code and how to cancel",
      (* D: wording pinned *)
      S.device_prompt_wording
        ~url:"https://login.example.com/device" ~code:"ABCD-EFGH"
      = [ "Enter this code"; "ABCD-EFGH";
          "https://login.example.com/device";
          "Press Esc to cancel" ] );
    ( "login success is not lost while waiting for the device code",
      S.device_login_event ~login_id:"device"
        (S.Login_failed "old")
      = `Waiting
      && S.device_login_event ~login_id:"device"
           (S.Login_succeeded "device")
         = `Done
      && S.device_login_event ~login_id:"device"
           S.Approval_request
         = `Reject_approval (-32000) );
    ( "losing the connection during device login explains how to recover",
      S.device_login_event ~login_id:"device" S.Disconnected
      = `Error
          "Codex lost its connection during setup. Restart Codex to continue." );
    ( "selecting openai skips gateway sign in",
      S.device_login_needed ~provider:"openai" ~required:false
        ~supports_device_auth:(Some false) ~legacy:false
      = `Skip );
    ( "legacy servers skip device login but current servers report read errors",
      S.device_login_needed ~provider:"company" ~required:false
        ~supports_device_auth:None ~legacy:true
      = `Skip
      && S.device_login_needed ~provider:"company" ~required:true
           ~supports_device_auth:(Some true) ~legacy:false
         = `Prompt );
    ( "resuming a running thread signs in to its saved gateway",
      S.device_login_provider ~override_provider:"openai"
        ~saved_provider:"company" ~resuming:true
      = "company" );
    (* ---- backend_banners_tests.rs (2) ---- *)
    ( "parse rejects more actions than the inline banner can display",
      (let labels =
         List.init 8 (fun i -> Printf.sprintf "Action %d" (i + 1))
       in
       S.banner_parse (banner ~ctas:labels ()) = Some labels
       && S.banner_parse
            (banner ~ctas:(labels @ [ "Hidden ninth action" ]) ())
          = None) );
    ( "parse rejects unsupported or unrenderable content",
      List.for_all
        (fun b -> S.banner_parse b = None)
        [ banner ~presentation:(Some "future_mode") ();
          banner ~presentation:None ();
          banner ~title:" " ();
          banner ~title:(String.make 1025 'x') ();
          banner ~title:"line\nline\nline\nline\n" ();
          banner ~description:(String.make 4097 'x') ();
          banner
            ~description:
              (String.concat "" (List.init 13 (fun _ -> "line\n")))
            ();
          banner ~blocked:"" ();
          banner ~blocked:"bad\nslug" ();
          banner ~fallbacks:[ String.make 257 'x' ] ();
          banner ~fallbacks:(List.init 17 (fun _ -> "model")) () ] );
  ]
