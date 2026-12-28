(* Unit-test surface, tui support round 7 line F pins
   (2026-12-27).  Semantic 1:1 pins for the top-level
   misc / terminal hyperlink / tooltip cluster;
   assertions not weakened.  Dual caliber: A+B semantic
   pins 75 and D snapshot entries 9 reported separately,
   never mixed; snapshot entries pinned on state/wording
   only, golden format frozen, never auto-accepted.
   The cfg(windows) device/pipe arm is C platform
   blocked, skip-counted, no pin.  Fail-open first:
   only web destinations receive OSC 8, plain file links
   never promote, trusted files stay confined, malformed
   directives never materialize, unknown versions never
   notify, stale npm tags never read as ready. *)

module S = Codex_top_misc_terminal_theme_state

let all = List.for_all (fun x -> x)
let contains = S.contains

let entry_ok =
  { S.exists = true; is_file = true;
    resolved_extension = Some "rs"; escapes_workspace = false;
    resolved_hidden = false }

let all_pins =
  [ (* ---- terminal_hyperlinks.rs (windows arm blocked) ---- *)
    ( "local file links keep drive-like posix directories distinct",
      all
        (List.map
           (fun name ->
             let path = "/" ^ name ^ "/work/chart.png" in
             match S.posix_file_url path with
             | Some url -> S.posix_file_url_reopen url = Some path
             | None -> false)
           [ "C|"; "C:"; "c:" ]) );
    ( "only web destinations receive osc8",
      contains (S.osc8_hyperlink "https://example.com/a" "a") "\x1b]8;;"
      && S.osc8_hyperlink "mailto:a@example.com" "a" = "a"
      && S.osc8_hyperlink "https://example.com/\x07safe" "a"
         = "\x1b]8;;https://example.com/safe\x07a\x1b]8;;\x07"
      && S.strip_osc8 (S.osc8_hyperlink "https://example.com/a" "visible")
         = "visible" );
    ( "discovers punctuated web url columns",
      all
        (List.map
           (fun text ->
             S.web_links_in_text text
             = [ { S.columns = (5, 26);
                   destination = "https://example.com/a" } ])
           [ "See (https://example.com/a).";
             "See (https://example.com/a)?" ]) );
    ( "hyperlink columns follow a long prefix without wrapping",
      let prefix = String.make 65_536 'a' in
      let destination = "https://example.com/long-prefix" in
      let text = prefix ^ " " ^ destination in
      S.cell_width text = String.length text
      && S.web_links_in_text text
         = [ { S.columns =
                 (65_537, 65_537 + String.length destination);
               destination } ] );
    ( "preserves balanced parentheses in bare web urls",
      all
        (List.map
           (fun destination ->
             S.web_links_in_text ("See (" ^ destination ^ ").")
             = [ { S.columns = (5, 5 + S.cell_width destination);
                   destination } ])
           [ "https://en.wikipedia.org/wiki/Function_(mathematics)";
             "https://en.wikipedia.org/wiki/Function_(mathematics)?q=(alpha)?" ]) );
    ( "decorates a contiguous web link with one osc8 pair",
      let destination = "https://example.com/a/very/long/path" in
      S.decorate_line destination
        [ { S.columns = (0, S.cell_width destination); destination } ]
      = [ S.osc8_hyperlink destination destination ]
      && S.decorate_line "not linked" [] = [ "not linked" ] );
    ( "wrapping maps repeated link labels by source position",
      S.remap_wrapped ~source_text:"here here"
        ~links:
          [ { S.columns = (5, 9);
              destination = "https://example.com" } ]
        [ "here here" ]
      = [ ( "here here",
            [ { S.columns = (5, 9);
                destination = "https://example.com" } ] ) ] );
    ( "wrapping maps multiple links across indented unicode lines",
      let text = "alpha \xf0\x9f\x98\x80here middle there end" in
      (* emoji width 2: here at col 8, there at col 20 *)
      S.remap_wrapped ~source_text:text
        ~links:
          [ { S.columns = (8, 12);
              destination = "https://example.com/first" };
            { S.columns = (20, 25);
              destination = "https://example.com/second" } ]
        [ "  alpha \xf0\x9f\x98\x80here"; "    middle there end" ]
      = [ ( "  alpha \xf0\x9f\x98\x80here",
            [ { S.columns = (10, 14);
                destination = "https://example.com/first" } ] );
          ( "    middle there end",
            [ { S.columns = (11, 16);
                destination = "https://example.com/second" } ] ) ] );
    ( "buffer hyperlinks follow word wrapping",
      let destination = "https://example.com/path" in
      S.buffer_linked_text ~width:18 ~scroll:0
        [ ("See ", None); (destination, Some destination);
          (" now", None) ]
      = destination );
    ( "buffer hyperlinks follow scrolled wrapped rows",
      let visible = "https://example.com/visible" in
      S.buffer_linked_text_lines ~width:8 ~height:2 ~scroll:2
        [ [ ("hidden", Some "https://example.com/hidden") ];
          [ ("prefix ", None); ("visible-link", Some visible) ];
          [ ("trailing", Some "https://example.com/trailing") ] ]
      = "visible-link" );
    ( "buffer hyperlinks follow wrapped wide glyphs",
      let destination = "https://example.com/wide" in
      S.buffer_linked_text ~width:6 ~scroll:0
        [ ("\xe5\x89\x8d\xe6\x96\x87 ", None);
          ("\xe6\xbc\xa2\xe5\xad\x97\xe6\xbc\xa2\xe5\xad\x97",
           Some destination);
          (" \xe5\xbe\x8c\xe6\x96\x87", None) ]
      = "\xe6\xbc\xa2\xe5\xad\x97\xe6\xbc\xa2\xe5\xad\x97" );
    ( "buffer hyperlinks follow wrapped halfwidth dakuten",
      let destination = "https://example.com/dakuten" in
      S.buffer_linked_text ~width:5 ~scroll:0
        [ ("\xef\xbd\xb6\xef\xbe\x9e ", None);
          ("\xef\xbe\x8a\xef\xbe\x9flink", Some destination);
          (" tail", None) ]
      = "\xef\xbe\x8a\xef\xbe\x9flink" );
    ( "forced width hyperlinks render wide and halfwidth cells snapshot",
      let destination = "https://example.com/rendered" in
      S.buffer_linked_text ~width:14 ~scroll:0
        [ ("prefix ", None);
          ("\xe6\xbc\xa2\xe5\xad\x97 \xef\xbd\xb6\xef\xbe\x9e",
           Some destination);
          (" tail", None) ]
      = "\xe6\xbc\xa2\xe5\xad\x97 \xef\xbd\xb6\xef\xbe\x9e" );
    ( "buffer hyperlinks preserve visible cell width for ratatui diff",
      let destination = Some "https://example.com/dakuten" in
      let linked = "\xef\xbd\xb6\xef\xbe\x9e" in
      S.cell_width linked = 2
      && S.diff_cells ~previous:"       "
           ~next_linked:
             [ (linked, destination); (" ", None); ("t", None);
               ("a", None); ("i", None); ("l", None) ]
         = [ (0, linked); (3, "t"); (4, "a"); (5, "i"); (6, "l") ] );
    ( "matching hyperlinks preserve visible cell width for ratatui diff",
      let destination = Some "https://example.com/dakuten" in
      let linked = "\xef\xbd\xb6\xef\xbe\x9e" in
      S.cell_width linked = 2
      && S.diff_cells ~previous:"       "
           ~next_linked:
             [ (linked, destination); (" ", destination);
               ("t", destination); ("a", destination);
               ("i", destination); ("l", destination) ]
         = [ (0, linked); (2, " "); (3, "t"); (4, "a"); (5, "i");
             (6, "l") ] );
    ( "trusted file destination receives osc8 without enabling plain file links",
      let file_url = "file:///tmp/viewer.html" in
      S.trusted_osc8_hyperlink file_url "view"
      = "\x1b]8;;" ^ file_url ^ "\x07view\x1b]8;;\x07"
      && S.osc8_hyperlink file_url "view" = "view" );
    ( "trusted workspace files require confined regular inert sources",
      let workspace = "/ws" in
      let validate candidate entry =
        S.validate_trusted_workspace_file ~workspace candidate entry
      in
      let good = validate "src/safe.rs" entry_ok in
      good = Some "file:///ws/src/safe.rs"
      && validate "src\\safe.rs" entry_ok = good
      && (match good with
          | Some dest ->
              contains dest "file://"
              && S.osc8_hyperlink dest "safe.rs" = "safe.rs"
          | None -> false)
      && all
           (List.map
              (fun candidate ->
                let entry =
                  if candidate = "src/missing.rs" then
                    { entry_ok with exists = false }
                  else if candidate = "src/directory.rs" then
                    { entry_ok with is_file = false }
                  else entry_ok
                in
                validate candidate entry = None)
              [ "../safe.rs"; "src/../src/safe.rs"; "/src/safe.rs";
                "src\\\\safe.rs"; "src\\..\\safe.rs"; "\\src\\safe.rs";
                "\\\\server\\share\\safe.rs"; "C:\\src\\safe.rs";
                "file://src/safe.rs"; "src/safe.rs\x07";
                "src/.hidden.rs"; "src/missing.rs"; "src/directory.rs";
                "src/run.py" ])
      && validate "src/escape.rs"
           { entry_ok with escapes_workspace = true }
         = None
      && validate "src/disguised.rs"
           { entry_ok with resolved_extension = Some "py" }
         = None );
    (* ---- debug_config.rs ---- *)
    ( "debug config output lists agents fields",
      let rendered =
        S.render_debug_config
          ~layers:
            [ { S.label = "agents"; enabled = true;
                disabled_reason = None;
                entries =
                  [ ("max_threads", "4"); ("max_depth", "1") ];
                raw_value_heading = None; raw_value = None } ]
          ~requirements:[]
      in
      contains rendered "agents (enabled)"
      && contains rendered "max_threads"
      && contains rendered "Requirements:\n  <none>" );
    ( "debug config output lists all layers including disabled",
      let rendered =
        S.render_debug_config
          ~layers:
            [ { S.label = "user"; enabled = true;
                disabled_reason = None; entries = [];
                raw_value_heading = None; raw_value = None };
              { S.label = "project"; enabled = false;
                disabled_reason = Some "project is untrusted";
                entries = []; raw_value_heading = None;
                raw_value = None } ]
          ~requirements:[]
      in
      contains rendered "(enabled)"
      && contains rendered "(disabled)"
      && contains rendered "reason: project is untrusted"
      && contains rendered "Requirements:"
      && contains rendered "  <none>" );
    ( "debug config output lists requirement sources",
      let source = "legacy managed_config.toml (MDM)" in
      let rendered =
        S.render_debug_config ~layers:[]
          ~requirements:
            [ S.requirement_line "sqlite_home" "/tmp/sqlite" source;
              S.requirement_line "allow_login_shell" "false" source;
              S.requirement_line "network_proxy"
                "enabled=true, transparent_tcp=true, \
                 domains={example.com=allow}, \
                 review_domains={api.example.com}, \
                 header_injections=1 hosts={api.example.com}"
                source ]
      in
      contains rendered
        ("network_proxy: enabled=true, transparent_tcp=true, \
          domains={example.com=allow}, \
          review_domains={api.example.com}, header_injections=1 \
          hosts={api.example.com} (source: " ^ source ^ ")")
      && not (contains rendered "secret-looking-value")
      && not (contains rendered "  - rules:") );
    ( "debug config output filters sandbox modes blocked by deny read requirements",
      let modes =
        S.filter_sandbox_modes
          ~allowed:
            [ "read-only"; "workspace-write"; "danger-full-access";
              "external-sandbox" ]
          ~deny_read:true
      in
      modes = [ "read-only"; "workspace-write" ]
      && not (contains (String.concat "," modes) "danger-full-access")
      && not (contains (String.concat "," modes) "external-sandbox") );
    ( "debug config output lists approvals reviewer as requirement",
      let source = "legacy managed_config.toml (MDM)" in
      let rendered =
        S.render_debug_config ~layers:[]
          ~requirements:
            [ S.requirement_line "allowed_approvals_reviewers"
                "auto_review" source ]
      in
      contains rendered "allowed_approvals_reviewers: auto_review"
      && not (contains rendered "Requirements:\n  <none>") );
    ( "debug config output formats unix socket permissions",
      let source = "requirements.toml" in
      let rendered =
        S.render_debug_config ~layers:[]
          ~requirements:
            [ S.requirement_line "network_proxy"
                "unix_sockets={/tmp/blocked.sock=deny, \
                 /tmp/codex.sock=allow}"
                source ]
      in
      contains rendered
        ("network_proxy: unix_sockets={/tmp/blocked.sock=deny, \
          /tmp/codex.sock=allow} (source: " ^ source ^ ")") );
    ( "debug config network requirement surfaces",
      all
        (List.map
           (fun table ->
             let rendered =
               S.render_debug_config
                 ~layers:
                   [ { S.label = table; enabled = true;
                       disabled_reason = None;
                       entries = [ ("enabled", "true") ];
                       raw_value_heading = None; raw_value = None } ]
                 ~requirements:[]
             in
             contains rendered (table ^ " (enabled)")
             && contains rendered "enabled = true")
           [ "network_proxy"; "network" ]) );
    ( "debug config output lists session flag key value pairs",
      let rendered =
        S.render_debug_config
          ~layers:
            [ { S.label = "session-flags"; enabled = true;
                disabled_reason = None;
                entries =
                  [ ("model", "\"gpt-5\"");
                    ("sandbox_workspace_write.network_access", "true");
                    ("sandbox_workspace_write.writable_roots",
                     "[\"/tmp\"]") ];
                raw_value_heading = None; raw_value = None } ]
          ~requirements:[]
      in
      contains rendered "session-flags (enabled)"
      && contains rendered "     - model = \"gpt-5\""
      && contains rendered
           "     - sandbox_workspace_write.network_access = true"
      && contains rendered "sandbox_workspace_write.writable_roots"
      && contains rendered "/tmp" );
    ( "debug config output shows legacy mdm layer value",
      let raw =
        "# managed by MDM\nmodel = \"managed_model\"\n\
         approval_policy = \"never\""
      in
      let rendered =
        S.render_debug_config
          ~layers:
            [ { S.label = "legacy managed_config.toml (MDM)";
                enabled = true; disabled_reason = None; entries = [];
                raw_value_heading = Some "MDM value:";
                raw_value = Some raw } ]
          ~requirements:[]
      in
      contains rendered "legacy managed_config.toml (MDM) (enabled)"
      && contains rendered "MDM value:"
      && contains rendered "# managed by MDM"
      && contains rendered "model = \"managed_model\""
      && contains rendered "approval_policy = \"never\"" );
    ( "debug config output shows enterprise managed layer value",
      let raw =
        "# managed by cloud\nmodel = \"enterprise_model\"\n\
         approval_policy = \"never\""
      in
      let rendered =
        S.render_debug_config
          ~layers:
            [ { S.label = "enterprise-managed (Base policy, cfg_123)";
                enabled = true; disabled_reason = None; entries = [];
                raw_value_heading =
                  Some "Enterprise-managed config value:";
                raw_value = Some raw } ]
          ~requirements:[]
      in
      contains rendered "enterprise-managed (Base policy, cfg_123) (enabled)"
      && contains rendered "Enterprise-managed config value:"
      && not (contains rendered "MDM value:")
      && contains rendered "# managed by cloud"
      && contains rendered "model = \"enterprise_model\""
      && contains rendered "approval_policy = \"never\"" );
    ( "debug config output normalizes empty web search mode list",
      let source = "legacy managed_config.toml (MDM)" in
      let modes = S.normalize_web_search_modes [] in
      let rendered =
        S.render_debug_config ~layers:[]
          ~requirements:
            [ S.requirement_line "allowed_web_search_modes"
                (String.concat ", " modes) source ]
      in
      contains rendered
        ("allowed_web_search_modes: disabled (source: " ^ source ^ ")") );
    ( "debug config output lists managed hooks requirement",
      let source = "legacy managed_config.toml (MDM)" in
      let rendered =
        S.render_debug_config ~layers:[]
          ~requirements:
            [ "hooks: handlers=1 (source: " ^ source ^ ")" ]
      in
      contains rendered "hooks:"
      && contains rendered "handlers=1"
      && contains rendered ("(source: " ^ source ^ ")") );
    ( "session all proxy url uses socks when enabled",
      S.session_all_proxy_url ~http_addr:"127.0.0.1:3128"
        ~socks_addr:"127.0.0.1:8081" ~socks_enabled:true
      = "socks5h://127.0.0.1:8081" );
    ( "session all proxy url uses http when socks disabled",
      S.session_all_proxy_url ~http_addr:"127.0.0.1:3128"
        ~socks_addr:"127.0.0.1:8081" ~socks_enabled:false
      = "http://127.0.0.1:3128" );
    (* ---- tooltips.rs ---- *)
    ( "random tooltip returns some tip when available",
      S.pick_tooltip ~seed:42 [ "tip one"; "tip two" ] <> None );
    ( "random tooltip is reproducible with seed",
      S.pick_tooltip ~seed:7 [ "a"; "b"; "c"; "d" ]
      = S.pick_tooltip ~seed:7 [ "a"; "b"; "c"; "d" ] );
    ( "desktop app tips render at narrow width",
      all
        (List.map
           (fun tip ->
             S.cell_width tip > 40
             && contains tip "desktop app")
           [ S.macos_app_tooltip; S.windows_app_tooltip;
             S.linux_app_tooltip_text ]) );
    ( "desktop app tooltip uses supported platform launcher",
      S.app_tooltip ~platform:"macos" ~has_display:false ~is_wsl:false
      = Some S.macos_app_tooltip
      && S.app_tooltip ~platform:"windows" ~has_display:false
           ~is_wsl:false
         = Some S.windows_app_tooltip
      && S.app_tooltip ~platform:"linux" ~has_display:false
           ~is_wsl:false
         = None );
    ( "linux desktop app tooltip requires graphical native session",
      S.linux_app_tooltip ~has_display:true ~is_wsl:false
      = Some S.linux_app_tooltip_text
      && S.linux_app_tooltip ~has_display:false ~is_wsl:false = None
      && S.linux_app_tooltip ~has_display:true ~is_wsl:true = None );
    ( "plans use platform app tip",
      let app_tip = Some S.linux_app_tooltip_text in
      all
        (List.map
           (fun _plan ->
             let seen =
               List.init 32 (fun seed ->
                   S.preferred_tooltip ~seed ~announcement:None
                     ~app_tip)
             in
             List.mem None seen && List.mem app_tip seen
             && all
                  (List.map
                     (fun v -> v = None || v = app_tip)
                     seen))
           [ Some "free"; Some "go"; Some "plus"; Some "pro"; None ]) );
    ( "announcement tip toml picks last matching",
      let select toml =
        match S.parse_announcements toml with
        | Some tips ->
            S.select_announcement tips ~plan:None ~os:"linux"
              ~today:"2026-12-27" ~version:"0.1.0"
        | None -> None
      in
      select
        "[[announcements]]\ncontent = \"first\"\n\
         from_date = \"2000-01-01\"\n\n\
         [[announcements]]\ncontent = \"latest match\"\n\
         version_regex = \".*\"\ntarget_app = \"cli\"\n\n\
         [[announcements]]\ncontent = \"should not match\"\n\
         to_date = \"2000-01-01\"\n"
      = Some "latest match"
      && select
           "[[announcements]]\ncontent = \"first\"\n\
            from_date = \"2000-01-01\"\ntarget_app = \"cli\"\n\n\
            [[announcements]]\ncontent = \"latest match\"\n\
            version_regex = \".*\"\n\n\
            [[announcements]]\ncontent = \"should not match\"\n\
            to_date = \"2000-01-01\"\n"
         = Some "latest match" );
    ( "announcement tip toml picks no match",
      let toml =
        "[[announcements]]\ncontent = \"first\"\n\
         from_date = \"2000-01-01\"\nto_date = \"2000-01-05\"\n\n\
         [[announcements]]\ncontent = \"latest match\"\n\
         version_regex = \"invalid_version_name\"\n\n\
         [[announcements]]\ncontent = \"should not match either \"\n\
         target_app = \"vsce\"\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:None ~os:"linux"
            ~today:"2026-12-27" ~version:"0.1.0"
          = None
      | None -> false );
    ( "announcement tip toml bad deserialization",
      let toml =
        "[[announcements]]\ncontent = 123\n\
         from_date = \"2000-01-01\"\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:None ~os:"linux"
            ~today:"2026-12-27" ~version:"0.1.0"
          = None
      | None -> true );
    ( "announcement tip toml parse comments",
      let toml =
        "# Example announcement tips for Codex TUI.\n\
         # Each [[announcements]] entry is evaluated in order; \
         the last matching one is shown.\n\n\
         [[announcements]]\n\
         content = \"Welcome to Codex! Check out the new onboarding flow.\"\n\
         from_date = \"2024-10-01\"\nto_date = \"2024-10-15\"\n\
         target_app = \"cli\"\nversion_regex = \"^0\\\\.0\\\\.0$\"\n\n\
         [[announcements]]\n\
         content = \"This is a test announcement\"\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:None ~os:"linux"
            ~today:"2026-12-27" ~version:"0.1.0"
          = Some "This is a test announcement"
      | None -> false );
    ( "announcement tip toml matches target plan type",
      let toml =
        "[[announcements]]\ncontent = \"all plans\"\n\n\
         [[announcements]]\ncontent = \"pro announcement\"\n\
         target_plan_types = [\"pro\", \"enterprise\"]\n\n\
         [[announcements]]\ncontent = \"free announcement\"\n\
         target_plan_types = [\"free\"]\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          let select plan =
            S.select_announcement tips ~plan ~os:"linux"
              ~today:"2026-12-27" ~version:"0.1.0"
          in
          select (Some "pro") = Some "pro announcement"
          && select (Some "free") = Some "free announcement"
          && select (Some "plus") = Some "all plans"
          && select None = Some "all plans"
      | None -> false );
    ( "announcement tip toml rejects unknown target plan type",
      let toml =
        "[[announcements]]\ncontent = \"all plans\"\n\n\
         [[announcements]]\ncontent = \"typo announcement\"\n\
         target_plan_types = [\"prp\"]\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:(Some "unknown")
            ~os:"linux" ~today:"2026-12-27" ~version:"0.1.0"
          = Some "all plans"
      | None -> false );
    ( "announcement tip toml matches target os",
      let toml =
        "[[announcements]]\ncontent = \"linux announcement\"\n\
         target_oses = [\"linux\"]\n\n\
         [[announcements]]\ncontent = \"macos announcement\"\n\
         target_oses = [\"macos\"]\n\n\
         [[announcements]]\ncontent = \"windows announcement\"\n\
         target_oses = [\"windows\"]\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:None ~os:"linux"
            ~today:"2026-12-27" ~version:"0.1.0"
          = Some "linux announcement"
      | None -> false );
    ( "announcement tip toml rejects unknown target os",
      let toml =
        "[[announcements]]\ncontent = \"all operating systems\"\n\n\
         [[announcements]]\ncontent = \"typo announcement\"\n\
         target_oses = [\"amiga\"]\n"
      in
      match S.parse_announcements toml with
      | Some tips ->
          S.select_announcement tips ~plan:None ~os:"linux"
            ~today:"2026-12-27" ~version:"0.1.0"
          = Some "all operating systems"
      | None -> false );
    (* ---- update_versions.rs ---- *)
    ( "search mcp requires a compatible daemon",
      all
        (List.map
           (fun (client, server, expected) ->
             S.daemon_supports_search_mcp ~client ~server = expected)
           [ ("0.9.0", Some "0.9.0", true);
             ("0.9.0", Some "0.10.0", true);
             ("0.10.0", Some "0.9.0", false);
             ("0.10.0", Some "0.10.0-alpha.1", false);
             ("0.10.0", Some "unknown", false);
             ("0.10.0", None, false);
             ("0.0.0", Some "0.0.0", true);
             ("0.0.0", Some "0.10.0", false) ]) );
    ( "extracts version from latest tag",
      S.extract_version_from_latest_tag "rust-v1.5.0" = Ok "1.5.0" );
    ( "latest tag without prefix is invalid",
      match S.extract_version_from_latest_tag "v1.5.0" with
      | Error _ -> true
      | Ok _ -> false );
    ( "prerelease version is not considered newer",
      S.is_newer ~latest:"0.11.0-beta.1" ~current:"0.11.0" = None
      && S.is_newer ~latest:"1.0.0-rc.1" ~current:"1.0.0" = None );
    ( "plain semver comparisons work",
      S.is_newer ~latest:"0.11.1" ~current:"0.11.0" = Some true
      && S.is_newer ~latest:"0.11.0" ~current:"0.11.1" = Some false
      && S.is_newer ~latest:"1.0.0" ~current:"0.9.9" = Some true
      && S.is_newer ~latest:"0.9.9" ~current:"1.0.0" = Some false );
    ( "source build version is not checked",
      S.is_source_build_version "0.0.0"
      && not (S.is_source_build_version "0.1.0") );
    ( "whitespace is ignored",
      S.parse_plain_version " 1.2.3 \n" = Some (1, 2, 3)
      && S.is_newer ~latest:" 1.2.3 " ~current:"1.2.2" = Some true );
    ( "stable clients only warn for older releases",
      all
        (List.map
           (fun (client, server, expected) ->
             S.server_version_notice_kind ~client ~server = expected)
           [ ("0.152.1", "0.152.0", Some S.Older);
             ("0.153.0", "0.152.1", Some S.Older);
             ("0.153.0", "0.153.0-alpha.10.1", Some S.Older);
             ("0.156.0", "0.155.0-alpha.12", Some S.Older);
             ("0.153.0", "0.153.0", None);
             ("0.153.0", "0.154.0", None);
             ("0.153.0", "0.154.0-alpha.1", None);
             ("0.153.0", "0.0.0", None);
             ("0.153.0", "0.0.0-alpha.1", None);
             ("0.153.0", "0.152.0+dev", None) ]) );
    ( "prerelease clients compare within the same release line",
      all
        (List.map
           (fun (newer, older) ->
             S.server_version_notice_kind ~client:newer ~server:older
             = Some S.Older
             && S.server_version_notice_kind ~client:older
                  ~server:newer
                = None
             && S.server_version_notice_kind ~client:newer
                  ~server:newer
                = None)
           [ ("0.155.0-alpha.23", "0.155.0-alpha.22");
             ("0.155.0-alpha.24", "0.155.0-alpha.23");
             ("0.153.0-alpha.10", "0.153.0-alpha.9");
             ("0.153.0-alpha.10.1", "0.153.0-alpha.9.2");
             ("0.153.0-alpha.10.10", "0.153.0-alpha.10.9");
             ("0.153.0-alpha.10.1", "0.153.0-alpha.10");
             ("0.155.0", "0.155.0-alpha.23") ]) );
    ( "prerelease clients on other release lines and local clients warn for mismatches",
      all
        (List.map
           (fun (client, server) ->
             S.server_version_notice_kind ~client ~server
             = Some S.Different
             && S.server_version_notice_kind ~client ~server:client
                = None)
           [ ("0.155.0-alpha.23", "0.156.0");
             ("0.155.0-alpha.12", "0.154.0");
             ("0.0.0", "0.153.0");
             ("0.0.0", "0.153.0-alpha.10");
             ("0.153.0+dev", "0.153.0");
             ("0.153.0-alpha.10", "0.0.0") ]) );
    ( "unknown or malformed versions do not produce notices",
      all
        (List.concat_map
           (fun version ->
             List.map
               (fun release ->
                 S.server_version_notice_kind ~client:version
                   ~server:release
                 = None
                 && S.server_version_notice_kind ~client:release
                      ~server:version
                    = None)
               [ "0.153.0"; "0.153.0-alpha.10"; "0.0.0" ])
           [ "unknown"; "dev"; "0.0.0.0"; "0.153"; "0.153.0.1";
             " 0.153.0"; "+0.153.0"; "0.0153.0"; "0.153.0-alpha.01";
             "0.153.0-alpha..1" ]) );
    (* ---- additional_dirs.rs ---- *)
    ( "returns none for workspace write",
      S.add_dir_warning ~dirs:[ "/tmp/example" ]
        ~profile:S.Workspace_write
      = None );
    ( "returns none for danger full access",
      S.add_dir_warning ~dirs:[ "/tmp/example" ]
        ~profile:S.Danger_full_access
      = None );
    ( "returns none for external sandbox",
      S.add_dir_warning ~dirs:[ "/tmp/example" ]
        ~profile:S.External_sandbox
      = None );
    ( "warns for read only",
      S.add_dir_warning ~dirs:[ "relative"; "/abs" ]
        ~profile:S.Read_only
      = Some
          "Ignoring --add-dir (relative, /abs) because the effective \
           permissions do not allow additional writable roots. Switch \
           to workspace-write or danger-full-access to allow them." );
    ( "warns when profile can write elsewhere but not cwd",
      S.add_dir_warning ~dirs:[ "/tmp/extra" ]
        ~profile:S.Managed_write_elsewhere
      = Some
          "Ignoring --add-dir (/tmp/extra) because the effective \
           permissions do not allow additional writable roots. Switch \
           to workspace-write or danger-full-access to allow them." );
    ( "returns none when no additional dirs",
      S.add_dir_warning ~dirs:[] ~profile:S.Read_only = None );
    (* ---- branch_summary.rs ---- *)
    ( "branch diff stats prefers remote default ref over stale local branch",
      let git args =
        "git" :: "-c" :: "safe.bareRepository=explicit" :: args
      in
      let resp argv stdout =
        { S.argv; exit_code = 0; stdout }
      in
      let runner =
        S.make_runner
          [ resp (git [ "rev-parse"; "--git-dir" ]) ".git\n";
            resp (git [ "remote" ]) "origin\n";
            resp
              (git
                 [ "symbolic-ref"; "--quiet";
                   "refs/remotes/origin/HEAD" ])
              "refs/remotes/origin/main\n";
            resp
              (git
                 [ "rev-parse"; "--verify"; "--quiet";
                   "refs/remotes/origin/main" ])
              "remote-main-sha\n";
            resp
              (git [ "merge-base"; "HEAD"; "refs/remotes/origin/main" ])
              "base-sha\n";
            resp (git [ "diff"; "--numstat"; "base-sha..HEAD" ])
              "1\t0\tfile\n" ]
      in
      S.branch_diff_stats runner = Some (1, 0)
      && S.runner_saw runner
           (git [ "merge-base"; "HEAD"; "refs/remotes/origin/main" ]) );
    ( "open pull request uses current branch view first",
      let runner =
        S.make_runner
          [ { S.argv =
                [ "gh"; "pr"; "view"; "--json"; "number,url,state" ];
              exit_code = 0;
              stdout =
                "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"OPEN\"}" } ]
      in
      S.open_pull_request runner S.Daemon_default
      = Some
          { S.number = 20252;
            url = "https://github.com/openai/codex/pull/20252" }
      && not
           (S.runner_saw runner
              [ "git"; "-c"; "safe.bareRepository=explicit";
                "rev-parse"; "HEAD" ]) );
    ( "stalled policy read skips gh and commit fallback",
      let runner = S.make_runner [] in
      S.open_pull_request runner (S.Stalled_policy) = None
      && runner.S.seen = [ ([ "config-requirements-read" ], None) ] );
    ( "open pull request falls back to parent repo commit lookup",
      let git args =
        "git" :: "-c" :: "safe.bareRepository=explicit" :: args
      in
      let runner =
        S.make_runner
          [ { S.argv =
                [ "gh"; "pr"; "view"; "--json"; "number,url,state" ];
              exit_code = 1; stdout = "" };
            { S.argv = git [ "rev-parse"; "HEAD" ]; exit_code = 0;
              stdout = "head-sha\n" };
            { S.argv =
                [ "gh"; "repo"; "view"; "--json";
                  "nameWithOwner,parent" ];
              exit_code = 0;
              stdout =
                "{\"nameWithOwner\":\"fcoury/codex\",\"parent\":{\"nameWithOwner\":\"openai/codex\"}}" };
            { S.argv =
                [ "gh"; "api"; "-H";
                  "Accept: application/vnd.github+json";
                  "repos/openai/codex/commits/head-sha/pulls" ];
              exit_code = 0;
              stdout =
                "[{\"number\":20252,\"html_url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"open\"}]" } ]
      in
      S.open_pull_request runner (S.Profile ":danger-full-access")
      = Some
          { S.number = 20252;
            url = "https://github.com/openai/codex/pull/20252" }
      && all
           (List.map
              (fun (argv, profile) ->
                profile
                = (if List.hd argv = "gh" then
                     Some ":danger-full-access"
                   else None))
              runner.S.seen)
      && S.runner_saw runner
           [ "gh"; "api"; "-H"; "Accept: application/vnd.github+json";
             "repos/openai/codex/commits/head-sha/pulls" ] );
    ( "status line pr view parser requires open pr",
      S.pull_request_from_view_output
        "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"OPEN\"}"
      = Some
          { S.number = 20252;
            url = "https://github.com/openai/codex/pull/20252" }
      && S.pull_request_from_view_output
           "{\"number\":20252,\"url\":\"https://github.com/openai/codex/pull/20252\",\"state\":\"MERGED\"}"
         = None );
    ( "status line pr fallback searches parent repo first",
      S.repo_search_order_from_output
        "{\"nameWithOwner\":\"fcoury/codex\",\"parent\":{\"nameWithOwner\":\"openai/codex\"}}"
      = Some [ "openai/codex"; "fcoury/codex" ] );
    (* ---- git_action_directives.rs ---- *)
    ( "strips and parses git action directives",
      let visible, actions =
        S.parse_assistant_markdown
          "Done\n\n::git-stage{cwd=\"/repo\"} \
           ::git-push{cwd=\"/repo\" branch=\"feat/x\"} \
           ::git-stage{cwd=\"C:\\repo\\\"} \
           ::git-create-branch{cwd=\"/tmp/repo\\\" branch=\"feat\"}"
          "/repo"
      in
      visible = "Done"
      && actions
         = [ S.Stage "/repo"; S.Push ("/repo", "feat/x");
             S.Stage "C:\\repo\\";
             S.Create_branch ("/tmp/repo\\", "feat") ] );
    ( "hides malformed directives without materializing rows",
      let visible, actions =
        S.parse_assistant_markdown "Done ::git-push{cwd=\"/repo\"}"
          "/repo"
      in
      visible = "Done" && actions = [] );
    ( "parses unquoted git flags and quoted closing braces",
      let visible, actions =
        S.parse_assistant_markdown
          "Done ::git-create-pr{cwd=\"C:\\repo\" \
           branch=\"feature/{rollout}\" isDraft=true}"
          "/repo"
      in
      visible = "Done"
      && actions
         = [ S.Create_pr ("C:\\repo", "feature/{rollout}", None, true) ] );
    ( "renders code comment directives as markdown",
      let visible, actions =
        S.parse_assistant_markdown
          ("Found two issues.\n\n"
           ^ "::code-comment{title=\"Fix body= parsing\" \
              body=\"C:\\temp says \\\"foo\\\" here; keep \
              role=\\\"tab\\\", ::git-stage{cwd=/tmp}, file=, and \
              \\n literal.\" file=\"/repo/src/app.ts\" start=10 \
              end=12 priority=\"P2\"} ::git-stage{cwd=\"/repo\"}"
           ^ "\n\n"
           ^ ":::code-comment{title='[P1] Clamp the range' \
              body='The line range should match the App.' \
              file='codex/src/range.ts' start=8 end=2 priority=3}")
          "/repo"
      in
      contains visible "- [P2] Fix body= parsing"
      && contains visible "src/app.ts:10-12"
      && contains visible "- [P1] Clamp the range"
      && contains visible "codex/src/range.ts:8"
      && actions = [ S.Stage "/repo" ] );
    ( "preserves non directive and malformed code comment text",
      let markdown =
        "Mention `::code-comment{title=\"Example\"}` and \
         `::git-push}` inline.\n\
         ::code-comment{title=\"Missing body\" \
         file=\"/repo/src/app.ts\"}"
      in
      fst (S.parse_assistant_markdown markdown "/repo") = markdown );
    ( "last created branch cwd uses the last matching directive",
      let _, actions =
        S.parse_assistant_markdown
          "::git-create-branch{cwd=\"/first\" branch=\"first\"}\n\
           ::git-push{cwd=\"/repo\" branch=\"first\"}\n\
           ::git-create-branch{cwd=\"/second\" branch=\"second\"}"
          "/repo"
      in
      S.last_created_branch_cwd actions = Some "/second" );
    (* ---- exec_command.rs ---- *)
    ( "test escape command",
      S.escape_command [ "foo"; "bar baz"; "weird&stuff" ]
      = "foo 'bar baz' 'weird&stuff'" );
    ( "test strip bash lc and escape",
      all
        (List.map
           (fun shell ->
             S.strip_bash_lc_and_escape [ shell; "-lc"; "echo hello" ]
             = "echo hello")
           [ "bash"; "zsh"; "/usr/bin/zsh"; "/bin/bash" ]) );
    ( "split command string round trips shell wrappers",
      let command =
        S.escape_command
          [ "/bin/zsh"; "-lc"; "python3 -c 'print(\"Hello, world!\")'" ]
      in
      S.split_command_string command
      = [ "/bin/zsh"; "-lc"; "python3 -c 'print(\"Hello, world!\")'" ] );
    ( "split command string preserves non roundtrippable windows commands",
      let command =
        "C:\\Program Files\\Git\\bin\\bash.exe -lc \"echo hi\""
      in
      S.split_command_string command = [ command ] );
    (* ---- external_editor.rs ---- *)
    ( "resolve editor prefers visual",
      S.resolve_editor_command ~visual:(Some "vis")
        ~editor:(Some "ed")
      = Ok [ "vis" ] );
    ( "resolve editor errors when unset",
      S.resolve_editor_command ~visual:None ~editor:None
      = Error S.Missing_editor );
    ( "run editor returns updated content",
      S.run_editor ~seed:"seed" ~command:[ "edit.sh" ]
        ~effect:(fun _seed -> "edited")
      = Ok "edited" );
    (* ---- npm_registry.rs ---- *)
    ( "ready version requires latest dist tag and root dist",
      S.ensure_version_ready
        { S.latest_dist_tag = Some "1.2.3";
          versions =
            [ ( "1.2.3",
                Some
                  ( Some
                      "https://registry.npmjs.org/@openai/codex/-/codex-1.2.3.tgz",
                    Some "sha512-1.2.3" ) ) ] }
        "1.2.3"
      = Ok () );
    ( "ready version rejects stale latest dist tag",
      match
        S.ensure_version_ready
          { S.latest_dist_tag = Some "1.2.2";
            versions =
              [ ( "1.2.3",
                  Some (Some "https://example.com/x.tgz", Some "sha") )
              ] }
          "1.2.3"
      with
      | Error err -> contains err "latest dist-tag"
      | Ok () -> false );
    ( "ready version rejects missing root dist",
      match
        S.ensure_version_ready
          { S.latest_dist_tag = Some "1.2.3";
            versions = [ ("1.2.3", None) ] }
          "1.2.3"
      with
      | Error err -> contains err "missing dist metadata"
      | Ok () -> false ) ]
