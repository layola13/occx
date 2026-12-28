open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if
      text.[!i] = '\027' && !i + 1 < String.length text
      && text.[!i + 1] = '['
    then begin
      i := !i + 2;
      while
        !i < String.length text
        && not (text.[!i] >= '@' && text.[!i] <= '~')
      do
        incr i
      done;
      if !i < String.length text then incr i
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let () =
  let root = Filename.temp_file "codexskin" "" in
  Sys.remove root;
  Unix.mkdir root 0o755;
  let home = Filename.concat root "home" in
  Unix.mkdir home 0o755;
  Unix.putenv "HOME" home;
  Unix.putenv "XDG_CONFIG_HOME" (Filename.concat home ".config");
  let repo =
    let rec go dir depth =
      if
        Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
        && Sys.file_exists (Filename.concat dir "dune-project")
      then dir
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in
    go (Sys.getcwd ()) 8
  in
  let shared =
    [
      "ocmini_cmd.ml";
      "ocmini_tools.ml";
      "ocmini_error.ml";
      "muse_common.ml";
      "waterfall_actions.ml";
    ]
  in
  let shared_path file =
    let ocmini = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists ocmini then ocmini
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let plugin_src = Filename.concat repo "plugins/codex-skin" in
  let plugin_dir = Filename.concat root "codex-skin" in
  Unix.mkdir plugin_dir 0o755;
  let compile part =
    let command =
      Printf.sprintf
        "cp %s %s %s %s %s %s && cd %s && ocamlopt -thread -o %s unix.cmxa threads.cmxa json.ml plugin_sdk.ml codex_skin_common.ml %s %s"
        (Filename.quote (Filename.concat repo "lib/json.ml"))
        (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
        (String.concat " "
           (List.map
              (fun file -> Filename.quote (shared_path file))
              shared))
        (Filename.quote (Filename.concat plugin_src "codex_skin_common.ml"))
        (Filename.quote (Filename.concat plugin_src (part ^ ".ml")))
        (Filename.quote plugin_dir)
        (Filename.quote plugin_dir)
        (Filename.quote (Filename.concat plugin_dir part))
        (String.concat " " shared)
        (Filename.quote (part ^ ".ml"))
    in
    check ("compile " ^ part) (Sys.command command = 0)
  in
  compile "server";
  compile "tui";
  compile "frontend";
  (* Legacy HOME state from an older install: prompt toggle on.
     Skin-only plugin must ignore it entirely. *)
  let config_dir = Filename.concat home ".config/opencode" in
  Unix.mkdir (Filename.concat home ".config") 0o755;
  Unix.mkdir config_dir 0o755;
  let legacy = open_out_bin (Filename.concat config_dir "codex-skin.json") in
  output_string legacy "{\"skin\":false,\"prompt\":true}\n";
  close_out legacy;
  let theme_document = ref Json.Null in
  (* TUI part: skin toggle + theme; no prompt command. *)
  (match Tui_plugin_js.load plugin_dir with
   | Error message -> failwith ("tui load: " ^ message)
   | Ok loaded ->
       check "tui id" (loaded.plugin_id = "codex-skin.tui");
       check "slash commands"
         (List.exists
            (fun (c : Tui_plugin_js.command) ->
              c.slash_name = Some "codex-skin")
            loaded.commands
         && List.exists
              (fun (c : Tui_plugin_js.command) ->
                c.slash_name = Some "codex-off")
              loaded.commands
         && not
              (List.exists
                 (fun (c : Tui_plugin_js.command) ->
                   c.slash_name = Some "codex-prompt")
                 loaded.commands));
       (match Tui_plugin_js.dispatch loaded ~id:"codex-skin" () with
        | Ok _ -> (
            match loaded.pending_theme with
            | Some (Json.Object fields) ->
                check "theme name codex"
                  (List.assoc_opt "name" fields
                   = Some (Json.String "codex"));
                check "theme document present"
                  (List.mem_assoc "document" fields);
                theme_document :=
                  Option.value (List.assoc_opt "document" fields)
                    ~default:Json.Null
            | _ -> failwith "expected theme request")
        | Error message -> failwith ("dispatch skin: " ^ message));
       (* /codex-skin enters the plugin's own frontend renderer
          process (no host descriptor): mode "codex" plus
          layout.frontendRenderer pointing at the plugin's
          frontend executable. *)
       check "skin mode codex" (loaded.pending_mode = Some "codex");
       (match loaded.pending_layout with
        | Some (Json.Object fields) -> (
            match List.assoc_opt "frontendRenderer" fields with
            | Some (Json.String path) ->
                check "renderer is plugin frontend"
                  (Filename.basename path = "frontend");
                (match Frontend_plugin.spawn (Filename.concat plugin_dir "frontend") with
                 | None -> failwith "frontend spawn"
                 | Some renderer ->
                     check "renderer name" (renderer.Frontend_plugin.name = "codex");
                     check "renderer exit slashes"
                       (List.mem "opencode" renderer.Frontend_plugin.exit_slashes);
                     let frame =
                       Frontend_plugin.frame renderer ~width:80 ~height:24
                         ~settled:[ ("user", "hello codex", ""); ("assistant", "done", "") ]
                         ~live:[]
                         ~state_fields:
                           [
                             ("input", Json.String "");
                             ("cursor", Json.Number "0");
                             ("model", Json.String "iceman-free");
                             ("provider", Json.String "opencode");
                             ("agent", Json.String "build");
                             ("directory", Json.String "/tmp/proj");
                             ("version", Json.String "2.5.1");
                             ("tokens", Json.String "");
                             ("running", Json.Bool false);
                             ("notice", Json.String "");
                             ("pending", Json.Number "0");
                             ("shell", Json.Bool false);
                             ("exitArmed", Json.Bool false);
                             ("now", Json.Number "1000.0");
                           ]
                     in
                     (match frame with
                      | None -> failwith "frontend frame"
                      | Some frame ->
                          let settled = String.concat "\n" frame.Frontend_plugin.settled in
                          let footer = String.concat "\n" frame.Frontend_plugin.footer in
                          check "header codex" (contains settled ">_ ");
                          check "header title" (contains settled "OpenAI Codex");
                          check "header directory" (contains settled "/tmp/proj");
                          check "user cell" (contains settled "hello codex");
                          check "assistant cell" (contains settled "done");
                          check "composer placeholder"
                            (contains footer "Ask Codex to do anything");
                          check "footer hints" (contains footer "for shortcuts");
                          check "footer statusline" (contains footer "iceman-free"));
                     (* parity2 cells: exec continuations,
                        exploring aggregation, plan, patch,
                        pending preview, context-left, pager *)
                     let frame2 =
                       Frontend_plugin.frame renderer ~width:80
                         ~height:24
                         ~settled:
                           [
                             ("user", "hello codex", "");
                             ("assistant", "done", "");
                             ( "tool",
                               "shell\nline1\nline2\nline3\nline4",
                               "{\"command\":\"echo one\\necho two\\necho three\\necho four\",\"_status\":\"completed\",\"_metadata\":{\"exit\":2}}" );
                             ("tool", "read", "{\"filePath\":\"a.ml\"}");
                             ("tool", "read", "{\"filePath\":\"b.ml\"}");
                             ( "tool",
                               "grep",
                               "{\"pattern\":\"shimmer\",\"path\":\"src\",\"_metadata\":{\"exit\":1}}" );
                             ( "tool",
                               "read",
                               "{\"filePath\":\"c.ml\",\"_metadata\":{\"exit\":3}}" );
                             ( "assistant",
                               "Plan:\n<proposed_plan>\n# Steps\n- **inspect** `parser.ml`\n- ship it\n</proposed_plan>",
                               "" );
                             ( "tool",
                               "todowrite",
                               "{\"todos\":[{\"content\":\"step one\",\"status\":\"completed\"},{\"content\":\"step two\",\"status\":\"in_progress\"}]}" );
                             ( "tool",
                               "edit",
                               "{\"filePath\":\"x.ml\",\"_metadata\":{\"files\":[{\"file\":\"x.ml\",\"status\":\"modified\",\"patch\":\"@@ -10,2 +10,2 @@\\n-let s = \\\"old\\\"\\n+let s = \\\"new\\\"\\n@@ -40,1 +40,1 @@\\n-let d = 4\\n+let d = 5\"}]}}" );
                           ]
                         ~live:[]
                         ~state_fields:
                           [
                             ("input", Json.String "");
                             ("cursor", Json.Number "0");
                             ("model", Json.String "iceman-free");
                             ("provider", Json.String "opencode");
                             ("agent", Json.String "build");
                             ("directory", Json.String "/tmp/proj");
                             ("version", Json.String "2.5.1");
                             ("tokens", Json.String "");
                             ("running", Json.Bool false);
                             ("notice", Json.String "");
                             ("pending", Json.Number "1");
                             ( "pendingTexts",
                               Json.Array
                                 [
                                   Json.Object
                                     [
                                       ("text", Json.String "queued hello");
                                       ("delivery", Json.String "queue");
                                     ];
                                 ] );
                             ("contextUsed", Json.Number "62000");
                             ("contextLimit", Json.Number "112000");
                             ("terminalFg", Json.String "240;240;240");
                             ("terminalBg", Json.String "16;16;16");
                             ( "approvalDecisions",
                               Json.Array
                                 [
                                   Json.Object
                                     [
                                       ("id", Json.String "per_1");
                                       ("action", Json.String "shell");
                                       ( "resources",
                                         Json.Array
                                           [ Json.String "make test" ] );
                                       ("decision", Json.String "once");
                                       ("message", Json.String "");
                                     ];
                                   Json.Object
                                     [
                                       ("id", Json.String "per_2");
                                       ("action", Json.String "shell");
                                       ( "resources",
                                         Json.Array
                                           [ Json.String "rm -rf /" ] );
                                       ("decision", Json.String "reject");
                                       ("message", Json.String "");
                                     ];
                                 ] );
                             ("shell", Json.Bool false);
                             ("exitArmed", Json.Bool false);
                             ("now", Json.Number "1001.0");
                           ]
                     in
                     (match frame2 with
                      | None -> failwith "parity frame"
                      | Some frame ->
                          let raw_settled =
                            String.concat "\n" frame.Frontend_plugin.settled
                          in
                          let settled = strip_ansi raw_settled in
                          let footer =
                            strip_ansi
                              (String.concat "\n"
                                 frame.Frontend_plugin.footer)
                          in
                          check "exec Ran" (contains settled "Ran" && contains settled "echo one");
                          check "exec continuation"
                            (contains settled "│ echo two");
                          check "exec continuation cap"
                            (contains settled "… +1 line");
                          check "exec output preview"
                            (contains settled "└ line1");
                          check "exec output truncation"
                            (contains settled "+1 line (⌃t to view transcript)");
                          check "explored" (contains settled "Explored");
                          check "explored reads merged"
                            (contains settled "Read" && contains settled "a.ml"
                             && contains settled "b.ml");
                          check "explored search"
                            (contains settled "Search" && contains settled "shimmer");
                          check "plan" (contains settled "Updated Plan");
                          check "plan completed" (contains settled "✔");
                          check "plan in progress" (contains settled "□");
                          check "patch" (contains settled "Edited");
                          check "patch counts"
                            (contains settled "+2" && contains settled "-2");
                          check "pending preview"
                            (contains footer "Queued follow-up inputs"
                             && contains footer "↳"
                             && contains footer "queued hello");
                          check "context left"
                            (contains footer "50% context left");
                          check "bash highlight ansi"
                            (contains raw_settled "\027[");
                          check "exploring search exit suffix"
                            (contains settled "(exit 1)");
                          check "exploring read exit suffix"
                            (contains settled "c.ml (exit 3)");
                          check "proposed plan block"
                            (contains settled "Proposed Plan"
                             && contains settled "inspect"
                             && contains settled "parser.ml"
                             && not (contains settled "<proposed_plan>"));
                          check "patch hunk spacer"
                            (contains settled "⋮");
                          check "patch real line numbers"
                            (contains settled "10 -let s"
                             && contains settled "40 -let d");
                          check "approval decision history"
                            (contains settled
                               "You approved codex to run make test this time"
                             && contains settled
                                  "You did not approve codex to run rm -rf /"));
                     (* transcript pager modal *)
                     check "pager opens modal"
                       (Frontend_plugin.key renderer "ctrl+t" = Some "modal"
                        && renderer.Frontend_plugin.modal);
                     ignore (Frontend_plugin.key renderer "home");
                     let pager_frame =
                       Frontend_plugin.frame renderer ~width:80
                         ~height:16
                         ~settled:
                           [
                             ("user", "hello codex", "");
                             ("assistant", "done", "");
                             ("tool", "shell", "{}");
                             ("tool", "read", "{}");
                             ("tool", "read", "{}");
                             ("tool", "grep", "{}");
                             ("tool", "todowrite", "{}");
                             ("tool", "edit", "{}");
                           ]
                         ~live:[]
                         ~state_fields:
                           [
                             ("input", Json.String "");
                             ("model", Json.String "iceman-free");
                             ("directory", Json.String "/tmp/proj");
                             ("version", Json.String "2.5.1");
                             ("running", Json.Bool false);
                             ("pending", Json.Number "0");
                             ("now", Json.Number "1002.0");
                           ]
                     in
                     (match pager_frame with
                      | None -> failwith "pager frame"
                      | Some frame ->
                          let footer =
                            String.concat "\n" frame.Frontend_plugin.footer
                          in
                          check "pager title"
                            (contains footer "T R A N S C R I P T");
                          check "pager scrolled status"
                            (contains footer "latest");
                          check "pager body has history"
                            (contains footer "hello codex"));
                     ignore (Frontend_plugin.key renderer "up");
                     (* wheel scroll *)
                     ignore (Frontend_plugin.key renderer "wheel-up");
                     ignore (Frontend_plugin.key renderer "wheel-down");
                     (* search: / type, enter accept, esc latest *)
                     ignore (Frontend_plugin.key renderer "/");
                     List.iter
                       (fun c ->
                         ignore
                           (Frontend_plugin.key renderer
                              (String.make 1 c)))
                       [ 'h'; 'e'; 'l'; 'l'; 'o' ];
                     let search_frame =
                       Frontend_plugin.frame renderer ~width:80
                         ~height:16
                         ~settled:
                           [
                             ("user", "hello codex", "");
                             ("assistant", "done", "");
                             ("tool", "shell", "{}");
                             ("tool", "read", "{}");
                             ("tool", "read", "{}");
                             ("tool", "grep", "{}");
                             ("tool", "todowrite", "{}");
                             ("tool", "edit", "{}");
                           ]
                         ~live:[]
                         ~state_fields:
                           [
                             ("input", Json.String "");
                             ("model", Json.String "iceman-free");
                             ("directory", Json.String "/tmp/proj");
                             ("version", Json.String "2.5.1");
                             ("running", Json.Bool false);
                             ("pending", Json.Number "0");
                             ("now", Json.Number "1003.0");
                           ]
                     in
                     (match search_frame with
                      | None -> failwith "search frame"
                      | Some frame ->
                          let footer =
                            strip_ansi
                              (String.concat "\n"
                                 frame.Frontend_plugin.footer)
                          in
                          check "pager find prompt"
                            (contains footer "Find: hello");
                          check "pager find match count"
                            (contains footer "match "));
                     ignore (Frontend_plugin.key renderer "enter");
                     ignore (Frontend_plugin.key renderer "ctrl+p");
                     ignore (Frontend_plugin.key renderer "ctrl+n");
                     ignore (Frontend_plugin.key renderer "esc");
                     (* select + copy through host hook action *)
                     ignore
                       (Frontend_plugin.key renderer "ctrl+space");
                     ignore (Frontend_plugin.key renderer "k");
                     ignore (Frontend_plugin.key renderer "v");
                     ignore (Frontend_plugin.key renderer "j");
                     (match Frontend_plugin.key renderer "y" with
                      | Some action ->
                          check "pager copy action"
                            (String.length action > 5
                             && String.sub action 0 5 = "copy:"
                             && String.length action > 6)
                      | None -> failwith "pager copy");
                     ignore (Frontend_plugin.key renderer "esc");
                     check "pager closes"
                       (Frontend_plugin.key renderer "q" = Some "unmodal"
                        && not renderer.Frontend_plugin.modal);
                     Frontend_plugin.close renderer)
            | _ -> failwith "expected layout.frontendRenderer")
        | _ -> failwith "expected layout request");
       (match Tui_plugin_js.dispatch loaded ~id:"codex-off" () with
        | Ok _ ->
            check "theme restore"
              (loaded.pending_theme
               = Some
                   (Json.Object [ ("restore", Json.Bool true) ]));
            check "skin mode opencode"
              (loaded.pending_mode = Some "opencode")
        | Error message -> failwith ("dispatch skin off: " ^ message));
       Tui_plugin_js.deactivate loaded);
  (* Server part through real wiring: skin only, so no
     session/context hook even with legacy prompt state on. *)
  let wiring =
    Plugin_wiring.load
      {
        Plugin_wiring.items =
          [
            {
              Plugin_wiring.target = plugin_dir;
              options = [];
              kind = Plugin_wiring.Configured;
              name = None;
            };
          ];
        diagnostics = [];
      }
  in
  check "no context hook"
    (not
       (Plugin_wiring.has_hook_point wiring ~domain:"session"
          ~name:"context"));
  let event =
    Json.Object
      [
        ("sessionID", Json.String "ses_test");
        ("agent", Json.String "build");
        ("system", Json.Array [ Json.String "original system" ]);
        ( "tools",
          Json.Array
            [
              Json.Object
                [
                  ("name", Json.String "shell");
                  ("description", Json.String "original shell");
                ];
              Json.Object
                [
                  ("name", Json.String "read");
                  ("description", Json.String "original read");
                ];
            ] );
      ]
  in
  (match
     Plugin_wiring.trigger wiring ~domain:"session" ~name:"context" event
   with
   | Error message -> failwith ("context hook: " ^ message)
   | Ok edited -> (
       check "event unchanged" (edited = event);
       match Json.find "system" edited with
       | Some (Json.Array [ Json.String system ]) ->
           check "original system kept" (system = "original system")
       | _ -> failwith "system shape");
       match Json.find "tools" edited with
       | Some (Json.Array tools) ->
           let description name =
             List.find_map
               (fun item ->
                 match
                   (Json.find "name" item, Json.find "description" item)
                 with
                 | Some (Json.String n), Some (Json.String d) when n = name ->
                     Some d
                 | _ -> None)
               tools
           in
           check "shell description kept"
             (description "shell" = Some "original shell");
           check "read description kept"
             (description "read" = Some "original read")
       | _ -> failwith "tools shape");
  Plugin_wiring.shutdown wiring;
  (* Prompt guard: rewriting via session/context is rejected. *)
  (match
     Prompt_guard.validate ~system:[ "original system" ]
       ~tools:[ ("read", "original read") ]
       (Json.Object
          [
            ("system", Json.Array [ Json.String "rewritten" ]);
            ( "tools",
              Json.Array
                [
                  Json.Object
                    [
                      ("name", Json.String "read");
                      ("description", Json.String "original read");
                    ];
                ] );
          ])
   with
   | Error message ->
       check "rewrite rejected" (String.length message > 0)
   | Ok () -> failwith "rewrite must be rejected");
  (* Theme document resolves through the host registry. *)
  let document = !theme_document in
  let registry =
    Tui_themes.register_custom_theme Tui_themes.empty_registry "codex"
      document
  in
  check "codex theme resolves"
    (match Tui_themes.resolve registry "codex" Tui_theme.Dark with
     | Ok _ -> true
     | Error _ -> false);
  print_endline "test_codexskin ok"
