(* Self-check: composer editing, slash parsing, state
   machine submit/queue/interrupt, approval keys, keymap
   and status tables. Run: dune exec occx/lib/tui/codex_tui_selftest.exe *)

open Codex_tui

let checks = ref 0
let check name cond =
  incr checks;
  if not cond then (
    Printf.eprintf "FAIL: %s\n" name;
    exit 1)

(* PTY harness mode (fix round thirteen): drives the
   interactive session with local callbacks so picker /
   blossom / tooltip frames can be captured against the
   oracle without the root binary link. *)
let pty_harness () =
  let cwd = Sys.getcwd () in
  let home = Sys.getenv_opt "HOME" |> Option.value ~default:"" in
  let cwd_display =
    if home <> "" && String.length cwd >= String.length home
       && String.sub cwd 0 (String.length home) = home
    then
      "~"
      ^ String.sub cwd (String.length home)
          (String.length cwd - String.length home)
    else cwd
  in
  let options =
    { Codex_interactive_session.default_options with
      version = "0.164.0-alpha.9";
      cwd;
      cwd_display;
      model_label = "gpt-mock default";
      file_candidates = [ "README.md" ];
      warnings = [] }
  in
  (* Approval PTY probe state: exact-command session
     cache mirroring the root wiring (ApprovedForSession
     survives across turns, different commands re-ask). *)
  let approval_probe_cache = ref [] in
  let callbacks =
    { (Codex_interactive_session.default_callbacks options) with
      run_turn =
        (fun prompt ctx ->
          (* prompt-sensitive mock mirroring the scan
             mock provider, routed through the root
             supply adapters so PTY frames exercise the
             same wiring the integrator adopts *)
          let contains needle =
            let n = String.length prompt
            and m = String.length needle in
            let rec go i =
              i + m <= n
              && (String.sub prompt i m = needle || go (i + 1))
            in
            go 0
          in
          if contains "ask please" then
            match
              Codex_root_supply.request_user_input_arguments ctx
                ~arguments:
                  {|{"questions":[{"id":"color","header":"Color","question":"Which color do you prefer?","isOther":true,"options":[{"label":"Red","description":"Warm choice"},{"label":"Blue","description":"Cool choice"}]},{"id":"size","header":"Size","question":"What size?","isOther":false,"options":[{"label":"Small","description":""},{"label":"Large","description":""}]}],"isBlocking":true}|}
            with
            | Ok _ ->
                ctx.emit_delta "Got your answer, thanks.";
                Ok ()
            | Error msg -> Error msg
          else if contains "toolwaterfall please" then (
            (* screenshot shape: agent text, exec + patch
               tool cells, then more agent text *)
            ctx.emit_delta "making the games folder";
            Codex_root_supply.on_command ~duration_ms:707 ctx
              "mkdir -p games && seq 1 20"
              (String.concat "\n"
                 (List.init 20 (fun i -> string_of_int (i + 1))))
              (Some 0);
            let feed = Codex_root_supply.create_tool_feed ctx in
            Codex_root_supply.note_tool_call feed ~call_id:"call_w"
              ~namespace:None ~name:"apply_patch"
              ~arguments:
                {|{"input":"*** Begin Patch\n*** Add File: games/index.html\n+<html>game</html>\n*** End Patch"}|}
              ~custom_input:None;
            Codex_root_supply.note_tool_output feed
              ~call_id:"call_w" ~output:"Success";
            ctx.emit_delta "game written";
            Ok ())
          else if contains "agents please" then (
            ctx.emit_delta "delegating to a subagent";
            let feed = Codex_root_supply.create_tool_feed ctx in
            Codex_root_supply.note_tool_call feed ~call_id:"s1"
              ~namespace:(Some "multi_agent_v1")
              ~name:"spawn_agent"
              ~arguments:
                {|{"message":"build the game page","agent_type":"worker"}|}
              ~custom_input:None;
            Codex_root_supply.note_tool_output feed ~call_id:"s1"
              ~output:{|{"agent_id":"agent-1","nickname":"Ada"}|};
            Codex_root_supply.note_tool_call feed ~call_id:"w1"
              ~namespace:(Some "multi_agent_v1")
              ~name:"wait_agent"
              ~arguments:{|{"targets":["agent-1"]}|}
              ~custom_input:None;
            Codex_root_supply.note_tool_output feed ~call_id:"w1"
              ~output:
                {|{"status":{"agent-1":{"completed":"game done"}},"timed_out":false}|};
            ctx.emit_delta "subagent finished";
            Ok ())
          else if contains "longexec please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx "seq 1 20"
              (String.concat "\n"
                 (List.init 20 (fun i -> string_of_int (i + 1))))
              (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "failexec please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx
              "echo out-line; echo err-line >&2; exit 3"
              "out-line\nerr-line" (Some 3);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "emptyexec please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx "true" "" (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "explore please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx "ls -la"
              "total 0\ndrwxr-xr-x 2 user user 4096 . " (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "ansiexec please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx
              "printf '\\027[31mred\\027[0m plain\\ttabbed\\n'"
              "\027[31mred\027[0m plain\ttabbed" (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "longline please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx
              "printf '%s\\n' \
               'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-end'"
              "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-end"
              (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "exec please" then (
            Codex_root_supply.on_command ~duration_ms:707 ctx "echo hello-exec"
              "hello-exec" (Some 0);
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "filechange please" then (
            let feed = Codex_root_supply.create_tool_feed ctx in
            Codex_root_supply.note_tool_call feed ~call_id:"call_1"
              ~namespace:None ~name:"apply_patch"
              ~arguments:
                {|{"input":"*** Begin Patch\n*** Add File: hello.txt\n+hello file\n*** End Patch"}|}
              ~custom_input:None;
            Codex_root_supply.note_tool_output feed
              ~call_id:"call_1" ~output:"Success";
            ctx.emit_delta "Got your answer, thanks.";
            Ok ())
          else if contains "approve-write" then (
            (* Sandbox-escape write probe: the command
               writes outside the workspace, so the turn
               blocks on the approval overlay.  Accept /
               amendment / session write the file; decline
               and cancel must not.  Option 3 caches the
               exact command for later turns. *)
            let dir =
              Sys.getenv_opt "OCCX_APPROVAL_PROBE_DIR"
              |> Option.value ~default:"/tmp"
            in
            let target =
              Filename.concat dir
                (if contains "approve-write-other" then
                   "probe-other.txt"
                 else "probe.txt")
            in
            let cmd = "touch " ^ target in
            let write_file () =
              let oc = open_out target in
              output_string oc "written\n";
              close_out oc
            in
            if List.mem cmd !approval_probe_cache then (
              write_file ();
              ctx.emit_delta "wrote without asking";
              Ok ())
            else
              let module A = Codex_approval in
              match
                ctx.request_approval
                  (A.Exec
                     { thread_id = "pty-probe"; id = "1";
                       command = [ cmd ]; reason = None;
                       available_decisions =
                         [ A.Accept;
                           A.Accept_with_execpolicy_amendment "touch";
                           A.Accept_for_session; A.Decline; A.Cancel ];
                       network_host = None;
                       has_additional_permissions = false })
              with
              | A.Command A.Accept_for_session ->
                  approval_probe_cache :=
                    cmd :: !approval_probe_cache;
                  write_file ();
                  ctx.emit_delta "wrote for session";
                  Ok ()
              | A.Command
                  (A.Accept
                  | A.Accept_with_execpolicy_amendment _) ->
                  write_file ();
                  ctx.emit_delta "wrote once";
                  Ok ()
              | A.Command A.Decline ->
                  ctx.emit_delta "declined, not written";
                  Ok ()
              | _ ->
                  ctx.emit_delta "cancelled, not written";
                  Ok ())
          else (
            ctx.emit_delta "Hello from mock. Second line here.";
            Ok ()));
      run_shell =
        (fun cmd ->
          let tmp = Filename.temp_file "occx-shell" ".out" in
          let code =
            Sys.command
              ("sh -c " ^ Filename.quote cmd ^ " >"
               ^ Filename.quote tmp ^ " 2>&1")
          in
          let ic = open_in_bin tmp in
          let output =
            really_input_string ic (in_channel_length ic)
          in
          close_in ic;
          Sys.remove tmp;
          (output, code)) }
  in
  ignore (Codex_interactive_session.run options callbacks)

let () =
  if Array.exists (fun arg -> arg = "--pty-harness") Sys.argv
  then pty_harness ()
  else (
  (* --- textarea editing sequence --- *)
  let open Codex_textarea in
  let t = of_text "hello world" in
  check "cursor end" (t.cursor = 11);
  let t = move_word_left t in
  check "word left" (t.cursor = 6);
  let t = insert t "big " in
  check "insert" (t.text = "hello big world" && t.cursor = 10);
  let t = delete_backward_word t in
  check "del word back" (t.text = "hello world" && t.cursor = 6);
  let t = yank t in
  check "yank kill buffer" (t.text = "hello big world");
  let t = move_line_start t in
  let t = kill_line_end t in
  check "kill line" (t.text = "" && t.kill_buffer = "hello big world");
  let t = yank t in
  check "yank line" (t.text = "hello big world");
  let t = insert_newline t in
  let t = insert t "second line" in
  check "multiline" (t.text = "hello big world\nsecond line");
  let t = move_up t in
  check "move up col" (t.cursor = 11);
  let t = move_down t in
  check "move down col" (t.cursor = 27);
  let t = undo t in
  check "undo insert" (t.text = "hello big world\n");
  let t = redo t in
  check "redo" (t.text = "hello big world\nsecond line");
  (* ctrl keys via editor keymap *)
  let t = of_text "abc def" in
  let t =
    match Codex_textarea.handle_key t (Codex_key.with_ctrl (Char 'w')) with
    | Some t -> t
    | None -> assert false
  in
  check "ctrl-w" (t.text = "abc ");
  let t =
    match Codex_textarea.handle_key t (Codex_key.with_ctrl (Char 'a')) with
    | Some t -> t
    | None -> assert false
  in
  check "ctrl-a" (t.cursor = 0);

  (* --- composer: paste placeholder + history + submit --- *)
  let c = Codex_composer.create () in
  let big = String.make 1001 'x' in
  let c = Codex_composer.paste c big in
  check "paste placeholder"
    (Codex_composer.text c = "[Pasted Content 1001 chars]");
  (match Codex_composer.submit c with
   | Codex_composer.Result (_, Codex_composer.Submitted s) ->
       check "paste expands" (s = big)
   | _ -> check "paste expands" false);
  let c = Codex_composer.create () in
  let c = { c with editor = Codex_textarea.of_text "first" } in
  let c =
    match Codex_composer.submit c with
    | Codex_composer.Result (c, _) -> c
    | _ -> assert false
  in
  let c = Codex_composer.history_previous c in
  check "history prev" (Codex_composer.text c = "first");
  let c = Codex_composer.history_next c in
  check "history next restores draft" (Codex_composer.text c = "");

  (* --- slash table + parsing --- *)
  check "slash count 68" (List.length Codex_slash.all = 68);
  check "slash built_in linux release 65"
    (List.length (Codex_slash.built_in ()) = 65);
  (match Codex_slash.parse_input "/model gpt-5" with
   | Codex_slash.With_args (c, "gpt-5") ->
       check "slash model" (c.command = "model" && c.supports_inline_args)
   | _ -> check "slash model" false);
  (match Codex_slash.parse_input "/clean" with
   | Codex_slash.Bare c -> check "clean alias" (c.command = "stop")
   | _ -> check "clean alias" false);
  (match Codex_slash.parse_input "/pet" with
   | Codex_slash.Bare c -> check "pet alias" (c.command = "pets")
   | _ -> check "pet alias" false);
  (match Codex_slash.parse_input "/compact" with
   | Codex_slash.Bare c ->
       check "compact queues"
         (c.during_task = Codex_slash.Queue
          && Codex_slash.available_during_task c)
   | _ -> check "compact queues" false);
  (match Codex_slash.parse_input "/cd /tmp" with
   | Codex_slash.With_args (c, "/tmp") ->
       check "cd disabled during task"
         (c.during_task = Codex_slash.Disable)
   | _ -> check "cd disabled during task" false);
  check "unknown slash"
    (Codex_slash.parse_input "/nope" = Codex_slash.Unknown "nope");
  check "not command"
    (Codex_slash.parse_input "hello" = Codex_slash.Not_a_command);

  (* --- keymap defaults --- *)
  check "keymap rows" (List.length Codex_keymap.defaults >= 180);
  check "composer submit enter"
    (Codex_keymap.is_bound "composer" "submit" "plain" "Enter");
  check "composer queue tab"
    (Codex_keymap.is_bound "composer" "queue" "plain" "Tab");
  check "chat interrupt esc"
    (Codex_keymap.is_bound "chat" "interrupt_turn" "plain" "Esc");
  check "approval approve y"
    (Codex_keymap.is_bound "approval" "approve" "plain" "y");
  check "editor kill ctrl-k"
    (Codex_keymap.is_bound "editor" "kill_line_end" "ctrl" "k");
  check "app transcript ctrl-t"
    (Codex_keymap.is_bound "app" "open_transcript" "ctrl" "t");

  (* --- status items --- *)
  check "status items 33" (List.length Codex_status_items.all = 33);
  check "status default resolves"
    (List.for_all
       (fun id -> Codex_status_items.of_id id <> None)
       Codex_status_items.default_ids);
  check "status alias"
    (match Codex_status_items.of_id "model-name" with
     | Some i -> i.id = "model"
     | None -> false);

  (* --- chatwidget submit / queue / interrupt --- *)
  let w = Codex_chatwidget.create () in
  let w, eff =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Submitted "do it")
  in
  check "submit starts turn"
    (w.turn = Codex_chatwidget.Running
     && eff = [ Codex_chatwidget.Start_turn "do it" ]);
  let w = Codex_chatwidget.on_agent_delta w "work" in
  let w = Codex_chatwidget.on_agent_delta w "ing" in
  check "streaming tail"
    (match w.transcript.streaming with
     | Some (Codex_history_cell.Agent_streaming_tail { text }) ->
         text = "working"
     | _ -> false);
  let w, eff =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Queued ("next", Codex_composer.Plain))
  in
  check "queued while running"
    (List.length w.input_queue = 1
     && (match eff with [ Codex_chatwidget.Queue_message _ ] -> true | _ -> false));
  let w, eff = Codex_chatwidget.on_turn_complete w in
  check "complete drains queue"
    (w.turn = Codex_chatwidget.Running
     && eff = [ Codex_chatwidget.Start_turn "next" ]);
  let w, eff = Codex_chatwidget.request_interrupt w in
  check "interrupt"
    (w.turn = Codex_chatwidget.Interrupting
     && eff = [ Codex_chatwidget.Interrupt_turn ]);
  let w, _ = Codex_chatwidget.on_turn_interrupted w in
  check "interrupted idle + notice"
    (w.turn = Codex_chatwidget.Idle
     && List.exists
          (function
            | Codex_history_cell.Interruption_notice _ -> true | _ -> false)
          w.transcript.committed);
  (* slash during task: Disable rejected, Queue enqueued *)
  let w, _ =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Submitted "again")
  in
  let cd = Option.get (Codex_slash.of_string "cd") in
  let w', eff =
    Codex_chatwidget.handle_input_result w (Codex_composer.Command cd)
  in
  check "cd rejected while running" (eff = [ Codex_chatwidget.Redraw ]
                                     && w'.input_queue = w.input_queue);
  let compact = Option.get (Codex_slash.of_string "compact") in
  let w, _ =
    Codex_chatwidget.handle_input_result w (Codex_composer.Command compact)
  in
  check "compact queued while running" (List.length w.input_queue = 1);
  (* ctrl-c double press quit when idle+empty *)
  let w = Codex_chatwidget.create () in
  let _, eff = Codex_chatwidget.handle_ctrl_c w in
  check "ctrl-c empty quits" (eff = [ Codex_chatwidget.Quit ]);
  let _, eff = Codex_chatwidget.handle_ctrl_c w in
  check "ctrl-c again quits" (eff = [ Codex_chatwidget.Quit ]);

  (* --- approval overlay --- *)
  let req =
    Codex_approval.Exec
      {
        thread_id = "t1";
        id = "1";
        command = [ "rm"; "-rf"; "x" ];
        reason = None;
        available_decisions =
          [ Codex_approval.Accept; Codex_approval.Accept_for_session;
            Codex_approval.Decline; Codex_approval.Cancel ];
        network_host = None;
        has_additional_permissions = false;
      }
  in
  let a = Codex_approval.enqueue Codex_approval.empty req in
  check "approval labels"
    (List.map (fun o -> o.Codex_approval.label)
       (Codex_approval.options_for req)
     = [ "Yes, proceed";
         "Yes, and don't ask again for this command in this session";
         "No, continue without running it";
         "No, and tell Codex what to do differently" ]);
  (match
     Codex_approval.handle_key a (Codex_key.plain (Char 'y'))
   with
   | Codex_approval.Decided (_, Codex_approval.Command Codex_approval.Accept, a') ->
       check "approve y" (not (Codex_approval.is_active a'))
   | _ -> check "approve y" false);
  (match
     Codex_approval.handle_key a (Codex_key.plain Codex_key.Esc)
   with
   | Codex_approval.Decided (_, Codex_approval.Command Codex_approval.Cancel, _) ->
       check "esc cancels" true
   | _ -> check "esc cancels" false);


  (* --- second pass: style/text --- *)
  check "is_light" (Codex_style.is_light (255,255,255)
                    && not (Codex_style.is_light (0,0,0)));
  check "blend" (Codex_style.blend (255,0,0) (0,0,255) 0.5 = (127,0,127));
  check "perceptual self" (Codex_style.perceptual_distance (10,20,30) (10,20,30) = 0.0);
  check "accent const" (Codex_style.ui_accent = (99,168,248));
  check "status attention light"
    ((Codex_style.status_style_for Codex_style.Attention
        ~terminal_bg:(Some (255,255,255)) ~color_level:Codex_style.True_color).fg
     = Some Codex_style.Reset);
  check "ansi sgr" (Codex_style.render_span_ansi
      (Codex_style.span ~style:(Codex_style.bold Codex_style.default_style) "x")
    = "\x1b[1mx\x1b[0m");
  check "downgrade 256" (Codex_style.downgrade Codex_style.Ansi256
      (Codex_style.Rgb (255,0,0)) = Codex_style.Indexed 196);
  check "width cjk" (Codex_text.display_width "a\xe4\xb8\xad" = 3);
  check "truncate" (Codex_text.display_width
      (Codex_text.truncate_to_width "hello world" 5) = 5);
  check "wrap" (Codex_text.wrap_line (Codex_text.wrap_options 5) "aa bb cc"
                = [ "aa bb"; "cc" ]);
  check "wrap indent" (Codex_text.wrap_line
      { (Codex_text.wrap_options 6) with initial_indent = "> ";
        subsequent_indent = "  " } "aa bb cc" = [ "> aa"; "  bb"; "  cc" ]);
  check "tokens compact" (Codex_text.format_tokens_compact 12300 = "12.3k");
  check "commas" (Codex_text.format_with_commas 1234567 = "1,234,567");
  check "elapsed" (Codex_text.format_elapsed 125 = "2m 05s");
  check "ctx remaining" (Codex_text.percent_context_remaining
      { Codex_text.zero_usage with total_tokens = 12000 }
      ~context_window:112000 = 100);

  (* --- markdown / diff --- *)
  let md = Codex_markdown.render_plain ~width:40
      "# Hi\n\nSome **bold** and `code`.\n\n- one\n- two\n" in
  check "md heading" (List.hd md = "# Hi");
  check "md inline plain" (Codex_markdown.inline_plain "a **b** [x](http://y)"
                           = "a b x (http://y)");
  let tbl = Codex_markdown.render_plain ~width:60
      "| A | B |\n|---|---|\n| 1 | 22 |\n" in
  check "md table rows" (List.length tbl >= 3);
  let diff = "diff --git a/f b/f\n--- a/f\n+++ b/f\n@@ -1,2 +1,2 @@\n ctx\n-old\n+new\n" in
  check "diff counts" (Codex_diff.add_remove_counts diff = (1,1));
  check "diff parse" (match Codex_diff.parse diff with
    | [ f ] -> f.new_path = "f" && List.length f.lines = 4 | _ -> false);
  check "diff summary" (Codex_diff.summary_text
      (Codex_diff.summarize (Codex_diff.parse diff))
    = "1 file changed, +1 -1");
  check "line number width" (Codex_diff.line_number_width 100 = 3);

  (* --- picker / mentions --- *)
  let pk = Codex_picker.create
      (List.map Codex_picker.item [ "model"; "memories"; "theme" ]) in
  let pk = Codex_picker.set_query pk "mem" in
  check "picker fuzzy" (match Codex_picker.selected_item pk with
    | Some it -> it.name = "memories" | None -> false);
  check "picker max rows" (Codex_picker.max_popup_rows = 8);
  check "mention slash" (match Codex_mentions.detect ~text:"/mod" ~cursor:4 with
    | Some t -> t.kind = Codex_mentions.Slash_popup && t.query = "mod"
    | None -> false);
  check "mention file" (match Codex_mentions.detect ~text:"see @src/ma" ~cursor:11 with
    | Some t -> t.kind = Codex_mentions.File_popup | None -> false);
  check "mention none midword"
    (Codex_mentions.detect ~text:"a@b" ~cursor:3 = None);
  check "slash entries" (List.exists
      (fun (c : Codex_slash.command) -> c.command = "model")
      (Codex_mentions.slash_entries "mod"));

  (* --- slash dispatch: all 68 classify + gating --- *)
  check "slash 68" (List.length Codex_slash.all = 68);
  check "slash dispatch 68" (List.length Codex_slash_dispatch.all_actions = 68);
  let model_cmd = Option.get (Codex_slash.of_string "model") in
  check "dispatch model picker"
    (Codex_slash_dispatch.decide Codex_slash_dispatch.default_context model_cmd
     = Codex_slash_dispatch.Dispatch (Codex_slash_dispatch.Open_picker "model"));
  let cd_cmd = Option.get (Codex_slash.of_string "cd") in
  check "dispatch cd disabled running"
    (match Codex_slash_dispatch.decide
             { Codex_slash_dispatch.default_context with task_running = true }
             cd_cmd with
     | Codex_slash_dispatch.Rejected _ -> true | _ -> false);
  let compact_cmd = Option.get (Codex_slash.of_string "compact") in
  check "dispatch compact queues"
    (match Codex_slash_dispatch.decide
             { Codex_slash_dispatch.default_context with task_running = true }
             compact_cmd with
     | Codex_slash_dispatch.Queue_until_idle _ -> true | _ -> false);

  (* --- approval render / hybrid --- *)
  let a2 = Codex_approval.enqueue Codex_approval.empty req in
  let lines = Codex_approval_render.render_lines a2 in
  check "approval header"
    (List.hd lines = "  Would you like to run the following command?");
  check "approval option key" (List.exists
      (fun l -> l = "\xe2\x80\xba 1. Yes, proceed (y)") lines);
  check "hybrid choices" (List.map fst (Codex_approval_render.hybrid_options req)
                          = [ Codex_approval_render.Once;
                              Codex_approval_render.Always;
                              Codex_approval_render.Reject ]);

  (* --- statusline / title / theme / key hint --- *)
  let ctx = { Codex_statusline.empty_context with
              model = Some "gpt-5"; reasoning_effort = Some "high";
              current_dir = Some "~/proj"; thread_name = Some "t" } in
  check "statusline default"
    (Codex_statusline.render ctx Codex_statusline.default_items
     = "gpt-5 high \xc2\xb7 ~/proj \xc2\xb7 t");
  check "title items 25" (List.length Codex_statusline.title_items = 25);
  check "title sanitize"
    (Codex_statusline.sanitize_title "a\x07  b" = "a b");
  check "themes 32" (List.length Codex_theme.embedded_theme_names = 32);
  check "theme adaptive light"
    (Codex_theme.adaptive_default_theme_name ~terminal_bg:(Some (255,255,255))
     = "catppuccin-latte");
  check "key hint ctrl" (Codex_key_hint.display_label
      (Codex_key.with_ctrl (Char 't')) = "^t");
  check "transcript hint" (Codex_key_hint.transcript_hint
                            = "^t to view transcript");

  (* --- terminal / notify / clipboard --- *)
  check "osc9" (Codex_terminal.osc9_sequence "hi" = "\x1b]9;hi\x07");
  check "tmux wrap" (Codex_terminal.wrap_tmux "\x1b]9;hi\x07"
                     = "\x1bPtmux;\x1b\x1b]9;hi\x07\x1b\\");
  check "osc52" (match Codex_terminal.osc52_copy "hi" with
    | Codex_terminal.Copied_osc52 s -> s = "\x1b]52;c;aGk=\x07"
    | _ -> false);
  check "frame limiter"
    (Codex_terminal.should_draw Codex_terminal.limiter ~now_ms:0
     && not (Codex_terminal.should_draw
               (Codex_terminal.mark_drawn Codex_terminal.limiter ~now_ms:100)
               ~now_ms:104));

  (* --- paste burst / vim / streaming / exec cell --- *)
  let pb, d1 = Codex_paste_burst.on_plain_char Codex_paste_burst.empty
      ~now_ms:0 'a' in
  check "paste hold first" (d1 = Codex_paste_burst.Hold_first_char);
  let pb, d2 = Codex_paste_burst.on_plain_char pb ~now_ms:4 'b' in
  check "paste begin buffer" (d2 = Codex_paste_burst.Begin_buffer_from_pending);
  let pb = Codex_paste_burst.append_char_to_buffer pb ~now_ms:4 'b' in
  let _, flushed = Codex_paste_burst.flush_if_due pb ~now_ms:200 in
  check "paste flush" (flushed = Codex_paste_burst.Paste "ab");
  let vim = Codex_vim.create (Codex_textarea.of_text "hello world") in
  let vim = { vim with editor = { vim.editor with cursor = 0 } } in
  let vim = Codex_vim.handle_key vim (Codex_key.plain (Char 'w')) in
  check "vim w" (vim.editor.cursor = 6);
  let vim = Codex_vim.handle_key vim (Codex_key.plain (Char 'd')) in
  let vim = Codex_vim.handle_key vim (Codex_key.plain (Char 'd')) in
  check "vim dd" (vim.editor.text = "");
  let st, committed = Codex_streaming.feed Codex_streaming.empty
      "line one\nline tw" in
  check "streaming commit" (committed = [ "line one" ]);
  let st, committed2 = Codex_streaming.feed st "o\n| a |\n" in
  check "streaming table holdback" (committed2 = [ "line two" ]
                                    && Codex_streaming.live_tail st = "| a |\n");
  check "exec truncate" (List.length
      (Codex_exec_cell.truncate_output ~max_lines:5
         "1\n2\n3\n4\n5\n6\n7") = 5);

  (* --- surfaces / inventory / app events --- *)
  let ob = Codex_onboarding_resume_pager.onboarding_create
      [ Codex_onboarding_resume_pager.Welcome; Codex_onboarding_resume_pager.Auth;
        Codex_onboarding_resume_pager.Trust_directory ] in
  let ob = Codex_onboarding_resume_pager.onboarding_advance ob in
  check "onboarding advance" (ob.current = Codex_onboarding_resume_pager.Auth);
  check "resume page size" (Codex_onboarding_resume_pager.resume_page_size = 25);
  let pager = Codex_onboarding_resume_pager.pager_create
      Codex_onboarding_resume_pager.Transcript_overlay ~height:13
      (List.init 30 (fun i -> string_of_int i)) in
  check "pager bottom"
    ((Codex_onboarding_resume_pager.pager_jump_bottom pager).scroll = 20);
  check "app events" (Codex_app_event.variant_count = 391
                      && Codex_app_event.is_variant "OpenDiff");
  check "inventory total" (Codex_inventory.total = 1529);
  check "inventory split"
    (Codex_inventory.surface_count + Codex_inventory.stub_count
     + Codex_inventory.test_count = Codex_inventory.total);
  check "history render"
    (Codex_history_render.render_plain
       (Codex_history_cell.User { message = "hi"; image_count = 0 })
     = [ "\xe2\x80\xba hi" ]);

  (* --- fix round one: interactive loop wiring --- *)
  (* shell submit is Run_shell, never a model turn *)
  let chat = Codex_chatwidget.create () in
  let _chat, effects =
    Codex_chatwidget.handle_input_result chat
      (Codex_composer.Submitted "!echo hi")
  in
  check "shell submit effect"
    (effects = [ Codex_chatwidget.Run_shell "echo hi" ]);
  (* queued shell drains as shell on turn complete *)
  let chat =
    { (Codex_chatwidget.create ()) with
      turn = Codex_chatwidget.Running;
      input_queue =
        [ { Codex_chatwidget.text = "ls";
            action = Codex_composer.Run_shell } ] }
  in
  let _chat, effects = Codex_chatwidget.on_turn_complete chat in
  check "queued shell drains as shell"
    (effects = [ Codex_chatwidget.Run_shell "ls" ]);
  (* footer mode follows the draft *)
  let chat = Codex_chatwidget.create () in
  let chat, _ =
    Codex_chatwidget.handle_key chat (Codex_key.plain (Char 'x'))
  in
  check "footer has draft"
    (chat.footer_mode = Codex_status.Composer_has_draft);
  let chat, _ =
    Codex_chatwidget.handle_key chat (Codex_key.plain Backspace)
  in
  check "footer empty again"
    (chat.footer_mode = Codex_status.Composer_empty);
  (* OSC colour reply is skipped whole, not Alt+']' *)
  (match Codex_terminal.parse_input "\x1b]11;rgb:0000/0000/0000\x07x" with
   | Some (Codex_terminal.Unknown _, consumed) ->
       check "osc reply skipped" (consumed = 24)
   | _ -> check "osc reply skipped" false);
  (* kitty release events are dropped *)
  (match Codex_terminal.parse_input "\x1b[97;5:3u" with
   | Some (Codex_terminal.Unknown _, _) ->
       check "kitty release dropped" true
   | _ -> check "kitty release dropped" false);
  (* SGR mouse decode + wheel *)
  (match Codex_terminal.decode_mouse "\x1b[<65;10;5M" with
   | Some m ->
       check "mouse wheel down"
         (Codex_terminal.mouse_wheel_delta m = 1 && m.column = 10)
   | None -> check "mouse wheel down" false);
  (* slash popup description column is dynamic *)
  let composer =
    { (Codex_composer.create ()) with
      slash_visible =
        Some
          [ "model"; "presets"; "ide"; "permissions"; "keymap";
            "vim"; "experimental"; "approve" ] }
  in
  let composer, _ =
    Codex_composer.handle_key composer (Codex_key.plain (Char '/'))
  in
  let lines = Codex_composer.popup_lines ~width:80 composer in
  check "slash popup rows" (List.length lines >= 8);
  check "slash popup enum order"
    (match lines with
     | first :: _ ->
         String.length first > 9
         && String.sub first 4 6 = "/model"
     | [] -> false);
  check "slash popup desc column"
    (match lines with
     | first :: _ ->
         (* marker(2) + longest visible label(13) + gap(2)
            puts the description at display column 17 *)
         let idx =
           let rec go i =
             if i + 6 > String.length first then -1
             else if String.sub first i 6 = "choose" then i
             else go (i + 1)
           in
           go 0
         in
         idx > 0
         && Codex_text.display_width (String.sub first 0 idx) = 17
     | [] -> false);
  (* full-screen frame: header top, composer/status/hints
     anchored to the bottom rows *)
  let app = Codex_app.create ~width:80 ~height:24 in
  let screen =
    Codex_render.screen_of_app ~width:80 ~height:24
      ~version:"0.164.0-alpha.9" ~cwd_display:"~/work"
      ~model_label:"gpt-mock default" app
  in
  check "screen height" (List.length screen.screen_lines = 24);
  check "screen header"
    (List.nth screen.screen_lines 1
     = "  >_ OpenAI Codex (v0.164.0-alpha.9)");
  check "screen composer row"
    (List.nth screen.screen_lines 20
     = "\xe2\x80\xba Ask Codex to do anything");
  check "screen status row"
    (List.nth screen.screen_lines 22
     = "  gpt-mock default \xc2\xb7 ~/work");
  check "screen hint row"
    (List.nth screen.screen_lines 23 = "  ? for shortcuts");
  check "screen cursor" (screen.screen_cursor_row = 20);
  (* approval overlay oracle shape *)
  let approval =
    Codex_approval.enqueue Codex_approval.empty
      (Codex_approval.Exec
         { thread_id = "t";
           id = "1";
           command = [ "touch"; "/tmp/x" ];
           reason = Some "scan approval surface";
           available_decisions =
             [ Codex_approval.Accept;
               Codex_approval.Accept_with_execpolicy_amendment "touch";
               Codex_approval.Cancel ];
           network_host = None;
           has_additional_permissions = false })
  in
  let lines = Codex_approval_render.render_lines ~width:80 approval in
  check "approval header"
    (List.hd lines = "  Would you like to run the following command?");
  check "approval environment"
    (List.mem "  Environment: local" lines);
  check "approval hint"
    (List.mem "  Press enter to confirm or esc to cancel" lines);

  (* --- approval overlay negative probes (sandbox scan):
     five-option semantics/keys, queue discipline, MCP
     esc contract, narrow-terminal wrap + height
     clipping, input isolation, spinner-free frame --- *)
  let module A = Codex_approval in
  let five_req =
    A.Exec
      { thread_id = "t"; id = "1";
        command = [ "touch /outside/probe.txt" ];
        reason = None;
        available_decisions =
          [ A.Accept;
            A.Accept_with_execpolicy_amendment "touch";
            A.Accept_for_session; A.Decline; A.Cancel ];
        network_host = None; has_additional_permissions = false }
  in
  let five = A.enqueue A.empty five_req in
  let decided key state =
    match A.handle_key state key with
    | A.Decided (_, decision, next) -> Some (decision, next)
    | _ -> None
  in
  let plain c = Codex_key.plain (Codex_key.Char c) in
  check "probe five option rows"
    (let lines = Codex_approval_render.render_lines ~width:80 five in
     List.mem "\xe2\x80\xba 1. Yes, proceed (y)" lines
     && List.mem
          "  2. Yes, and don't ask again for commands that start with `touch` (p)"
          lines
     && List.mem
          "  3. Yes, and don't ask again for this command in this session (a)"
          lines
     && List.mem "  4. No, continue without running it (d)" lines
     && List.mem
          "  5. No, and tell Codex what to do differently (esc)" lines);
  check "probe key y once"
    (decided (plain 'y') five
     = Some (A.Command A.Accept, { five with A.current = None;
                                        done_ = true }));
  check "probe key p amendment"
    (match decided (plain 'p') five with
     | Some (A.Command (A.Accept_with_execpolicy_amendment "touch"), _) ->
         true
     | _ -> false);
  check "probe key a session"
    (match decided (plain 'a') five with
     | Some (A.Command A.Accept_for_session, _) -> true
     | _ -> false);
  check "probe key d decline not cancel"
    (match decided (plain 'd') five with
     | Some (A.Command A.Decline, _) -> true
     | _ -> false);
  check "probe key n cancel option"
    (match decided (plain 'n') five with
     | Some (A.Command A.Cancel, _) -> true
     | _ -> false);
  check "probe digit 3 session"
    (match decided (plain '3') five with
     | Some (A.Command A.Accept_for_session, _) -> true
     | _ -> false);
  check "probe digit 9 ignored"
    (match A.handle_key five (plain '9') with
     | A.Ignored _ -> true
     | _ -> false);
  check "probe nav wraps down"
    (match
       A.handle_key { five with A.selected = 4 }
         (Codex_key.plain Codex_key.Down)
     with
     | A.Moved t -> t.A.selected = 0
     | _ -> false);
  check "probe nav wraps up"
    (match A.handle_key five (Codex_key.plain Codex_key.Up) with
     | A.Moved t -> t.A.selected = 4
     | _ -> false);
  check "probe enter accepts selection"
    (match
       decided (Codex_key.plain Codex_key.Enter)
         { five with A.selected = 3 }
     with
     | Some (A.Command A.Decline, _) -> true
     | _ -> false);
  check "probe input isolation ignored keys"
    (List.for_all
       (fun key ->
         match A.handle_key five key with
         | A.Ignored t -> t.A.selected = 0 && A.is_active t
         | _ -> false)
       [ plain 'x'; plain 'o';
         Codex_key.plain Codex_key.Tab;
         Codex_key.plain Codex_key.Backspace;
         Codex_key.with_ctrl (Codex_key.Char 'a');
         Codex_key.with_ctrl (Codex_key.Char 'z') ]);
  (* esc / ctrl-c / ctrl-d cancel_current: queue cleared,
     even when no Cancel option is offered *)
  let queued =
    five |> fun t -> A.enqueue t five_req |> fun t -> A.enqueue t five_req
  in
  check "probe esc clears queue"
    (match decided (Codex_key.plain Codex_key.Esc) queued with
     | Some (A.Command A.Cancel, next) ->
         next.A.current = None && next.A.queue = [] && next.A.done_
     | _ -> false);
  check "probe ctrl-c clears queue"
    (match
       decided (Codex_key.with_ctrl (Codex_key.Char 'c')) queued
     with
     | Some (A.Command A.Cancel, next) -> next.A.queue = []
     | _ -> false);
  check "probe ctrl-d eof cancels"
    (match
       decided (Codex_key.with_ctrl (Codex_key.Char 'd')) queued
     with
     | Some (A.Command A.Cancel, next) -> next.A.queue = []
     | _ -> false);
  check "probe esc without cancel option still cancels"
    (let req =
       A.Exec
         { thread_id = "t"; id = "2"; command = [ "echo hi" ];
           reason = None;
           available_decisions = [ A.Accept; A.Decline ];
           network_host = None; has_additional_permissions = false }
     in
     match
       decided (Codex_key.plain Codex_key.Esc) (A.enqueue A.empty req)
     with
     | Some (A.Command A.Cancel, _) -> true
     | _ -> false);
  (* selecting an option advances to the back of the queue *)
  check "probe selection advances pop-back"
    (let req2 =
       A.Exec
         { thread_id = "t"; id = "second"; command = [ "echo second" ];
           reason = None; available_decisions = [ A.Accept; A.Cancel ];
           network_host = None; has_additional_permissions = false }
     in
     let req3 =
       A.Exec
         { thread_id = "t"; id = "third"; command = [ "echo third" ];
           reason = None; available_decisions = [ A.Accept; A.Cancel ];
           network_host = None; has_additional_permissions = false }
     in
     let state =
       A.enqueue (A.enqueue (A.enqueue A.empty five_req) req2) req3
     in
     match decided (plain 'y') state with
     | Some (_, next) -> next.A.current = Some req3
     | None -> false);
  (* permissions esc denies only current, queue advances *)
  check "probe permissions esc denies and advances"
    (let perm =
       A.Permissions_req
         { thread_id = "t"; request_id = "r"; reason = Some "need" }
     in
     let state = A.enqueue (A.enqueue A.empty perm) five_req in
     match decided (Codex_key.plain Codex_key.Esc) state with
     | Some (A.Permissions A.Deny_permissions, next) ->
         next.A.current = Some five_req
     | _ -> false);
  (* MCP elicitation: required fields drop Accept, esc is
     Cancel (never Decline), n declines, c cancels *)
  let mcp_req required =
    A.Mcp_elicitation_req
      { thread_id = "t"; server_name = "test-server";
        request_id = "r"; message = "Need more information";
        has_required_fields = required }
  in
  check "probe mcp required options"
    (List.map (fun o -> o.A.label) (A.options_for (mcp_req true))
     = [ "Decline and continue"; "Cancel this request" ]);
  check "probe mcp esc cancels not declines"
    (match
       decided (Codex_key.plain Codex_key.Esc)
         (A.enqueue A.empty (mcp_req true))
     with
     | Some (A.Mcp_elicitation `Cancel, _) -> true
     | _ -> false);
  check "probe mcp n declines"
    (match decided (plain 'n') (A.enqueue A.empty (mcp_req true)) with
     | Some (A.Mcp_elicitation `Decline, _) -> true
     | _ -> false);
  check "probe mcp required y ignored"
    (match A.handle_key (A.enqueue A.empty (mcp_req true)) (plain 'y') with
     | A.Ignored _ -> true
     | _ -> false);
  check "probe mcp header"
    (let lines =
       Codex_approval_render.render_lines ~width:80
         (A.enqueue A.empty (mcp_req true))
     in
     List.hd lines
     = "  Codex cannot display this form from test-server."
     && List.mem "  Server: test-server" lines
     && List.mem "\xe2\x80\xba 1. Decline and continue (n)" lines
     && List.mem "  2. Cancel this request (esc)" lines);
  (* network + patch headers *)
  check "probe network header no command"
    (let req =
       A.Exec
         { thread_id = "t"; id = "n"; command = [ "curl example.com" ];
           reason = Some "network request blocked";
           available_decisions =
             [ A.Accept; A.Accept_for_session; A.Cancel ];
           network_host = Some "example.com";
           has_additional_permissions = false }
     in
     let lines =
       Codex_approval_render.render_lines ~width:100
         (A.enqueue A.empty req)
     in
     List.hd lines
     = "  Do you want to approve network access to \"example.com\"?"
     && not (List.exists (fun l -> String.length l > 4
                                   && String.sub l 0 4 = "  $ ") lines));
  check "probe patch description destination"
    (let req =
       A.Apply_patch
         { thread_id = "t"; id = "p";
           reason = Some "The model wants to apply changes";
           changed_files = [ "README.md" ] }
     in
     let lines =
       Codex_approval_render.render_lines ~width:80
         (A.enqueue A.empty req)
     in
     List.mem "  Description: The model wants to apply changes" lines
     && List.mem "  Destination: README.md" lines);
  (* narrow terminal: everything wraps, nothing exceeds
     the width, hint and options stay readable *)
  check "probe narrow 40 wraps"
    (let lines = Codex_approval_render.render_lines ~width:40 five in
     List.for_all
       (fun l -> Codex_text.display_width l <= 40)
       lines
     && List.mem "  Would you like to run the following" lines
     && List.mem "  command?" lines
     && List.mem "  Press enter to confirm or esc to" lines
     && List.mem "  cancel" lines);
  (* short pane: header clips behind an elision row,
     options + hint survive *)
  check "probe fitted clipping"
    (let req =
       A.Exec
         { thread_id = "t"; id = "c";
           command = [ "printf destructive_suffix" ];
           reason =
             Some
               (String.concat ""
                  (List.init 20 (fun _ ->
                       "A reason requiring review.\n")));
           available_decisions = [ A.Accept; A.Cancel ];
           network_host = None; has_additional_permissions = false }
     in
     let lines =
       Codex_approval_render.render_lines_fitted ~width:40
         ~max_height:10 (A.enqueue A.empty req)
     in
     List.length lines <= 10
     && List.exists
          (fun l ->
            String.length l > 4 && String.sub l 0 4 = "  [\xe2")
          lines
     && List.mem "\xe2\x80\xba 1. Yes, proceed (y)" lines
     && List.mem "  cancel" lines
     && not
          (List.exists
             (fun l ->
               let needle = "destructive_suffix" in
               let n = String.length l and m = String.length needle in
               let rec go i =
                 i + m <= n && (String.sub l i m = needle || go (i + 1))
               in
               go 0)
             lines));
  (* frame: approval replaces composer + Working status *)
  check "probe frame no working no composer"
    (let app =
       { app with
         Codex_app.chat = { app.Codex_app.chat with
                            Codex_chatwidget.approval = five } }
     in
     let screen =
       Codex_render.screen_of_app ~width:80 ~height:24
         ~version:"0.164.0-alpha.9" ~cwd_display:"~/work"
         ~model_label:"gpt-mock default"
         ~above_composer:[ "\xe2\x80\xa2 Working (3s)"; ""; "" ]
         app
     in
     List.for_all
       (fun l ->
         not
           (let needle = "Working" in
            let n = String.length l and m = String.length needle in
            let rec go i =
              i + m <= n && (String.sub l i m = needle || go (i + 1))
            in
            go 0))
       screen.screen_lines
     && List.mem "\xe2\x80\xba 1. Yes, proceed (y)"
          screen.screen_lines
     && screen.screen_cursor_row < 24);
  (* local slash outcomes *)
  let options = Codex_interactive_session.default_options in
  let quit_cmd =
    List.find
      (fun (c : Codex_slash.command) -> c.command = "quit")
      Codex_slash.all
  in
  check "local slash quit"
    (Codex_interactive_session.local_slash_outcome options quit_cmd ""
     = Codex_interactive_session.Slash_quit);
  (* onboarding welcome lines *)
  let lines = Codex_interactive_session.sign_in_lines 0 in
  check "onboarding welcome"
    (List.hd lines
     = "  Welcome to Codex, OpenAI's command-line coding agent");

  (* fix round two: slash prefix match + centre path +
     user-shell cell + shortcut layout *)
  check "slash prefix only"
    (List.map (fun (c : Codex_slash.command) -> c.command)
       (Codex_mentions.slash_entries "mo")
     = [ "model" ]);
  check "centre truncate path 20"
    (Codex_text.center_truncate_path "~/workspace/occx/tui/workdir" 15
     = "~/\xe2\x80\xa6/tui/workdir");
  check "user shell cell"
    (Codex_history_render.render_plain
       (Codex_history_cell.User_shell
          { command = "echo hi"; output = "hi\n";
            status = Codex_history_cell.Completed 0;
            duration_ms = None })
     = [ "\xe2\x80\xa2 You ran echo hi"; "  \xe2\x94\x94 hi" ]);
  check "shortcut overlay upstream head"
    (List.hd (Codex_status.shortcut_overlay_lines ~width:100)
     = "  Keyboard shortcuts  \xc2\xb7  Tab: Keyboard");
  check "worked line shape"
    (String.length (Codex_interactive_session.worked_line 0.1) > 20);

  (* fix round three: SGR styling (oracle esc frames) *)
  let contains hay needle =
    let n = String.length hay and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    m = 0 || go 0
  in
  check "styled header accent"
    (contains (List.nth screen.screen_styled_lines 1) "38;5;75");
  check "styled header bold title"
    (contains (List.nth screen.screen_styled_lines 1) "[1m");
  check "styled cwd dim"
    (contains (List.nth screen.screen_styled_lines 2) "[2m");
  check "styled placeholder dim"
    (contains (List.nth screen.screen_styled_lines 20) "[2m");
  check "styled status theme colors"
    (contains (List.nth screen.screen_styled_lines 22) "38;5;74"
     && contains (List.nth screen.screen_styled_lines 22) "38;5;150");
  check "styled hint key bold"
    (contains (List.nth screen.screen_styled_lines 23) "[1m");
  check "styled paint carries sgr"
    (contains (Codex_render.paint_screen screen) "38;5;75");
  check "popup selected reverse"
    (contains
       (snd
          (Codex_render.popup_styled_line
             "\xe2\x80\xba /model  choose")
        |> Codex_style.render_line_ansi)
       "7");
  check "exec ran header"
    (Codex_history_render.render_plain
       (Codex_history_cell.Exec
          { command = "touch x"; output = "";
            status = Codex_history_cell.Completed 0;
            duration_ms = None })
     = [ "\xe2\x80\xa2 Ran touch x";
         "  \xe2\x94\x94 (no output)" ]);
  check "exec exploration grouping labels"
    (Codex_exec_cell.parsed_label "ls -la" = Some ("List", "ls -la")
     && Codex_exec_cell.parsed_label "cat README.md"
        = Some ("Read", "README.md")
     && Codex_exec_cell.parsed_label "grep -rn foo src"
        = Some ("Search", "foo in src")
     && Codex_exec_cell.parsed_label "echo hi" = None
     && Codex_history_render.render_plain
          (Codex_history_cell.Exec_group
             { calls =
                 [ ("List", "ls -la",
                    Codex_history_cell.Completed 0);
                   ("Read", "README.md",
                    Codex_history_cell.Completed 0) ] })
        = [ "\xe2\x80\xa2 Explored";
            "  \xe2\x94\x94 List ls -la";
            "    Read README.md"; "    + Show details" ]);
  check "session label dim value plain"
    (let l =
       Codex_history_render.session_info_line
         "  Model:               gpt-mock (reasoning none)"
     in
     Codex_style.line_text l
     = "  Model:               gpt-mock (reasoning none)"
     && contains (Codex_style.render_line_ansi l) "[2m");
  check "slash echo magenta"
    (contains
       (Codex_style.render_line_ansi
          (Codex_history_render.session_info_line "/status"))
       "38;5;5");
  check "onboarding selected cyan"
    (List.exists
       (fun (_, spans) ->
         contains (Codex_style.render_line_ansi spans) "38;5;6")
       (Codex_render.style_onboarding_lines
          (Codex_interactive_session.sign_in_lines 0)));
  check "diff pager colors"
    (List.exists
       (fun (_, spans) ->
         contains (Codex_style.render_line_ansi spans) "38;5;2")
       (Codex_render.style_diff_lines [ "+hello"; "@@ -0,0 +1 @@" ]));
  check "bottom plain projection unchanged"
    (let plain, _, _ =
       Codex_render.bottom_block_lines ~width:80
         ~model_label:"gpt-mock default" ~cwd_display:"~/work" app
     in
     let styled, _, _ =
       Codex_render.bottom_styled_lines ~width:80
         ~model_label:"gpt-mock default" ~cwd_display:"~/work" app
     in
     plain = List.map fst styled);

  check "mention after slash opens panel trigger"
    (match Codex_mentions.detect ~text:"/@" ~cursor:2 with
     | Some t -> t.kind = Codex_mentions.File_popup
     | None -> false);
  check "shortcut overlay 80 heading"
    (List.nth (Codex_status.shortcut_overlay_lines ~width:80) 0
     = "  Keyboard shortcuts");
  check "shortcut overlay 80 resize note"
    (List.mem "  \xe2\x80\xa6 resize to see all"
       (Codex_status.shortcut_overlay_lines ~width:80));

  (* fix round four *)
  check "bash highlight spans"
    (let ansi =
       Codex_style.render_line_ansi
         (Codex_bash_highlight.highlight_line
            "ls -la | grep foo && echo \"x $HOME\" # c")
     in
     contains ansi "38;2;198;153;227"
     && contains ansi "38;2;235;160;172"
     && contains ansi "38;2;108;184;230"
     && Codex_style.line_text
          (Codex_bash_highlight.highlight_line
             "ls -la | grep foo")
        = "ls -la | grep foo");
  check "markdown link table list code"
    (Codex_markdown.render_plain
       "see [link](https://example.com).\n\n| A | B |\n|---|---|\n| 1 | 2 |\n\n- item\n\n```bash\necho hi\n```"
     = [ "see link (https://example.com)."; "";
          " A      B";
          "\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81  \xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81";
          " 1      2"; ""; "\xe2\x80\xa2 item"; "";
         "echo hi" ]);
  check "wrap breaks after slash"
    (Codex_text.wrap_line
       { (Codex_text.wrap_options 20) with
         subsequent_indent = "  " }
       "history for consumer accounts in /analytics."
     |> List.exists (fun l ->
            String.length l > 2
            && String.sub l (String.length l - 2) 2 = " /"));
  check "goal local outcome"
    (match
       Codex_interactive_session.local_slash_outcome
         Codex_interactive_session.default_options
         (List.find
            (fun (c : Codex_slash.command) ->
              c.command = "goal")
            (Codex_slash.built_in ()))
         ""
     with
     | Codex_interactive_session.Slash_notice [ _ ] -> true
     | _ -> false);
  check "exec empty output line"
    (Codex_exec_cell.render ~command:"true" ~output:""
       ~status:(Codex_exec_cell.Completed 0) ~user_shell:true
     = [ "\xe2\x80\xa2 You ran true";
         "  \xe2\x94\x94 (no output)" ]);

  check "shell dollar home typed"
    (let t =
       List.fold_left
         (fun t c ->
           fst
             (Codex_composer.handle_key t
                { Codex_key.code = Codex_key.Char c;
                  modifiers =
                    (if c >= 'A' && c <= 'Z' then Codex_key.shift
                     else Codex_key.no_mods) }))
         (Codex_composer.create ())
         (List.init
            (String.length "!echo \"x $HOME\" # c")
            (String.get "!echo \"x $HOME\" # c"))
     in
     Codex_composer.text t = "!echo \"x $HOME\" # c");

  (* --- fix round five: dedicated pickers / warnings /
     blossom / markdown links --- *)
  check "theme picker window"
    (let lines =
       Codex_picker_surfaces.theme_lines ~filter:""
         ~selected:13 ~current:"catppuccin-mocha" ()
     in
     List.mem "\xe2\x80\xba catppuccin-mocha (current)" lines
     && List.mem "  base16-eighties-dark" lines
     && List.hd lines = "");
  check "theme filter"
    (Codex_picker_surfaces.theme_filter "nord" = [ "nord" ]);
  check "keymap catalog counts"
    (Codex_keymap_catalog.total = 165
     && Codex_keymap_catalog.unbound_count = 8
     && List.length Codex_keymap_catalog.common_actions = 21);
  check "keymap lines header"
    (let lines =
       Codex_picker_surfaces.keymap_lines ~width:80 ~height:24
         ~tab:0 ~filter:"" ~selected:0
     in
     List.length lines = 24
     && List.nth lines 1 = "  Keymap"
     && List.nth lines 9
        = "\xe2\x80\xba Global       - Open Agents                unbound");
  check "keymap search copy"
    (let lines =
       Codex_picker_surfaces.keymap_lines ~width:80 ~height:24
         ~tab:0 ~filter:"copy" ~selected:0
     in
     List.exists
       (fun l -> String.length l > 6
                 && String.sub l (String.length l - 6) 6 = "ctrl-o")
       lines);
  check "resume lines"
    (let lines =
       Codex_picker_surfaces.resume_lines ~width:80 ~height:24
         ~filter:"" ~selected:0
         [ { Codex_picker_surfaces.resume_id = "a";
             resume_age = "1h ago";
             resume_title = "say hi";
             resume_archived = false;
             resume_path = "";
             resume_cwd = "";
             resume_created_age = "1h ago" } ]
     in
     List.length lines = 24
     && List.nth lines 0 = " Resume a previous session");
  check "warnings panel"
    (let lines =
       Codex_picker_surfaces.warnings_lines ~width:80
         ~warnings:
           [ { Codex_picker_surfaces.warning_source = "Startup";
               warning_text =
                 "Model metadata for `gpt-mock` not found. Defaulting to fallback metadata; this can degrade performance and cause issues." } ]
         ~index:0
     in
     List.length lines = 12
     && List.nth lines 0
        = "  Warnings \xc2\xb7 1 of 1 \xc2\xb7 Startup");
  check "warning cell prefix"
    (Codex_history_render.render_plain ~width:80
       (Codex_history_cell.Warning { text = "careful" })
     = [ "\xe2\x9a\xa0 careful" ]);
  check "blossom stage geometry"
    (Codex_blossom_render.stage ~screen_width:80
       ~screen_height:40 ~available_bottom:36
     = Some (10, 9, 60, 21)
     && Codex_blossom_render.stage ~screen_width:80
          ~screen_height:24 ~available_bottom:20
        = None);
  check "blossom settled ink"
    (let lines =
       Codex_blossom_render.stage_lines ~columns:60 ~rows:21
         ~phase:0.5
     in
     List.length lines = 21
     && List.exists (fun l -> String.length l > 10) lines);
  check "markdown autolink and image"
    (Codex_markdown.inline_plain
       "see <https://auto.example/x> ![alt](https://e/i.png)"
     = "see https://auto.example/x (https://auto.example/x) alt");
  check "markdown bare url trailing comma"
    (let spans =
       Codex_markdown.parse_inline
         "at https://example.com/path_(foo), ok"
     in
     List.exists
       (fun (s : Codex_style.span) ->
         s.link = Some "https://example.com/path_(foo)")
       spans);
  check "markdown file link label plain"
    (Codex_markdown.inline_plain "[docs](docs/guide.md)"
     = "docs (docs/guide.md)");

  (* --- fix round six: dispatch panels / notices --- *)
  check "config panel lines"
    (let open Codex_dispatch_surfaces in
     let lines =
       lines default_state ~width:80 ~model_label:"gpt-mock default"
         ~cwd_display:"~/workdir" ~session_id:None
         (panel_of_kind Config)
     in
     List.length lines = 13
     && List.nth lines 0 = "  Configuration"
     && List.exists
          (fun l ->
            String.length l > 12
            && String.sub l 0 12 = "\xe2\x80\xba Theme   ")
          lines);
  check "config toggle key"
    (let open Codex_dispatch_surfaces in
     let panel =
       { (panel_of_kind Config) with selected = 2 }
     in
     let state, panel', action =
       handle_key default_state panel
         (Codex_key.plain Codex_key.Enter)
     in
     not (toggle_of state "tips") && panel' <> None
     && (match action with
         | Report ("config", "tips=false", []) -> true
         | _ -> false));
  check "hooks lines"
    (let open Codex_dispatch_surfaces in
     let lines =
       lines default_state ~width:80 ~model_label:""
         ~cwd_display:"~/w" ~session_id:None
         (panel_of_kind Hooks)
     in
     List.length lines = 16 && List.nth lines 0 = "  Hooks");
  check "title checklist toggle"
    (let open Codex_dispatch_surfaces in
     let state, _, _ =
       handle_key default_state (panel_of_kind Title_setup)
         (Codex_key.plain (Codex_key.Char ' '))
     in
     List.assoc "activity" state.title_items = false);
  check "statusline initial selection"
    (match Codex_dispatch_surfaces.panel_of_command "statusline" with
     | Some p -> p.selected = -1
     | None -> false);
  check "archive confirm guard"
    (let open Codex_dispatch_surfaces in
     let _, _, action =
       handle_key default_state
         (panel_of_kind Archive_confirm)
         (Codex_key.plain Codex_key.Enter)
     in
     action = Close);
  check "gated unrecognized set"
    (List.mem "dot" Codex_dispatch_surfaces.gated_unrecognized
     && not
          (List.mem "daybreak"
             Codex_dispatch_surfaces.gated_unrecognized));
  check "unknown command result"
    (let t = Codex_composer.create () in
     let t =
       { t with
         editor = Codex_textarea.of_text "/frobnicate" }
     in
     match Codex_composer.submit t with
     | Codex_composer.Result
         (_, Codex_composer.Unknown_command "frobnicate") ->
         true
     | _ -> false);
  check "notice approve wrap hyphen"
    (match
       Codex_dispatch_surfaces.notice_of_command
         Codex_dispatch_surfaces.default_state ~width:80
         ~has_history:false ~model_label:"gpt-mock default"
         "approve" ""
     with
     | Some (_, first :: _) ->
         String.length first > 5
         && String.sub first (String.length first - 5) 5
            = "auto-"
     | _ -> false);
  check "memories confirm lines"
    (let open Codex_dispatch_surfaces in
     let lines =
       lines default_state ~width:80 ~model_label:""
         ~cwd_display:"~/w" ~session_id:None
         (panel_of_kind Memories)
     in
     List.length lines = 10
     && List.nth lines 0 = "      Enable memories?");
  (* --- fix round seven: elicitation / selection / supply --- *)
  check "elicitation form lines"
    (let open Codex_elicitation_surface in
     let request =
       { request_questions =
           [ { question_id = "color"; question_header = "Color";
               question_text = "Which color do you prefer?";
               question_is_other = true; question_is_secret = false;
               question_options =
                 [ { option_label = "Red";
                     option_description = "Warm choice" };
                   { option_label = "Blue";
                     option_description = "Cool choice" } ] } ];
         request_is_blocking = true }
     in
     let lines = lines ~width:80 (create request) in
     List.nth lines 0 = "  Question 1/1 (1 unanswered)"
     && List.mem
          "  \xe2\x80\xba 1. Red                Warm choice" lines
     && List.mem
          "    3. None of the above  Optionally, add details in notes (tab)"
          lines);
  check "elicitation submit answers"
    (let open Codex_elicitation_surface in
     let request =
       { request_questions =
           [ { question_id = "color"; question_header = "Color";
               question_text = "Which color?";
               question_is_other = true; question_is_secret = false;
               question_options =
                 [ { option_label = "Red"; option_description = "" } ] } ];
         request_is_blocking = true }
     in
     match
       handle_key (create request) (Codex_key.plain Codex_key.Enter)
     with
     | Submit [ { answer_id = "color"; answer_values = [ "Red" ] } ] ->
         true
     | _ -> false);
  check "selection text and highlight"
    (let open Codex_selection_surface in
     let state =
       press ~row:0 ~col:2 |> fun s -> drag s ~row:0 ~col:7
     in
     selected_text state [ "hello world" ] = "llo w"
     && highlight_row state ~row:0 ~plain:"hello world"
          ~styled:"hello world"
        = "he\x1b[7mllo w\x1b[27morld");
  check "supply model warning"
    (match
       Codex_session_supply.model_metadata_warning "gpt-mock default"
     with
     | Some entry ->
         entry.Codex_picker_surfaces.warning_source = "Startup"
     | None -> false);
  check "supply known model no warning"
    (Codex_session_supply.model_metadata_warning "gpt-6-sol medium"
     = None);
  check "supply mcp lines"
    (List.mem "  \xe2\x80\xa2 codex_worktrees: connected (3 tools)"
       (Codex_session_supply.mcp_lines ~verbose:false));
  check "supply age label"
    (Codex_session_supply.age_label (Unix.gettimeofday () -. 46.0)
     = "46s ago");
  (* --- fix round eight: copy mode / task / popup --- *)
  check "copy mode targets and nav"
    (let open Codex_copy_mode_surface in
     let cells =
       [ Codex_history_cell.User
           { message = "markdown please"; image_count = 0 };
         Codex_history_cell.Agent_message
           { text =
               "# T\n\n```bash\necho hi\n```\n\n> quoted\n" } ]
     in
     match begin_copy cells with
     | Some state ->
         (current state |> Option.map (fun t -> t.label))
         = Some "whole response"
         && (current (move state (-1))
             |> Option.map (fun t -> t.label))
            = Some "blockquote"
         && (current (move state (-2))
             |> Option.map (fun t -> t.label))
            = Some "code block"
         && (current (move_home state)
             |> Option.map (fun t -> t.payload))
            = Some "markdown please"
         && footer_lines state
            = [ "  Copy whole response"; footer_hint ]
     | None -> false);
  check "copy mode reveal scroll"
    (Codex_copy_mode_surface.reveal ~avail:18 ~total:23
       ~first:8 ~stop:21 ~scroll:max_int
     = 6
     && Codex_copy_mode_surface.reveal ~avail:18 ~total:23
          ~first:4 ~stop:7 ~scroll:6
        = 0);
  check "markdown task items"
    (Codex_markdown.render_plain ~width:40
       "- [x] done\n- [ ] open\n"
     = [ "\xe2\x98\x91 done"; "\xe2\x98\x90 open" ]); (* no trailing blank: upstream render shape, round 9 D *)
  check "slash no matches gate"
    (Codex_mentions.slash_no_matches "upd"
     && Codex_mentions.slash_no_matches "x"
     && not (Codex_mentions.slash_no_matches "xy")
     && not (Codex_mentions.slash_no_matches "usage"));
  check "wrap breaks url after slash"
    (Codex_text.wrap_line (Codex_text.wrap_options 38)
       "(docs/guide.md) and https://auto.example/x end"
     |> List.hd = "(docs/guide.md) and https://");
  (* --- fix round nine: vis / update / notify / resume --- *)
  check "inline vis unavailable rewrite"
    (Codex_markdown.render_plain ~width:60
       "Before.\n\n::codex-inline-vis{file=\"chart.html\"}\n\nAfter.\n"
     = [ "Before."; ""; "Visualization unavailable on this device.";
         ""; "After." ]
     && Codex_markdown.render_plain ~width:60
          "```\n::codex-inline-vis{file=\"chart.html\"}\n```\n"
        |> List.mem "::codex-inline-vis{file=\"chart.html\"}");
  check "update version parse and prompt lines"
    (Codex_update_prompt_surface.is_newer ~latest:"9.9.9"
       ~current:"0.164.0-alpha.9"
     = None
     && Codex_update_prompt_surface.is_newer ~latest:"9.9.9"
          ~current:"0.164.0"
        = Some true
     && Codex_update_prompt_surface.is_source_build_version "0.0.0"
     && List.nth
          (Codex_update_prompt_surface.lines
             ~current_version:"0.0.0" ~latest_version:"9.9.9"
             ~action:Codex_update_prompt_surface.Npm_global_latest
             ~highlighted:Codex_update_prompt_surface.Update_now)
          4
        = "\xe2\x80\xba 1. Update now (runs `npm install -g @openai/codex`)");
  check "notification sequences"
    (Codex_terminal.notify_sequence Codex_terminal.Osc9
       ~title:"Codex" "Turn complete"
     = "\x1b]9;Turn complete\x07"
     && Codex_terminal.notify_sequence Codex_terminal.Osc777
          ~title:"Codex" "Turn complete"
        = "\x1b]777;notify;Codex;Turn complete\x1b\\"
     && Codex_terminal.notify_sequence Codex_terminal.Bel
          ~title:"Codex" "Turn complete"
        = "\x07");
  check "resume archived filter rows"
    (let open Codex_picker_surfaces in
     let entry archived =
       { resume_id = "x"; resume_age = "1m ago";
         resume_title = "say hi"; resume_archived = archived;
         resume_path = ""; resume_cwd = "/w";
         resume_created_age = "2m ago" }
     in
     resume_visible_rows ~cwd:"/w" default_resume_filter
       [ entry false; entry true ]
     |> List.length = 1
     && resume_visible_rows ~cwd:"/w"
          { default_resume_filter with resume_show_archived = true }
          [ entry false; entry true ]
        |> List.length = 1
     && resume_lines ~width:80 ~height:24 ~filter:""
          ~selected:0
          ~state:
            { default_resume_filter with
              resume_show_archived = true }
          ~cwd:"/w" []
        |> List.mem "  No sessions yet");
  check "resume legacy rollout listed and replayed"
    (* old-format rollout (event_msg only, no response_item)
       must appear in /resume and replay its history;
       dropping it made previous sessions look lost *)
    (let home =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-tui-resume-probe-%d" (Unix.getpid ()))
     in
     let dir = home ^ "/sessions/2025/01/02" in
     let rec mkdir_p d =
       if d <> "" && d <> "." && not (Sys.file_exists d) then (
         mkdir_p (Filename.dirname d);
         try Unix.mkdir d 0o755 with _ -> ())
     in
     mkdir_p dir;
     let id = "01900000-0000-7000-8000-0000000000dd" in
     let oc =
       open_out_bin
         (dir ^ "/rollout-2025-01-02T03-04-05-" ^ id ^ ".jsonl")
     in
     output_string oc
       ("{\"timestamp\":\"2025-01-02T03:04:05.000Z\",\"type\":\"session_meta\",\"payload\":{\"id\":\""
        ^ id
        ^ "\",\"cwd\":\"/w\",\"originator\":\"codex_cli_rs\"}}\n"
        ^ "{\"type\":\"event_msg\",\"payload\":{\"type\":\"user_message\",\"message\":\"legacy probe prompt\"}}\n"
        ^ "{\"type\":\"event_msg\",\"payload\":{\"type\":\"agent_message\",\"message\":\"legacy probe reply\"}}\n");
     close_out oc;
     let previous = Sys.getenv_opt "CODEX_HOME" in
     Unix.putenv "CODEX_HOME" home;
     let entries = Codex_session_supply.resume_entries ~cwd:"/w" in
     let replay = Codex_session_supply.resume_replay id in
     let transcript = Codex_session_supply.resume_transcript id in
     (match previous with
      | Some value -> Unix.putenv "CODEX_HOME" value
      | None -> Unix.putenv "CODEX_HOME" "");
     List.exists
       (fun e ->
         e.Codex_picker_surfaces.resume_id = id
         && e.resume_title = "legacy probe prompt")
       entries
     && List.length replay.replay_cells = 2
     && transcript
        = [ (`User, "legacy probe prompt");
            (`Assistant, "legacy probe reply") ]);
  check "copy nested blockquote ancestry"
    (let cells =
       [ Codex_history_cell.Agent_message
           { text =
               "> outer\n>\n> > inner deep\n>\n> - item\n\n| A |\n|---|\n| 1 |\n" } ]
     in
     Codex_copy_mode_surface.targets_of_cells cells
     |> List.map (fun t -> t.Codex_copy_mode_surface.label)
     = [ "blockquote"; "whole response" ]);
  check "blossom replay opacity and phase"
    (Codex_blossom_render.replay_opacity 0.0
     = Codex_blossom_render.static_opacity
     && Codex_blossom_render.replay_opacity 1.0 = 1.0
     && Codex_blossom_render.replay_opacity 7.55 < 0.5
     && Codex_blossom_render.replay_opacity 8.0
        = Codex_blossom_render.static_opacity
     && Codex_blossom_render.replay_phase 0.0 = 0.5
     && Codex_blossom_render.replay_active 7.5
     && not (Codex_blossom_render.replay_active 7.7));
  check "tooltip pool placeholders"
    (List.length Codex_tooltip_pool.templates = 59
     && Codex_tooltip_pool.render_template
          "Press {key:global.copy} to copy."
        = Some "Press `` ctrl+o `` to copy."
     && Codex_tooltip_pool.render_template
          "Use {key:global.open_agents}."
        = None
     && Codex_tooltip_pool.render_template
          "Leader is {key:global.leader}."
        = Some "Leader is `` ctrl+x ``."
     && Codex_tooltip_pool.render_template
          "Presets {key:chat.open_presets}."
        = Some "Presets `` ctrl+x p ``.");
  check "turn tip frequency"
    (let open Codex_tooltip_pool in
     let state = empty_turn_tips in
     let state = turn_started state ~now:0.0 in
     let state = turn_completed state ~has_final_answer:true in
     let state, tip =
       current_tip state ~now:1.0 ~content_width:76
         ~rand:(fun _ -> 0)
     in
     tip = None
     && (let state = turn_started state ~now:2.0 in
         let state =
           turn_completed state ~has_final_answer:true
         in
         let state = turn_started state ~now:3.0 in
         let state =
           turn_completed state ~has_final_answer:true
         in
         let _state, tip =
           current_tip state ~now:4.0 ~content_width:76
             ~rand:(fun _ -> 0)
         in
         match tip with
         | Some (Completion_tip, _) -> true
         | _ -> false)
     && (let state = turn_started empty_turn_tips ~now:0.0 in
         let _state, tip =
           current_tip state ~now:31.0 ~content_width:76
             ~rand:(fun _ -> 0)
         in
         match tip with
         | Some (Working_tip, _) -> true
         | _ -> false));
  check "table selection payload and rectangle"
    (let lines =
       [ "   Name     Value";
         "  \xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81  \xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81\xe2\x94\x81";
         "   alpha    1";
         "  \xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80  \xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80\xe2\x94\x80";
         "   beta     22" ]
     in
     let state =
       Codex_selection_surface.drag
         (Codex_selection_surface.press ~row:2 ~col:3)
         ~row:4 ~col:16
     in
     Codex_selection_surface.selected_text state lines
     = "|  |  |\n|---|---|\n| alpha | 1 |\n| beta | 22 |"
     && Codex_selection_surface.table_highlight_span state lines 2
        = Some (3, 14)
     && Codex_selection_surface.table_highlight_span state lines 3
        = Some (2, 19)
     && Codex_selection_surface.table_highlight_span state lines 4
        = Some (2, 14)
     && (let single =
           Codex_selection_surface.drag
             (Codex_selection_surface.press ~row:2 ~col:3)
             ~row:2 ~col:6
         in
         Codex_selection_surface.selected_text single lines
         = "alpha"));
  check "elicitation json supply"
    (match
       Codex_elicitation_surface.request_of_args_json
         "{\"questions\":[{\"id\":\"color\",\"header\":\"Color\",\"question\":\"Which?\",\"isOther\":true,\"options\":[{\"label\":\"Red\",\"description\":\"Warm\"}]}],\"isBlocking\":true}"
     with
     | Some req ->
         req.request_is_blocking
         && (List.hd req.request_questions).question_id = "color"
         && Codex_elicitation_surface.answers_to_json
              [ { answer_id = "color";
                  answer_values = [ "Red" ] } ]
            = "{\"answers\":{\"color\":{\"answers\":[\"Red\"]}}}"
     | None -> false);
  (* --- fix round eleven: wrapped table fragments --- *)
  check "markdown table shrink wrap narrow"
    (Codex_markdown.render_plain ~width:38
       "| Name | Description |\n|---|---|\n| alpha | a very long description that keeps going and going here |\n| beta | short |"
     = [ " Name     Description";
         "━━━━━━━  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━";
         " alpha    a very long description";
         "          that keeps going and going";
         "          here";
         "───────  ─────────────────────────────";
         " beta     short" ]);
  check "wrapped table fragment merge payload"
    (let lines =
       [ "   Name     Description";
         "  ━━━━━━━  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━";
         "   alpha    a very long description";
         "            that keeps going and going";
         "            here";
         "  ───────  ─────────────────────────────";
         "   beta     short";
         "";
         "  Final." ]
     in
     let state =
       Codex_selection_surface.drag
         (Codex_selection_surface.press ~row:2 ~col:3)
         ~row:6 ~col:29
     in
     Codex_selection_surface.selected_text state lines
     = "|  |  |\n|---|---|\n| alpha | a very long description that keeps going and going here |\n| beta | short |"
     && Codex_selection_surface.table_highlight_span state lines 3
        = Some (2, 39)
     && Codex_selection_surface.table_highlight_span state lines 4
        = Some (2, 17)
     && (let single =
           Codex_selection_surface.drag
             (Codex_selection_surface.press ~row:2 ~col:13)
             ~row:4 ~col:16
         in
         Codex_selection_surface.selected_text single lines
         = "a very long description that keeps going and going here"));
  check "usage notice state machine"
    (let open Codex_usage_notice in
     let window used minutes =
       Some
         { window_used_percent = used;
           window_minutes = minutes;
           window_resets_at = Some 2000000000.0 }
     in
     let snapshot primary secondary spend =
       { snapshot_primary = primary;
         snapshot_secondary = secondary;
         snapshot_credits_usable = None;
         snapshot_spend = spend;
         snapshot_plan_plus_or_team = false }
     in
     let state =
       update empty_state ~source:Account_usage
         (snapshot (window 80 (Some 300))
            (window 90 (Some 10080)) None)
     in
     (match notice_of_state ~now:1000.0 state with
      | Some notice ->
          notice.label = "weekly"
          && notice.used_percent = 90
      | None -> false)
     && (let sparse =
           update state ~source:Rolling_update
             (snapshot (window 10 None) None None)
         in
         (* sparse drop below threshold retains window *)
         match notice_of_state ~now:1000.0 sparse with
         | Some notice -> notice.used_percent = 90
         | None -> false)
     && (let spend =
           update state ~source:Rolling_update
             (snapshot None None (Some (95, 2000000000.0)))
         in
         match notice_of_state ~now:1000.0 spend with
         | Some notice ->
             notice.label = "monthly spend"
             && notice.used_percent = 95
         | None -> false)
     && gated_line ~width:80 ~now:1000.0
          ~modal_or_popup:true ~following:true
          ~active_interaction:false ~backtrack:false
          { label = "5h"; used_percent = 90;
            resets_at = None; turn_only = false }
        = None
     && gated_line ~width:2 ~now:1000.0
          ~modal_or_popup:false ~following:true
          ~active_interaction:false ~backtrack:false
          { label = "5h"; used_percent = 90;
            resets_at = None; turn_only = false }
        = None);
  (* --- fix round twelve: exec preview + elicitation
     notes editor (alpha oracle PTY) --- *)
  check "exec tail preview and exited header"
    (Codex_exec_cell.render ~command:"seq 1 20"
       ~output:"1\n2\n3\n4\n5\n6\n7\n8\n9\n10\n11\n12\n13\n14\n15\n16\n17\n18\n19\n20\n"
       ~status:(Codex_exec_cell.Completed 0) ~user_shell:false
     = [ "\xe2\x80\xa2 Ran seq 1 20"; "  \xe2\x94\x94 18";
         "    19"; "    20";
         "    + 17 lines (^t to expand)" ]
     && Codex_exec_cell.render
          ~command:"echo out-line; exit 3"
          ~output:"out-line\nerr-line\n"
          ~status:(Codex_exec_cell.Failed 3) ~user_shell:false
        = [ "\xe2\x80\xa2 Exited (status 3) echo out-line; exit 3";
            "  \xe2\x94\x94 out-line"; "    err-line" ]
     && Codex_exec_cell.preview_output "a\nb\nc\nd\n"
        = [ "b"; "c"; "d"; "    + 1 line (^t to expand)" ]);
  check "elicitation notes editor"
    (let open Codex_elicitation_surface in
     let request =
       { request_questions =
           [ { question_id = "color"; question_header = "Color";
               question_text = "Which color?";
               question_is_other = true; question_is_secret = false;
               question_options =
                 [ { option_label = "Red"; option_description = "" } ] } ];
         request_is_blocking = true }
     in
     let key state code = handle_key state (Codex_key.plain code) in
     (* Down to None row, Enter opens notes, j types,
        esc clears, Tab reopens, Enter submits empty *)
     match key (create request) Codex_key.Down with
     | Continue state -> (
         match key state Codex_key.Enter with
         | Continue state ->
             state.notes_active
             && List.mem "  \xe2\x80\xba Add notes"
                  (lines ~width:80 state)
             && (match key state (Codex_key.Char 'j') with
                 | Continue state ->
                     state.notes = "j"
                     && (match key state Codex_key.Esc with
                         | Continue state ->
                             (not state.notes_active)
                             && state.notes = ""
                             && (match key state Codex_key.Tab with
                                 | Continue state -> (
                                     match
                                       key state Codex_key.Enter
                                     with
                                     | Submit
                                         [ { answer_id = "color";
                                             answer_values =
                                              [ "None of the above" ] } ] ->
                                         true
                                     | _ -> false)
                                 | _ -> false)
                         | _ -> false)
                 | _ -> false)
         | _ -> false)
     | _ -> false);
  (* --- fix round thirteen: picker/elicitation/blossom --- *)
  check "elicitation wrap space clear digit nav"
    (let open Codex_elicitation_surface in
     let q id text options =
       { question_id = id; question_header = id;
         question_text = text; question_is_other = true;
         question_is_secret = false;
         question_options =
           List.map
             (fun label ->
               { option_label = label; option_description = "" })
             options }
     in
     let request =
       { request_questions =
           [ q "color" "Which color?" [ "Red"; "Blue" ];
             q "size" "What size?" [ "Small"; "Large" ] ];
         request_is_blocking = true }
     in
     let key state code = handle_key state (Codex_key.plain code) in
     let cont = function Continue state -> Some state | _ -> None in
     let ( >>= ) state f =
       match state with Some state -> f state | None -> None
     in
     let final =
       Some (create request)
       >>= fun st -> cont (key st (Codex_key.Char 'k'))
       >>= fun st ->
       if st.selected <> Some 2 then None
       else cont (key st (Codex_key.Char 'j'))
       >>= fun st ->
       if st.selected <> Some 0 then None
       else cont (key st (Codex_key.Char ' '))
       >>= fun st ->
       if unanswered st <> 1 then None
       else cont (key st Codex_key.Backspace)
       >>= fun st ->
       if st.selected <> None || unanswered st <> 2 then None
       else if
         not
           (List.mem
              "  enter to submit answer | \xe2\x86\x90/\xe2\x86\x92 to navigate questions | esc to interrupt"
              (lines ~width:80 st))
       then None
       else cont (key st (Codex_key.Char 'h'))
       >>= fun st ->
       if st.index <> 1 then None
       else cont (key st (Codex_key.Char 'l'))
       >>= fun st ->
       if st.index <> 0 || st.selected <> None then None
       else cont (key st (Codex_key.Char '2'))
     in
     match final with
     | Some st -> st.index = 1 && unanswered st = 1
     | None -> false);
  check "resume footer archive and esc clear"
    (let open Codex_picker_surfaces in
     let empty =
       resume_lines ~width:80 ~height:24 ~filter:"zzz"
         ~selected:0 []
     in
     List.mem
       " enter resume   esc clear   ^c exit   tab focus   \xe2\x86\x90/\xe2\x86\x92 option"
       empty
     && List.mem "  No results for your search" empty);
  check "model reasoning advanced picker lines"
    (let spec = Codex_local_dispatch.model_picker () in
     let lines =
       Codex_local_dispatch.picker_lines ~width:80 spec 0
     in
     List.mem "  Select Model and Effort" lines
     &&
     match spec.picker_on_select "gpt-6.1-sol\tGPT-6.1-Sol" with
     | Codex_local_dispatch.Slash_picker reasoning ->
         let rlines =
           Codex_local_dispatch.picker_lines ~width:80 reasoning 4
         in
         List.mem "  Select Reasoning Level for GPT-6.1-Sol" rlines
         && List.mem "  enter select \xc2\xb7 esc back" rlines
         &&
         (match reasoning.picker_on_select "more" with
          | Codex_local_dispatch.Slash_picker advanced ->
              let alines =
                Codex_local_dispatch.picker_lines ~width:80
                  advanced 1
              in
              List.mem "  Advanced Reasoning" alines
              && List.mem
                   "  enter apply \xc2\xb7 s session \xc2\xb7 esc back"
                   alines
          | _ -> false)
     | _ -> false);
  check "full access confirmation picker lines"
    (let spec = Codex_local_dispatch.permissions_picker () in
     match spec.picker_on_select "Full Access" with
     | Codex_local_dispatch.Slash_picker confirm ->
         let lines =
           Codex_local_dispatch.picker_lines ~width:80 confirm 0
         in
         List.mem "      Enable full access?" lines
         && List.exists
              (fun line ->
                let prefix = "    \xe2\x80\xba 1. Yes" in
                String.length line > String.length prefix
                && String.sub line 0 (String.length prefix)
                   = prefix)
              lines
     | _ -> false);
  (* --- detailed transcript (fix round fifteen) --- *)
  check "detailed exec lines"
    (let plain cell =
       Codex_history_render.render_cell_detailed cell
       |> Codex_style.lines_text
     in
     plain
       (Codex_history_cell.Exec
          { command = "echo hello-exec";
            output = "hello-exec";
            status = Codex_history_cell.Completed 0;
            duration_ms = Some 707 })
     = [ "$ echo hello-exec"; "hello-exec";
         "\xe2\x9c\x93 \xe2\x80\xa2 707ms" ]
     && plain
          (Codex_history_cell.Exec
             { command = "false"; output = "err";
               status = Codex_history_cell.Failed 3;
               duration_ms = None })
        = [ "$ false"; "err"; "\xe2\x9c\x97 (3)" ]
     && plain
          (Codex_history_cell.Exec
             { command = "true"; output = "";
               status = Codex_history_cell.Completed 0;
               duration_ms = None })
        = [ "$ true" ]
     && Codex_history_render.format_duration_ms 2140
        = "2.14s"
     && Codex_history_render.format_duration_ms 65_000
        = "1m 05s");

  (* --- root supply adapters (fix round fourteen) --- *)
  check "root supply exec feed + tool pairing + registry"
    (let emitted = ref [] in
     let ctx : Codex_interactive_session.turn_context =
       { emit_delta = (fun _ -> ());
         emit_cell =
           (fun cell ->
             emitted :=
               Codex_history_cell.kind_name cell :: !emitted);
         emit_exec =
           (fun ~duration_ms:_ ~command ~output ~exit_code ->
             emitted :=
               Printf.sprintf "exec:%s:%s:%d" command output
                 exit_code
               :: !emitted);
         emit_patch =
           (fun ~summary -> emitted := ("patch:" ^ summary) :: !emitted);
         emit_mcp_tool_call =
           (fun ~server ~tool ~output ->
             emitted :=
               Printf.sprintf "mcp:%s/%s:%s" server tool output
               :: !emitted);
         request_approval =
           (fun _ -> Codex_approval.Command Codex_approval.Accept);
         request_user_input =
           (fun request ->
             Some
               (List.map
                  (fun q ->
                    { Codex_elicitation_surface.answer_id =
                        q.Codex_elicitation_surface.question_id;
                      answer_values = [ "Red" ] })
                  request.Codex_elicitation_surface
                    .request_questions));
         request_elicitation =
           (fun _ ->
             Codex_elicitation_surface.Elicitation_accept
               [ { Codex_elicitation_surface.answer_id = "name";
                   answer_values = [ "ada" ] } ]);
         poll_input = (fun () -> ());
         interrupted = (fun () -> false) }
     in
     Codex_root_supply.on_command ctx "echo hi"
       "Process exited with code 3\nOutput:\nhi\nerr" None;
     let feed = Codex_root_supply.create_tool_feed ctx in
     Codex_root_supply.note_tool_call feed ~call_id:"c1"
       ~namespace:None ~name:"apply_patch"
       ~arguments:{|{"input":"*** Add File: a.txt\n*** Update File: b.txt"}|}
       ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"c1"
       ~output:"Success. Updated the following files:\nA a.txt\nM b.txt";
     Codex_root_supply.note_tool_call feed ~call_id:"c1f"
       ~namespace:None ~name:"apply_patch"
       ~arguments:{|{"input":"*** Add File: c.txt"}|}
       ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"c1f"
       ~output:"unsupported custom tool call: apply_patch";
     Codex_root_supply.note_tool_call feed ~call_id:"c2"
       ~namespace:(Some "srv") ~name:"lookup" ~arguments:"{}"
       ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"c2"
       ~output:{|{"content":[{"type":"text","text":"found"}]}|};
     Codex_root_supply.note_tool_call feed ~call_id:"c3"
       ~namespace:None ~name:"exec_command"
       ~arguments:{|{"cmd":"echo hi"}|} ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"c3"
       ~output:"hi";
     let answers =
       Codex_root_supply.request_user_input_arguments ctx
         ~arguments:
           {|{"questions":[{"id":"color","header":"Color","question":"Which?","options":[{"label":"Red","description":""}]}]}|}
     in
     let elicitation =
       Codex_root_supply.elicitation_outcome_json ctx
         ~server:"srv" ~message:"Name?"
         ~schema_json:
           {|{"type":"object","properties":{"name":{"type":"string","title":"Name"},"flag":{"type":"boolean"},"pick":{"type":"string","enum":["a","b"],"enumNames":["A","B"]}},"required":["name"]}|}
     in
     let schema_fields =
       match
         Codex_root_supply.elicitation_request_of_schema
           ~server:"srv" ~message:"Name?"
           ~schema_json:
             {|{"properties":{"flag":{"type":"boolean"},"pick":{"enum":["a"],"enumNames":["A"]}},"required":["pick"]}|}
       with
       | Some req ->
           List.map
             (fun f ->
               ( f.Codex_elicitation_surface.field_name,
                 f.Codex_elicitation_surface.field_required,
                 List.map
                   (fun o ->
                     o.Codex_elicitation_surface.option_label)
                   f.Codex_elicitation_surface.field_options ))
             req.Codex_elicitation_surface.elicitation_fields
       | None -> []
     in
     let options =
       Codex_root_supply.apply_session_registry
         { Codex_interactive_session.default_options with
           status_lines =
             [ "  Session:             old";
               "  Token usage:         0 total  (0 input + 0 output)" ] }
         ~current_id:(Some "thread-1")
         ~entries:
           [ { Codex_root_supply.registry_id = "thread-1";
               registry_title = "say hi";
               registry_cwd = "/work";
               registry_archived = false;
               registry_updated_age = "1m ago";
               registry_created_age = "2m ago";
               registry_path = "/home/sessions/r.jsonl" } ]
         ~usage:
           (Some
              { Codex_root_supply.usage_label = "5h";
                usage_used_percent = 90;
                usage_resets_at = None;
                usage_turn_only = false;
                usage_total_tokens = 30L;
                usage_input_tokens = 20L;
                usage_output_tokens = 10L })
     in
     List.rev !emitted
     = [ "exec:echo hi:hi\nerr:3"; "patch:Edited a.txt";
         "patch:Edited b.txt"; "patch-failure";
         "mcp:srv/lookup:found" ]
     && answers
        = Ok {|{"answers":{"color":{"answers":["Red"]}}}|}
     && elicitation
        = {|{"action":"accept","content":{"name":"ada"}}|}
     && schema_fields
        = [ ("flag", false, [ "True"; "False" ]);
            ("pick", true, [ "A" ]) ]
     && options.session_id = Some "thread-1"
     && List.length options.resume_sessions = 1
     && (match options.usage_notice with
         | Some notice -> notice.used_percent = 90
         | None -> false)
     && List.mem
          "  Token usage:         30 total  (20 input + 10 output)"
          options.status_lines
     && Codex_root_supply.decision_accepted
          (Codex_root_supply.approve_exec ctx
             ~thread_id:"thread-1" ~command:"echo hi"
             ~reason:None ~prefix:[ "echo" ]));

  (* --- tool waterfall probe (user screenshots
     2026-12-28): agent text, then tool cells, then
     later agent text, in that order; collapse_turn_
     details (default on, turn_details.rs) folds tool
     cells into one summary row with no output preview
     in the main transcript -- the old expanded
     3-line preview + expand row is only the expanded
     presentation.  The live entry wiring (bin/main
     on_command + tool feed) is verified by PTY/mock
     against the real binary. --- *)
  check "probe tool cells in waterfall order folded"
    (let module H = Codex_history_cell in
     let tr = H.stream_delta H.empty_transcript "making games" in
     let tr = H.finalize_stream tr in
     let tr =
       H.commit tr
         (H.Exec
            { command = "mkdir -p games && seq 1 20";
              output =
                String.concat "\n"
                  (List.init 20 (fun i -> string_of_int (i + 1)));
              status = H.Completed 0;
              duration_ms = Some 707 })
     in
     let tr =
       H.commit tr (H.Patch { summary = "Edited games/index.html" })
     in
     let tr = H.stream_delta tr "game written" in
     let lines =
       Codex_history_render.render_transcript ~width:80 tr
       |> Codex_style.lines_text
     in
     let index_of needle =
       let rec go i = function
         | [] -> -1
         | line :: rest ->
             let n = String.length line
             and m = String.length needle in
             let rec find j =
               j + m <= n
               && (String.sub line j m = needle || find (j + 1))
             in
             if find 0 then i else go (i + 1) rest
       in
       go 0 lines
     in
     index_of "making games" >= 0
     && index_of "making games"
        < index_of "\xe2\x96\xb8 Ran mkdir -p games"
     && index_of "\xe2\x96\xb8 Ran mkdir -p games"
        < index_of "Edited games/index.html"
     && index_of "Edited games/index.html"
        < index_of "game written"
     && index_of "+ 17 lines" < 0
     && not (List.mem "    20" lines)
     && List.length lines < 8);
  (* --- collapse grouping probe (turn_details.rs
     ToolGroup label): consecutive successful commands
     fold to one row, exploration mixes, failures fall
     back to the tool-calls label, agent text breaks
     the group, collapse off keeps the old preview --- *)
  check "probe collapse tool group summaries"
    (let module H = Codex_history_cell in
     let exec command status =
       H.Exec
         { command; output = "out"; status; duration_ms = None }
     in
     let render cells =
       Codex_history_render.render_transcript ~width:80
         { H.committed = cells; streaming = None }
       |> Codex_style.lines_text
     in
     render
       [ exec "cd x && tail -120 README.md" (H.Completed 0);
         exec "cd x && cat a.sh" (H.Completed 0);
         exec "cd x && sed -n 1,120p build.sh" (H.Completed 0);
         exec "cd x && sed -n 1,80p SA.md" (H.Completed 0) ]
     = [ "\xe2\x96\xb8 Ran 4 commands" ]
     && render
          [ H.Exec_group
              { calls =
                  [ ("Read", "a.rs", H.Completed 0);
                    ("Search", "foo in src", H.Completed 0) ] };
            exec "cargo test" (H.Completed 0) ]
        = [ "\xe2\x96\xb8 Explored files \xc2\xb7 ran 1 command" ]
     && render
          [ H.Exec_group
              { calls =
                  [ ("Read", "a.rs", H.Completed 0);
                    ("Read", "b.rs", H.Completed 0) ] } ]
        = [ "\xe2\x96\xb8 Explored files" ]
     && render
          [ exec "cargo build" (H.Completed 0);
            exec "cargo test" (H.Failed 101) ]
        = [ "\xe2\x96\xb8 2 tool calls \xc2\xb7 Ran cargo test \
             (exit 101)" ]
     && render
          [ exec "grep -n foo README.md" (H.Completed 0) ]
        = [ "\xe2\x8c\x95 Searched for foo in README.md" ]
     && render
          [ exec "echo a" (H.Completed 0);
            H.Agent_message { text = "between" };
            exec "echo b" (H.Completed 0) ]
        = [ "\xe2\x96\xb8 Ran echo a"; "\xe2\x80\xa2 between";
            "\xe2\x96\xb8 Ran echo b" ]
     &&
     let lines =
       Codex_history_render.render_transcript ~width:80
         ~collapse:false
         { H.committed =
             [ exec "seq 1 20" (H.Completed 0) ];
           streaming = None }
       |> Codex_style.lines_text
     in
     List.exists
       (fun l -> l = "\xe2\x80\xa2 Ran seq 1 20")
       lines);

  (* --- subagent waterfall probe: spawn/wait/close cells
     visible with status, upstream multi_agents.rs
     titles; waiting row emits at call time --- *)
  check "probe subagent cells spawn wait close"
    (let cells = ref [] in
     let ctx : Codex_interactive_session.turn_context =
       { emit_delta = (fun _ -> ());
         emit_cell =
           (fun cell ->
             cells :=
               (match cell with
                | Codex_history_cell.Agent_activity
                    { title; details } ->
                    title ^ "|" ^ String.concat ";" details
                | other -> Codex_history_cell.kind_name other)
               :: !cells);
         emit_exec =
           (fun ~duration_ms:_ ~command:_ ~output:_ ~exit_code:_ ->
             ());
         emit_patch = (fun ~summary:_ -> ());
         emit_mcp_tool_call =
           (fun ~server:_ ~tool:_ ~output:_ -> ());
         request_approval =
           (fun _ -> Codex_approval.Command Codex_approval.Accept);
         request_user_input = (fun _ -> None);
         request_elicitation =
           (fun _ -> Codex_elicitation_surface.Elicitation_cancel);
         poll_input = (fun () -> ());
         interrupted = (fun () -> false) }
     in
     let feed = Codex_root_supply.create_tool_feed ctx in
     Codex_root_supply.note_tool_call feed ~call_id:"s1"
       ~namespace:(Some "multi_agent_v1") ~name:"spawn_agent"
       ~arguments:
         {|{"message":"build the game page","agent_type":"worker","model":"gpt-mock","reasoning_effort":"high"}|}
       ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"s1"
       ~output:{|{"agent_id":"agent-1","nickname":"Ada"}|};
     Codex_root_supply.note_tool_call feed ~call_id:"w1"
       ~namespace:(Some "multi_agent_v1") ~name:"wait_agent"
       ~arguments:{|{"targets":["agent-1"]}|} ~custom_input:None;
     let waiting_visible_at_call =
       List.mem "Waiting for agent-1|" !cells
     in
     Codex_root_supply.note_tool_output feed ~call_id:"w1"
       ~output:
         {|{"status":{"agent-1":{"completed":"game done"}},"timed_out":false}|};
     Codex_root_supply.note_tool_call feed ~call_id:"c1"
       ~namespace:(Some "multi_agent_v1") ~name:"close_agent"
       ~arguments:{|{"target":"agent-1"}|} ~custom_input:None;
     Codex_root_supply.note_tool_output feed ~call_id:"c1"
       ~output:{|{"status":"shutdown"}|};
     waiting_visible_at_call
     && List.rev !cells
        = [ "Spawned Ada [worker] (gpt-mock high)|build the game page";
            "Waiting for agent-1|";
            "Finished waiting|agent-1: Completed - game done";
            "Closed agent-1|" ]);

  (* --- unit-test surface scan (upstream 52baeae test
     assertions, semantic mapping; verdict registry in
     codex_unit_test_verdicts.ml) --- *)
  let w width = Codex_text.wrap_line (Codex_text.wrap_options width) in
  check "unit wrap trivial narrow empty"
    (w 10 "hello" = [ "hello" ]
     && w 5 "hello world" = [ "hello"; "world" ]
     && w 10 "" = [ "" ]);
  check "unit wrap leading and multiple spaces"
    (w 8 "   hello" = [ "   hello" ]
     && w 8 "hello   world" = [ "hello"; "world" ]);
  check "unit wrap hyphen and break_words false"
    (w 7 "hello-world" = [ "hello-"; "world" ]
     && Codex_text.wrap_line
          { (Codex_text.wrap_options 5) with break_words = false }
          "supercalifragilistic"
        = [ "supercalifragilistic" ]);
  check "unit wrap indents"
    (Codex_text.wrap_line
       { (Codex_text.wrap_options 8) with
         initial_indent = "- "; subsequent_indent = "  " }
       "hello world foo"
     = [ "- hello"; "  world"; "  foo" ]
     && Codex_text.wrap_line
          { (Codex_text.wrap_options 4) with
            initial_indent = ">>>>"; subsequent_indent = "--" }
          "hello"
        = [ ">>>>h"; "--el"; "--lo" ]);
  check "unit wrap wide unicode"
    (let e = "\xf0\x9f\x98\x80" in
     w 4 (e ^ e ^ e) = [ e ^ e; e ]);
  check "unit table_detect segments and delimiter"
    (let open Codex_markdown in
     split_table_row "| A | B | C |" = [ "A"; "B"; "C" ]
     && split_table_row "A | B | C" = [ "A"; "B"; "C" ]
     && split_table_row "A | B | C |" = [ "A"; "B"; "C" ]
     && split_table_row "| A | B | C" = [ "A"; "B"; "C" ]
     && split_table_row "| only |" = [ "only" ]
     && split_table_row "| A \\| B | C |" = [ "A \\| B"; "C" ]
     && split_table_row "| | |" = [ ""; "" ]
     && List.for_all is_table_delimiter_segment
          [ "---"; ":---"; "---:"; ":---:"; ":-------:" ]
     && not
          (List.exists is_table_delimiter_segment
             [ ""; "--"; "abc"; ":--" ])
     && is_table_separator "| --- | --- |"
     && is_table_separator "|:---:|---:|"
     && is_table_separator "--- | --- | ---"
     && not (is_table_separator "| A | B |")
     && not (is_table_separator "| -- | -- |")
     && Codex_streaming_chunking_holdback.is_table_separator
          "| --- | --- |"
     && not
          (Codex_streaming_chunking_holdback.is_table_separator
             "| -- | -- |"));
  check "unit slash_command upstream five"
    (let cmd name = Codex_slash.of_string name in
     (match cmd "stop" with
      | Some c -> c.command = "stop"
      | None -> false)
     && (match cmd "clean" with
         | Some c -> c.command = "stop"
         | None -> false)
     && (match cmd "pet" with
         | Some c -> c.command = "pets"
         | None -> false)
     && (match cmd "approve" with
         | Some c -> c.variant = "AutoReview" && c.command = "approve"
         | None -> false)
     && List.for_all
          (fun name ->
            match cmd name with
            | Some c -> Codex_slash.available_during_task c
            | None -> false)
          [ "goal"; "ide"; "title"; "statusline"; "raw"; "app" ]
     && (match cmd "raw" with
         | Some c ->
             c.available_in_side_conversation
             && c.supports_inline_args
         | None -> false));
  check "unit paste_burst upstream five"
    (let open Codex_paste_burst in
     let pb, d = on_plain_char empty ~now_ms:0 'a' in
     let _, flushed = flush_if_due pb ~now_ms:10 in
     let pb2, d2 = on_plain_char pb ~now_ms:1 'b' in
     let pb2 = append_char_to_buffer pb2 ~now_ms:1 'b' in
     let pb3, flushed2 = flush_if_due pb2 ~now_ms:11 in
     let _, before_modified = flush_before_modified_input pb in
     let pb4, grab =
       decide_begin_buffer empty ~now_ms:0 ~before:"ab" ~retro_chars:2
     in
     let pb5, grab2 =
       decide_begin_buffer empty ~now_ms:0 ~before:"a b" ~retro_chars:2
     in
     d = Hold_first_char && flushed = Typed 'a'
     && d2 = Begin_buffer_from_pending
     && flushed2 = Paste "ab"
     && enter_is_newline pb3 ~now_ms:11
     && not (enter_is_newline pb3 ~now_ms:122)
     && before_modified = Some "a"
     && grab = None && not (is_active pb4)
     && grab2 = Some (1, " b") && is_active pb5
     && paste_burst_active_idle_timeout_ms = 8);
  check "unit streaming chunking upstream nine"
    (let open Codex_streaming_chunking_holdback in
     let snap q age = { queued_lines = q; oldest_age_ms = age } in
     let decide p q age now = chunking_decide p (snap q age) now in
     let _, d = decide chunking_policy_new 1 (Some 10) 0 in
     let _, d_depth = decide chunking_policy_new 8 (Some 10) 0 in
     let _, d_age = decide chunking_policy_new 2 (Some 120) 0 in
     let p, _ = decide chunking_policy_new 9 (Some 10) 0 in
     let _, d_severe = decide p 64 (Some 10) 5 in
     let _, d_batch = decide chunking_policy_new 512 (Some 400) 0 in
     let p, d_pre = decide p 2 (Some 40) 200 in
     let _, d_post = decide p 2 (Some 40) 460 in
     let p, _ = decide chunking_policy_new 9 (Some 10) 0 in
     let _, d_idle = decide p 0 None 20 in
     let p, _ = decide chunking_policy_new 8 (Some 20) 0 in
     let p, d_drained = decide p 0 None 20 in
     let _, d_held = decide p 8 (Some 20) 120 in
     let _, d_reentered = decide p 8 (Some 20) 320 in
     let _, d_severe_reenter = decide p 64 (Some 20) 120 in
     d.mode = Smooth && not d.entered_catch_up
     && d.drain_plan = Single
     && d_depth.mode = Catch_up && d_depth.entered_catch_up
     && d_depth.drain_plan = Batch 8
     && d_age.mode = Catch_up && d_age.drain_plan = Batch 2
     && d_severe.drain_plan = Batch 64
     && d_batch.drain_plan = Batch 512
     && d_pre.mode = Catch_up && d_post.mode = Smooth
     && d_post.drain_plan = Single
     && d_idle.mode = Smooth && d_idle.drain_plan = Single
     && d_drained.mode = Smooth && d_held.mode = Smooth
     && d_held.drain_plan = Single
     && d_reentered.mode = Catch_up
     && d_reentered.drain_plan = Batch 8
     && d_severe_reenter.mode = Catch_up
     && d_severe_reenter.drain_plan = Batch 64);
  check "unit composer history dup search case"
    (let c = Codex_composer.create () in
     let c = Codex_composer.record_history c "" in
     let c = Codex_composer.record_history c "hello" in
     let c = Codex_composer.record_history c "hello" in
     let c = Codex_composer.record_history c "world" in
     let c2 = Codex_composer.create () in
     let c2 =
       List.fold_left Codex_composer.record_history c2
         [ "git status"; "cargo test"; "git status"; "cargo fmt";
           "git diff" ]
     in
     let c3 =
       Codex_composer.record_history (Codex_composer.create ())
         "Build Release"
     in
     c.history = [ "world"; "hello" ]
     && Codex_composer.hs_matches c2 "git"
        = [ "git diff"; "git status" ]
     && Codex_composer.hs_matches c3 "release"
        = [ "Build Release" ]);
  check "unit textarea insert replace cursor"
    (let open Codex_textarea in
     let t = { (of_text "hello") with cursor = 5 } in
     let t = insert t "!" in
     let t = replace_range t 0 0 "X" in
     let t2 = { t with cursor = 1 } in
     let t2 = replace_range t2 8 8 "Y" in
     let a = { (of_text "abcd") with cursor = 1 } in
     let a = replace_range a 2 3 "Z" in
     let b = { (of_text "abcd") with cursor = 2 } in
     let b = replace_range b 1 3 "Q" in
     let c = { (of_text "abcd") with cursor = 4 } in
     let c = replace_range c 0 1 "AA" in
     t.text = "Xhello!" && t.cursor = 7
     && t2.text = "Xhello!Y" && t2.cursor = 1
     && a.text = "abZd" && a.cursor = 1
     && b.text = "aQd" && b.cursor = 2
     && c.text = "AAbcd" && c.cursor = 5);
  check "unit textarea delete grapheme element"
    (let open Codex_textarea in
     let d = { (of_text "abc") with cursor = 1 } in
     let d = delete_backward d in
     let d = delete_backward d in
     let d = { d with cursor = 1 } in
     let d = delete_forward d in
     let thai = "\xe0\xb8\x97\xe0\xb8\xb5\xe0\xb9\x88" in
     let thai1 = delete_backward (of_text thai) in
     let thai2 = delete_backward thai1 in
     let decomposed = delete_backward (of_text "e\xcc\x81") in
     let el = insert_element (of_text "a") Mention_chip "<element>" in
     let el = insert el "b" in
     let el = { el with cursor = 1 } in
     let el = delete_forward el in
     d.text = "b" && d.cursor = 1
     && thai1.text = "\xe0\xb8\x97\xe0\xb8\xb5"
     && thai2.text = "\xe0\xb8\x97"
     && decomposed.text = ""
     && el.text = "ab" && el.cursor = 1
     && (let t =
           replace_range
             { (of_text "\xe4\xbd\xa0") with cursor = 0 } 1 1 "A"
         in
         t.text = "A\xe4\xbd\xa0" && t.cursor = 1));
  check "unit keymap parse upstream"
    (let parse = Codex_keymap.parse_spec in
     let ok spec modifiers key =
       parse spec = Ok { Codex_keymap.modifiers; key }
     in
     ok "f1" "plain" "F1" && ok "f24" "plain" "F24"
     && Result.is_error (parse "f25")
     && List.for_all
          (fun (spec, key) -> ok spec "plain" key)
          [ ("tab", "Tab"); ("backspace", "Backspace");
            ("esc", "Esc"); ("delete", "Delete"); ("up", "Up");
            ("down", "Down"); ("left", "Left"); ("right", "Right");
            ("home", "Home"); ("end", "End");
            ("page-up", "PageUp"); ("page-down", "PageDown");
            ("space", " "); ("minus", "-") ]
     && Result.is_error (parse "ctrl")
     && Result.is_error (parse "ff")
     && ok "alt-minus" "alt" "-" && ok "alt--" "alt" "-"
     && ok "-" "plain" "-"
     && Codex_keymap.is_bound "app" "toggle_raw_output" "alt" "r"
     && (match Codex_keymap.bindings_for "composer" "submit" with
         | b :: _ -> b.key = "Enter" || b.key = "enter"
         | [] -> false));
  check "unit elicitation notes and other answers"
    (let open Codex_elicitation_surface in
     let request =
       { request_questions =
           [ { question_id = "q1"; question_header = "Pick";
               question_text = "Pick one"; question_is_other = true;
               question_is_secret = false;
               question_options =
                 [ { option_label = "Option 1";
                     option_description = "" };
                   { option_label = "Option 2";
                     option_description = "" } ] } ];
         request_is_blocking = true }
     in
     let key state code = handle_key state (Codex_key.plain code) in
     let type_text state text =
       String.fold_left
         (fun state c ->
           match key state (Codex_key.Char c) with
           | Continue state -> state
           | _ -> state)
         state text
     in
     let run keys =
       List.fold_left
         (fun outcome code ->
           match outcome with
           | Continue state -> key state code
           | other -> other)
         (Continue (create request)) keys
     in
     let selected_notes =
       match run [ Codex_key.Down; Codex_key.Tab ] with
       | Continue state ->
           key (type_text state "Notes") Codex_key.Enter
       | other -> other
     in
     let other_notes =
       match
         run [ Codex_key.Down; Codex_key.Down; Codex_key.Enter ]
       with
       | Continue state ->
           key (type_text state "Custom") Codex_key.Enter
       | other -> other
     in
     (match selected_notes with
      | Submit
          [ { answer_id = "q1";
              answer_values =
                [ "Option 2"; "user_note: Notes" ] } ] -> true
      | _ -> false)
     && (match other_notes with
         | Submit
             [ { answer_id = "q1";
                 answer_values =
                   [ "None of the above";
                     "user_note: Custom" ] } ] -> true
         | _ -> false));
  check "unit exec truncate preview parsed labels"
    (Codex_exec_cell.truncate_output ~max_lines:5
       "1\n2\n3\n4\n5\n6\n7"
     = [ "1"; "2";
         "\xe2\x80\xa6 +3 lines (^t to view transcript)"; "6"; "7" ]
     && Codex_exec_cell.preview_output "1\n2\n3\n4\n5"
        = [ "3"; "4"; "5"; "    + 2 lines (^t to expand)" ]
     && Codex_exec_cell.parsed_label "ls -la src"
        = Some ("List", "src")
     && Codex_exec_cell.parsed_label "cat src/main.rs"
        = Some ("Read", "main.rs")
     && Codex_exec_cell.parsed_label "grep needle src"
        = Some ("Search", "needle in src")
     && Codex_exec_cell.parsed_label "cargo test" = None);
  check "unit fuzzy rank fold nomatch"
    (List.map (fun (c, _, _) -> c)
       (Codex_fuzzy_match.rank "mod"
          [ "model"; "memories"; "theme"; "mold" ])
     = [ "model"; "mold" ]
     && Codex_fuzzy_match.fuzzy_match "Model" "mod" <> None
     && Codex_fuzzy_match.fuzzy_match "model" "xyz" = None
     && Codex_fuzzy_match.fuzzy_match "model" ""
        = Some ([], Codex_fuzzy_match.i32_max));
  check "body mention codec upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_mention_history_codec.upstream_tests);
  check "body composer history upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_composer_history_recall.upstream_tests);
  check "body streaming chunking upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_streaming_chunking_policy.upstream_tests);
  check "body table fence upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_markdown_table_fence_checks.upstream_tests);
  check "body activation guard upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_activation_key_guard.upstream_tests);
  check "body additional dirs upstream tests"
    (List.for_all (fun (_, f) -> f ())
       Codex_additional_dirs_warning.upstream_tests);
  check "body safety buffering prompt and hide"
    (let open Codex_safety_buffering_state in
     let host =
       { agent_turn_running = true; last_turn_id = Some "t1";
         safety_recourse_present = false;
         side_conversation_active = false;
         thread_id = Some "thread"; daybreak_enabled = false;
         daybreak_account_eligible = false;
         catalog_requires_daybreak = (fun _ -> false);
         model_display_name = (fun _ -> None) }
     in
     let state = safety_buffering_state_default () in
     record_safety_buffering_turn state ~turn_id:"t1" "turn";
     state.safety_buffering_prompt <- Some "prompt";
     let effects =
       on_model_safety_buffering_updated host state
         { turn_id = "t1"; show_buffering_ui = true;
           faster_model = Some "fast" }
         None
     in
     safety_buffering_is_waiting state
     && List.exists
          (function
            | Show_buffering_prompt { items; _ } ->
                List.map (fun i -> i.name) items
                = [ "Retry with a faster model";
                    "Dismiss and keep waiting"; "Learn more" ]
            | _ -> false)
          effects
     && on_model_safety_buffering_updated host state
          { turn_id = "t1"; show_buffering_ui = false;
            faster_model = None }
          None
        = [ Dismiss_view safety_buffering_prompt_view_id;
            Restore_reasoning_status_header ]
     && not (safety_buffering_is_waiting state));
  check "body interrupt queue flush and resolve"
    (let open Codex_interrupt_queue in
     let manager = interrupt_manager_new () in
     push_user_input manager
       { user_input_request_id = String_id "a" };
     push_item_completed manager { item_id = "i1" };
     let handled = ref [] in
     let handlers =
       { handle_exec_approval_now = (fun _ -> ());
         handle_apply_patch_approval_now = (fun _ -> ());
         handle_elicitation_request_now = (fun _ _ -> ());
         handle_request_permissions_now = (fun _ -> ());
         handle_request_user_input_now =
           (fun _ -> handled := "prompt" :: !handled);
         handle_queued_item_started_now = (fun _ -> ());
         handle_queued_item_completed_now =
           (fun _ -> handled := "item" :: !handled) }
     in
     flush_activity manager handlers;
     !handled = [ "item" ] && has_pending_prompt manager
     && has_item_completion manager "i1" = false
     && remove_resolved_prompt manager
          (Resolved_user_input { request_id = String_id "a" })
     && is_empty manager);
  check "body turn lifecycle question owner"
    (let open Codex_turn_lifecycle_state in
     let state = turn_lifecycle_state_new false in
     record_question_turn state
       { id = "new"; started_at = Some 200; status = In_progress };
     record_question_completion state
       { id = "old"; started_at = Some 100; status = Completed };
     question_status state "new" = Some In_progress
     && (mark_budget_limited state "new";
         take_budget_limited state "new"
         && not (take_budget_limited state "new"))
     && (start state 1000; is_running_or_admitted state)
     && (finish state; not state.agent_turn_running));
  check "body async questions reconcile"
    (let open Codex_async_question_state in
     let editor =
       { expanded = true; editor_turn_id = Some "t1";
         unanswered = [ "q1" ]; editor_submission = None;
         drafts = [];
         prune_settled_answers =
           (fun text -> !text = "settled");
         handles_key_as_editing = (fun _ -> false);
         skip_would_submit = (fun () -> false);
         navigate = (fun _ -> false);
         turn_completed = (fun _ -> true) }
     in
     let queue =
       { queued_user_messages =
           [ { text = "settled"; source = Question_answer;
               delivery = Unsent; unconfirmed = false;
               history_record = None };
             { text = "keep"; source = Other_source;
               delivery = Unsent; unconfirmed = false;
               history_record = None } ];
         rejected_steers_queue = []; rejected_steer_sources = [];
         recovered_answers = false; recovered_queue = true;
         pending_steers = []; user_turn_pending_start = false;
         submissions_paused = false }
     in
     let host =
       { blocks_direct_input = false; fork_in_progress = false;
         blocked_thread_view = false;
         question_input_enabled = true; has_active_modal = false;
         has_active_view = false; no_modal_or_popup_active = true;
         last_turn_id = Some "t1"; pending_notification = None;
         key_chord_reset_requested = false;
         protects_cloud_draft = false; cloud_input_waiting = false;
         plan_streaming_in_tui = false; persistent_turn = false;
         agent_turn_running = true;
         only_user_shell_commands_running = false;
         read_only_history = false;
         has_misalignment_policy_violation = false;
         question_esc_back = false; block_recovered_recall = false;
         thread_stream_disconnected = false;
         edit_queued_message_pressed = (fun _ -> false);
         prompt_stack_back_pressed = (fun _ -> false);
         skip_question_pressed = (fun _ -> false);
         interrupt_turn_pressed = (fun _ -> false);
         question_turn = None }
     in
     can_show_question_editor host
     && owns_questions host (Some editor) "t1"
     && needs_question_answer_history (Some editor) queue
     && (ignore
           (reconcile_recovered_answers host (Some editor) queue
              Prune_settled);
         List.map (fun m -> m.text) queue.queued_user_messages
         = [ "keep" ]));
  check "body service tier toggle and speeds"
    (let open Codex_service_tier_state in
     let preset =
       { model = "m1"; display_name = "M1"; show_in_picker = true;
         service_tiers =
           [ { tier_id = "priority"; tier_name = "Fast";
               tier_description = "fast" } ] }
     in
     let state =
       { config_service_tier = None; effective_service_tier = None;
         model_provider_id = "openai"; fast_default_opt_out = false;
         fast_mode_feature_enabled = true;
         service_tier_feature_enabled = (fun _ -> true);
         current_model_name = "m1"; accepted_effort = Some High;
         cloud_picker_selection = None; pending_cloud_model = None;
         thread_id = Some "t"; thread_params_mode = Local;
         active_mode_kind = Default_mode;
         status_account_display = Some Api_key;
         user_turn_pending_or_running = false;
         no_modal_or_popup_active = true; models = [ preset ];
         effort_before_persistent = [];
         persistent_command_description = None;
         model_display_name_for = (fun m -> m);
         resolve_effective_service_tier =
           (fun ~configured ~fast_default_opt_out:_ ~model:_
                ~models:_ -> configured);
         resolve_service_tier_update_for_core =
           (fun ~configured ~fast_default_opt_out:_ ~model:_
                ~models:_ -> Some configured) }
     in
     allows_unadvertised_speed state "flex"
     && can_toggle_fast_mode_from_keybinding state
     && (ignore (toggle_fast_mode_from_ui state);
         current_service_tier state = Some "priority")
     && (ignore (toggle_fast_mode_from_ui state);
         current_service_tier state = Some "default")
     && selected_model state = "m1");
  check "body model popup slug preservation"
    (let open Codex_model_popup_state in
     let catalog =
       { provider = Some "openai"; catalog_models = [];
         snapshot_current = true; retained_for_routing = false;
         shares_cache = true; provider_may_have_changed = false;
         affected_by_provider_edit = (fun _ -> false);
         provider_write_locked = false;
         provider_write_blocks = false }
     in
     let state =
       { config_model_provider_id = "openai";
         thread_params_mode = Codex_service_tier_state.Local;
         thread_id = Some "t"; backend = None;
         provider_revision = 0; model_popup_request_id = Some "r1";
         daybreak_refresh_pending = false;
         pending_safety_rewrite = None;
         cloud_picker_selection_present = false;
         present_views = [ (model_selection_view_id, 1) ];
         active_view_id = Some model_selection_view_id;
         model_popup_model_ids = [ "a"; "b" ];
         daybreak_enabled = false;
         restrict_model_picker_to_luna_reserve = false;
         daybreak_uses_api_key_auth = false;
         daybreak_account_eligible = false;
         current_model_name = "a"; persistent_models = [];
         catalog; new_request_id = (fun () -> "r2") }
     in
     let params =
       { view_id = Some model_selection_view_id; header = "h";
         items = []; initial_selected_idx = None }
     in
     ignore (show_model_selection_view state [ "b"; "a" ] params);
     params.initial_selected_idx = Some 0
     && fst (on_models_loaded state "stale" (Ok [])) = false
     && model_picker_unavailable state = None);
  check "body composer edit history undo redo"
    (let open Codex_composer_edit_history in
     let draft text =
       { text; cursor = String.length text; text_elements = [];
         mention_ranges = []; local_image_paths = [];
         remote_image_urls = []; mention_bindings = [];
         pending_pastes = [] }
     in
     let history = edit_history_default () in
     history.undo <- [ draft "a" ];
     (match step history Undo (fun () -> draft "ab") with
      | Some snapshot -> snapshot.text = "a"
      | None -> false)
     && (match step history Redo (fun () -> draft "a") with
         | Some snapshot -> snapshot.text = "ab"
         | None -> false)
     && history_bytes (draft "abc") = 3
     && max_undo_steps = 64);
  check "body composer layout footer allocation"
    (let open Codex_composer_layout_rows in
     let layout = footer_layout_new (Some 16) 2 1 in
     let rows = allocate layout 4 2 in
     rows.status + rows.hints <= 4 && rows.hints >= 1
     && status_bounds layout 40 4 = (38, status_budget layout 4)
     && cols_with_margin = 3);
  check "body bottom pane view defaults"
    (let open Codex_bottom_pane_view_contract in
     let view = default_view () in
     view.presentation () = Inline
     && not (view.accepts_input_when_disconnected ())
     && view.try_consume_approval_request { approval_id = "x" }
        = Some { approval_id = "x" }
     && view.on_ctrl_c () = Not_handled);
  check "body effort status transition"
    (let open Codex_effort_status_line_transition in
     let transition =
       transition_new Max
         (hyperlink_line_of_line (Codex_style.plain_line "status"))
         ~default_bg:(Some (0, 0, 0))
         ~default_fg:(Some (255, 255, 255))
         ~best_color:(fun rgb -> Codex_style.Rgb rgb)
     in
     total_ms = 2500
     && (match
           render_line transition
             (Some
                (hyperlink_line_of_line
                   (Codex_style.plain_line "new")))
             20 0
         with
         | Some frame -> line_width frame.line <= 20
         | None -> false)
     && not (is_finished transition)
     && ease_out_cubic 1.0 = 1.0);
  check "body shortcut hud grid"
    (let open Codex_shortcut_hud_layout in
     let hud =
       hud_new ~accent:Codex_style.Blue
         ~secondary:Codex_style.default_style "Keys"
         (List.init 6 (fun i ->
              Codex_style.plain_line
                (Printf.sprintf "k%d label" i)))
         [ Codex_style.plain_line "Esc cancel" ]
     in
     column_count 70 2 = 2
     && List.length (body_lines hud 70) = 4
     && desired_height hud 70 > 4);
  check "body app history ui dedupe and clear"
    (let open Codex_app_history_ui in
     let state =
       { transcript_cells = []; has_emitted_history_lines = true;
         overlay_present = true;
         initial_history_replay_buffer = false;
         deferred_history_lines = [];
         scrollback_has_older_history = true;
         backtrack_render_pending = true;
         skill_load_warnings = [ "w" ]; warning_dismissed = [];
         warning_synced_cells = Some 1;
         usage_history_insertion_blocked = false;
         pending_rate_limit_reset_hint = None;
         model_display_name = "m"; current_reasoning_effort = None;
         cwd = "/tmp"; yolo_mode = false;
         codex_cli_version = "0"; history_render_mode = "native";
         only_local_environments = true; ssh_session = false;
         thread_params_mode = Embedded }
     in
     let output =
       { overlay_transcript = false; redraw = false;
         print_cell = None; native_width = None;
         native_inserted = [] }
     in
     let notice =
       { kind = Deprecation_notice "n"; image_linked = false }
     in
     ignore (insert_history_cell state output notice);
     ignore
       (insert_history_cell state output
          { kind = Deprecation_notice "n"; image_linked = false });
     List.length state.transcript_cells = 1
     && powershell_single_quoted_string "a'b" = "'a''b'"
     && (ignore (reset_app_ui_state_after_clear state);
         state.transcript_cells = []
         && not state.has_emitted_history_lines));
  check "body markdown kv records"
    (let open Codex_markdown_table_key_value in
     let cell text =
       { lines =
           [ { line = Codex_style.plain_line text;
               hyperlinks = []; record_row = None } ] }
     in
     should_render_records
       [ [ cell "averylongtoken" ] ] [ 4 ]
       [ { kind = Compact } ]
     && (let lines =
           render_records [ cell "Name" ]
             [ [ cell "value" ]; [ cell "other" ] ]
             [ { kind = Compact } ] (Some 40)
             Codex_style.default_style Codex_style.default_style
         in
         List.length lines = 3
         && (List.nth lines 0).record_row = Some 1
         && (List.nth lines 2).record_row = Some 2));
  check "body style semantic surface"
    (let open Codex_style_semantic_surface in
     let env =
       { default_bg = Some (0, 0, 0);
         default_fg = Some (255, 255, 255);
         level = Codex_style.True_color;
         stdout_level = Codex_style.True_color;
         themed_accent = None }
     in
     accent_color env = Codex_style.Rgb Codex_style.ui_accent
     && (table_separator_style env).fg
        = Some (Codex_style.Rgb (51, 51, 51))
     && (selection_style env).bg <> None
     && hover_foreground env
          (Codex_style.Rgb Codex_style.ui_accent)
          (Codex_style.Rgb (0, 0, 0))
        <> None);
  check "body textarea vim objects and counts"
    (let open Codex_textarea_vim_objects in
     let buf = { text = "foo(bar baz) 'qux'"; cursor_pos = 6; elements = [] } in
     text_object_range buf Parentheses Inner = Some (4, 11)
     && text_object_range buf Word Around = Some (4, 8)
     && (let counts = vim_counts_default () in
         push_digit counts ~now_ms:0 ~modifiers_none:true '0' = false
         && push_digit counts ~now_ms:0 ~modifiers_none:true '1'
         && push_digit counts ~now_ms:0 ~modifiers_none:true '2'
         && counts_value counts ~now_ms:0 = 12
         && counts_value counts ~now_ms:20000 = 1));
  check "body textarea core state"
    (let open Codex_textarea_core_state in
     let ta = new_single_line () in
     set_text_with_elements ta "a\nb [Image #1]" [ (4, 14) ];
     ta.text = "a b [Image #1]"
     && (set_vim_enabled ta true; is_vim_normal_mode ta
         && keymap_context ta = VimNormal
         && vim_mode_label ta = Some "Normal")
     && text_for_display "a\tb" = "a b"
     && edit_offset (5, 5) (0, 2) 4 = Some 2
     && edit_offset (1, 3) (2, 4) 1 = None);
  check "body textarea mouse wrap search"
    (let open Codex_textarea_mouse_wrap in
     visible_prefix "a  b" 2 = "a  "
     && is_breakable_space_cp 0x20
     && not (is_breakable_space_cp 0xa0)
     && matching_ranges "abab" "ab" = [ (0, 2); (2, 4) ]
     && apply_vim_search ~text:"x ab y ab" ~cursor:0
          ~is_target:(fun _ -> true)
          { text = "ab"; direction = Forward } None
        = Move_cursor 2);
  check "body composer draft attachments"
    (let open Codex_composer_draft_attachments in
     let st = attachment_state_default () in
     ignore (set_remote_image_urls st [ "u1" ]);
     ignore (reset_local_images st [ "/tmp/a.png" ]);
     (List.hd st.local_images).placeholder = "[Image #2]"
     && find_next_mention_token_range "mail a@b @sample x" "@sample" 0
        = Some (9, 16)
     && (for_recall "  /help" true).literal_slash = Some 2
     && no_shell.literal_bang);
  check "body composer inline status warning"
    (let open Codex_composer_inline_status in
     let state = popup_state_default () in
     state.active <- Popup_command 5;
     is_above_composer state.active
     && required_height state.active 80 2 = 7
     && before_warning { x = 0; y = 0; width = 40; height = 1 }
          (Some { x = 30; y = 0; width = 10; height = 1 })
        = { x = 0; y = 0; width = 28; height = 1 });
  check "body composer hints mouse register"
    (let open Codex_composer_hints_mouse in
     let hints = hints_default () in
     hints_add hints Shell [ "shell" ];
     hints_add hints Action [ "tab to queue message"; "tab queue" ];
     desired_rows hints 12 = 2
     && Array.length dots = 8
     && agents_navigation_hint_for ~vim_move_left_keys:[ "h" ]
          (fun k -> k = "h")
        = Some "h");
  check "body composer config catalog"
    (let open Codex_composer_config_catalog in
     parent_owned_command_is_allowed "status" ""
     && not (parent_owned_command_is_allowed "status" "x")
     && parent_owned_command_is_allowed "export" "x"
     && (config_plain_text ()).popups_enabled = false
     && (let c =
           new_with_config ~has_input_focus:true
             ~enhanced_keys_supported:true ~placeholder_text:""
             ~disable_paste_burst:false (config_default ())
         in
         set_plugins_command_enabled c true;
         c.plugins_command_enabled && take_effects c = [ Sync_popups ]));
  check "body resume pagination catalog"
    (let open Codex_resume_picker_pagination in
     let catalog = thread_catalog_default () in
     let first = begin_page catalog "local" Store_default in
     first <> None && begin_page catalog "local" Store_default = None
     && catalog_next_cursor catalog [] = Some Sources_pending
     && (areas { x = 0; y = 0; width = 80; height = 24 }).list.height
        = 14
     && min_list_rows = 6);
  check "body resume archive preview"
    (let open Codex_resume_picker_archive_preview in
     max_transcript_preview_lines = 6
     && append_transcript_preview_text [] User "a\n\nb"
          ~rewrite_assistant:Fun.id
        = [ { speaker = User; text = "b" };
            { speaker = User; text = "a" } ]
     && scan_legacy_transcript_preview ~file_len:10 [ Rolled_back ]
          ~rewrite_assistant:Fun.id
        = None);
  check "body resume surface footer time"
    (let open Codex_resume_picker_surface in
     format_relative_time 1000 (Some 940) = "1m ago"
     && format_relative_time_long 1000 999 = "1 second ago"
     && filter_mode_label Repo = "Repo"
     && list_viewport_width 80 = 76
     && parse_timestamp_str "1970-01-01T00:01:00Z" = Some 60
     && format_timestamp 60 Twenty_four_hour = "1970-01-01 00:01:00");
  check "body textarea editing surface"
    (let module Core = Codex_textarea_core_state in
     let module Edit = Codex_textarea_editing_surface in
     let ta = Core.new_textarea () in
     Core.set_text_clearing_elements ta "hello world";
     Edit.set_cursor ta 5;
     Edit.beginning_of_current_line ta = 0
     && Edit.end_of_current_line ta = 11
     && (Edit.replace_range_raw ta (5, 5) ",";
         ta.Core.text = "hello, world"
         && ta.Core.cursor_pos = 6));
  check "body composer draft submission"
    (let module Sub = Codex_composer_draft_submission in
     let c = Sub.composer_default () in
     Sub.set_text_content c "draft [paste]" [] [];
     Sub.current_text c = "draft [paste]"
     && Sub.recommended_paste_flush_delay () = 9
     && Sub.max_user_input_text_chars = 1048576
     && (Sub.set_pending_pastes c
           [ ("[paste]", "body"); ("[gone]", "x") ];
         (Sub.snapshot_draft c).Sub.pending_pastes
         = [ ("[paste]", "body") ]));
  check "body composer popup render"
    (let module Pop = Codex_composer_popup_render in
     let module Sub = Codex_composer_draft_submission in
     let c = Sub.composer_default () in
     let mode = ref "normal" in
     let key =
       { Pop.code = "char:?"; modifiers = []; kind = `Press }
     in
     Pop.handle_empty_prompt_shortcut c key
       ~shortcut_overlay_visible:false
       ~reset_footer_mode:(fun () -> mode := "normal")
       ~set_footer_mode:(fun next -> mode := next)
       ~handle_agents_navigation:(fun _ -> false)
       ~toggle:(fun _ -> Some "shortcuts")
     && !mode = "shortcuts");
  check "body resume picker run state"
    (let module Run = Codex_resume_picker_run_state in
     let module Surface = Codex_resume_picker_surface in
     let state =
       Run.picker_state_new "local" Surface.Any false None
         Surface.Resume_action
     in
     Run.allocate_search_token state = 1
     && Run.allocate_search_token state = 2
     && Run.active_cwd_filter state = None);
  check "body resume picker row render"
    (let module Row = Codex_resume_picker_row_render in
     (Row.selection_marker true false).Row.text = "› "
     && (Row.selection_marker false true).Row.text = "  "
     && Row.label_width = 10
     && Row.line_width (Row.more_line "more") = 4);
  check "body bottom pane view stack"
    (let module Stack = Codex_bottom_pane_view_stack in
     let module Catalog = Codex_composer_config_catalog in
     let pane =
       Stack.new_with_composer_config
         { Stack.app_event_tx = 1; frame_requester = 2;
           has_input_focus = true;
           enhanced_keys_supported = true;
           placeholder_text = ""; disable_paste_burst = false;
           animations_enabled = true;
           effects = { Stack.effort = true; shimmer = true };
           skills = None }
         (Catalog.config_default ())
     in
     let confirmation =
       Stack.view_new
         ~view_id:Stack.session_confirmation_view_id ()
     in
     Stack.push_view pane confirmation;
     Stack.push_view pane (Stack.view_new ~view_id:"next" ());
     Stack.active_view_id pane = Some "next"
     && List.length pane.Stack.view_stack = 1
     && pane.Stack.prompt_needs_redraw
     && Stack.prompt_delay_remaining pane 500 = None
     && (Stack.record_composer_activity_at pane 1000;
         Stack.prompt_delay_remaining pane 1500 = Some 500));
  check "body bottom pane delayed prompts"
    (let module Stack = Codex_bottom_pane_view_stack in
     let module Catalog = Codex_composer_config_catalog in
     let pane =
       Stack.new_with_composer_config
         { Stack.app_event_tx = 1; frame_requester = 2;
           has_input_focus = true;
           enhanced_keys_supported = true;
           placeholder_text = ""; disable_paste_burst = false;
           animations_enabled = true;
           effects = { Stack.effort = true; shimmer = true };
           skills = None }
         (Catalog.config_default ())
     in
     pane.Stack.delayed_approval_requests <-
       [ { Stack.request = "a"; features = [] };
         { Stack.request = "b"; features = [] };
         { Stack.request = "c"; features = [] } ];
     Stack.record_composer_activity_at pane 0;
     Stack.maybe_show_delayed_prompts_at pane 500;
     pane.Stack.view_stack = []
     && (Stack.maybe_show_delayed_prompts_at pane 1500;
         match Stack.active_view pane with
         | Some modal ->
             modal.Stack.queued_approvals = [ "b"; "c" ]
         | None -> false));
  check "body bottom pane render dispatch"
    (let module Stack = Codex_bottom_pane_view_stack in
     let module Disp = Codex_bottom_pane_render_dispatch in
     let module Catalog = Codex_composer_config_catalog in
     let pane =
       Stack.new_with_composer_config
         { Stack.app_event_tx = 1; frame_requester = 2;
           has_input_focus = true;
           enhanced_keys_supported = true;
           placeholder_text = ""; disable_paste_burst = false;
           animations_enabled = true;
           effects = { Stack.effort = true; shimmer = true };
           skills = None }
         (Catalog.config_default ())
     in
     Stack.set_task_running pane true;
     let running = Stack.status_indicator_visible pane in
     Stack.set_task_running pane false;
     running
     && not (Stack.status_indicator_visible pane)
     && Disp.dismiss_view_by_id pane "missing" = false
     && (match
           Disp.renderable_for_views pane
             (Disp.render_options_default ()) []
         with
         | Disp.Plan_column rows ->
             List.exists
               (fun (_, row) -> row = Disp.Row_composer)
               rows
         | _ -> false));
  check "body highlight theme surface"
    (let module H = Codex_highlight_theme_surface in
     H.convert_syntect_color { H.r = 1; g = 0; b = 0; a = 0 }
     = Some H.Red
     && H.convert_syntect_color { H.r = 9; g = 9; b = 9; a = 1 }
        = None
     && H.exceeds_highlight_limits (512 * 1024 + 1) 1
     && List.length H.builtin_theme_names = 32);
  check "body stream controller core"
    (let module S = Codex_stream_controller_core in
     let controller =
       S.stream_controller_new (Some 80) "/work" S.Rich None
     in
     ignore (S.push controller "hello\nwor");
     S.current_tail_lines controller = [ "wor" ]
     && S.queued_lines controller = 1
     && (match S.on_commit_tick controller with
         | Some cell, true -> cell.S.cell_lines = [ "hello" ]
         | _ -> false));
  check "body wrapping url surface"
    (let module W = Codex_wrapping_url_surface in
     W.text_contains_url_like "see https://example.com/a-b now"
     && W.text_has_mixed_url_and_non_url_tokens
          "see https://example.com/a-b now"
     && not (W.text_contains_url_like "src/main.rs here")
     && W.wrap_ranges_trim "aa bb cc" (W.options_new 5)
        = [ (0, 5); (6, 8) ]);
  check "body diff render surface"
    (let module D = Codex_diff_render_surface in
     D.calculate_add_remove_from_diff
       "@@ -1,2 +1,2 @@\n-a\n+b\n c\n"
     = (1, 1)
     && D.line_number_width 100 = 3
     && (match
           D.push_wrapped_diff_line_with_style_context 1 D.Insert
             "x" 20 1
             { D.theme = D.Dark; color_level = D.Ansi16;
               diff_backgrounds = { D.add = None; del = None } }
         with
         | [ _ ] -> true
         | _ -> false));
  check "body list selection surface"
    (let module L = Codex_list_selection_surface in
     L.popup_content_width 44 = 40
     && L.side_by_side_layout_widths 100 (L.Fixed 30) 10
        = Some (68, 30)
     && L.side_by_side_layout_widths 60 (L.Fixed 30) 10 = None);
  check "body list selection navigation"
    (let module L = Codex_list_selection_surface in
     let item name =
       { (L.selection_item_default name) with
         L.search_value = Some name }
     in
     let view =
       L.list_selection_view_new
         { L.selection_view_params_default with
           L.items = [ item "alpha"; item "beta" ];
           is_searchable = true }
         L.list_keymap_default
     in
     L.set_search_query view "bet";
     L.selected_index view = Some 1);
  check "body markdown table render"
    (let module T = Codex_markdown_table_render in
     T.alignments_to_pipe_delimiter
       [ T.Align_left; T.Align_center; T.Align_right ]
     = "|:---|:---:|---:|"
     && T.looks_like_html_content "<div>x</div>"
     && T.looks_like_html_label_line "HTML block:");
  check "body markdown render writer"
    (let module M = Codex_markdown_render_writer in
     let lines =
       M.render_markdown_lines_with_width_and_cwd
         "# Title\n\n- one\n- [x] done\n" (Some 40) None
     in
     List.exists
       (fun line ->
         M.line_text line.Codex_markdown_table_render.hl_line = "# Title")
       lines);
  check "body keymap chord context surface"
    (let module C = Codex_keymap_chord_context_surface in
     let module K = Codex_keymap_chords_leader in
     C.first_dispatch_function_key = 25
     && C.last_dispatch_function_key = 255
     && C.contains_action
          (C.with_composer_submit (C.context_set_of K.Composer))
          { K.context = K.Composer; action = "submit" }
     && C.normalize_chord_binding (C.ctrl (C.Char '7'))
        = C.ctrl (C.Char '/')
     && (match
           C.dispatch_binding
             { K.context = K.Global; action = "change_host" }
         with
         | Some b -> C.is_dispatch_token b
         | None -> false));
  check "body keymap runtime surface"
    (let module R = Codex_keymap_runtime_surface in
     let module C = Codex_keymap_chord_context_surface in
     List.length R.app_keymap_fields = 32
     && R.primary_binding
          [ C.plain (C.Char 'a'); C.plain (C.F 30) ]
        = Some (C.plain (C.Char 'a'))
     && R.parse_bindings
          ~parse_keybinding:(fun s ->
            if s = "ctrl-a" then Some (C.ctrl (C.Char 'a'))
            else None)
          [ "ctrl-a"; "ctrl-x ctrl-t"; "ctrl-a" ] "tui.keymap"
        = Ok [ C.ctrl (C.Char 'a') ]);
  check "body approval overlay surface"
    (let module A = Codex_approval_overlay_surface in
     A.network_approval_command_target [ "network-access"; "h:1" ]
     = Some "h:1"
     && A.format_additional_permissions_rule
          { A.network_enabled = Some true;
            file_system_entries =
              Some
                [ { A.entry_path = A.Fs_path "/tmp/x";
                    entry_access = A.Access_read } ] }
        = Some "network; read `/tmp/x`"
     && A.command_decision_to_review_decision A.Command_cancel
        = A.Review_abort);
  check "body selection popup common surface"
    (let module P = Codex_selection_popup_common_surface in
     P.menu_surface_padding_height = 2
     && P.compute_item_window_start
          [ P.generic_display_row_default "a";
            P.generic_display_row_default "b";
            P.generic_display_row_default "c" ]
          { P.scroll_top = 0; selected_idx = Some 2 } 2
        = 1
     && P.should_wrap_name_in_column
          { (P.generic_display_row_default "x") with
            P.row_wrap_indent = Some 2;
            row_description = Some "d" });
  check "body onboarding screen surface"
    (let module O = Codex_onboarding_screen_surface in
     let screen =
       { O.steps =
           [ O.Step_welcome O.Step_complete;
             O.Step_gov_cloud_guidance false;
             O.Step_welcome O.Step_in_progress ];
         remote_trust_key = None; is_done = false;
         should_exit = false }
     in
     List.length (O.current_steps screen) = 2
     && O.escape_project_key "a\"b\\c" = "a\\\"b\\\\c");
  check "body onboarding auth surface"
    (let module A = Codex_onboarding_auth_surface in
     A.api_key_disabled_message = "API key login is disabled."
     && A.option_is_alternative A.Option_api_key
     && not (A.option_is_alternative A.Option_chatgpt)
     && A.device_code_is_showing_copyable_auth
          { A.device_request_id = "r"; device_login_id = None;
            verification_url = Some "https://x";
            user_code = Some "1234" });
  check "body slash dispatch surface"
    (let module D = Codex_slash_dispatch_surface in
     D.side_slash_command_unavailable_hint
     = "Press Ctrl+C to return to the main thread first."
     && D.raw_usage = "Usage: /raw [on|off]"
     && (D.command "goal").D.command_name = "goal");
  check "body app event routing surface"
    (let module R = Codex_app_event_routing_surface in
     R.thread_event_channel_capacity = 32768
     && R.active_turn_interrupt_race ~method_name:"turn/interrupt"
          ~message:"expected active turn id a but found b"
        = Some "b"
     && R.normalize_paste "a\r\nb\rc" = "a\nb\nc"
     && R.is_saved_rollout ~is_file:true ~len:1);
  check "body app server session surface"
    (let module S = Codex_app_server_session_surface in
     S.workspace_display (Some " ws ") (Some "acct")
     = Some "ws (acct)"
     && S.sandbox_mode_from_permission_profile S.Profile_disabled
        = Some S.Sandbox_danger_full_access
     && S.remove_permission_config_overrides
          (Some [ ("permissions", "x") ])
        = None
     && S.reasoning_summary_from_config ~configured_summary:None
          ~provider_is_openai:true
        = Some "auto");
  check "body footer surface"
    (let module F = Codex_footer_surface in
     F.footer_context_gap_cols = 1
     && F.esc_hint_mode F.Composer_empty false = F.Esc_hint
     && F.reset_mode_after_activity F.History_search = F.Composer_empty
     && F.line_text
          (Option.value
             (F.goal_status_indicator_line (Some (F.Goal_active None)))
             ~default:[])
        = "Pursuing goal"
     && F.right_aligned_x { F.x = 0; y = 0; width = 20; height = 1 } 5
        = Some 13);
  check "body sparkle surface"
    (let module S = Codex_sparkle_surface in
     S.is_sparkle_model "gpt-6.3-astra"
     && not (S.is_sparkle_model "gpt-6.2-sol")
     && S.frame_tick_ms = 150 && S.idle_timeout_ms = 15_000);
  check "body tool lifecycle surface"
    (let module T = Codex_tool_lifecycle_surface in
     T.completes_pending_mcp_call
       { T.state_default with
         mcp_calls =
           [ ( "c1",
               { T.pending_turn_id = "t1"; pending_group = None;
                 pending_deferred_progress = None } ) ] }
       ~is_mcp_tool_call:true ~id:"c1" ~status:"completed"
       ~has_item_completion:false "t1");
  check "body status card surface"
    (let module C = Codex_status_card_surface in
     C.chatgpt_usage_url = "https://chatgpt.com/settings/usage"
     && C.tab_titles = [ "Overview"; "Configuration"; "Session" ]
     && C.format_tokens_compact 1500 = "1.5K"
     && C.workspace_root_suffix [ "/a"; "/b" ] "/a" = Some " [/b]");
  check "body multi select picker surface"
    (let module M = Codex_multi_select_picker_surface in
     M.item_name_truncate_len = 21
     && M.match_item
          ~fuzzy_match:(fun name _ ->
            if name = "alpha" then Some ([ 0 ], 3) else None)
          "a" "alpha" "beta"
        = Some (Some [ 0 ], 3));
  check "body bedrock onboarding surface"
    (let module B = Codex_bedrock_onboarding_surface in
     B.gov_cloud_guidance_url
     = "https://learn.chatgpt.com/docs/enterprise/govcloud-configuration"
     && B.is_text_entry_active
          { B.guidance_state with view = B.View_profile_entry "" }
     && B.check_gov_cloud_result (Ok (Ok true)));
  check "body status indicator surface"
    (let module I = Codex_status_indicator_surface in
     I.status_details_default_max_lines = 3
     && I.fmt_elapsed_compact 3661 = "1h 01m 01s"
     && I.heading_interval_ms = 3_500);
  check "body app command sender surface"
    (let module A = Codex_app_command_sender_surface in
     A.is_review (A.Command_review { target = "x" })
     && A.realtime_sdp_debug (A.realtime_sdp_of_string "secret")
        = "<redacted>"
     && A.routes_to_view (A.for_app "chan") = false);
  check "body chatwidget constants paste burst surface"
    (let module P =
       Codex_chatwidget_constants_paste_burst_surface
     in
     P.default_status_line_items
     = [ "model-with-reasoning"; "current-dir"; "thread-name" ]
     && P.recommended_flush_delay_ms = 9
     && P.retro_start_index "abcd" 2 = 2);
  check "body activity rate limit surface"
    (let module R = Codex_activity_rate_limit_surface in
     R.week_count = 52 && R.cell_count = 364
     && R.format_usd_amount "1.005" = Some "$1.01"
     && R.format_credit_amount "1234.6" = Some "1,235"
     && R.graded_levels [ 0; 1; 4 ] = [ 0; 1; 4 ]);
  check "body markdown links surface"
    (let module L = Codex_markdown_links_surface in
     L.normalize_hash_location_suffix_fragment "L12C3-L14"
     = Some ":12:3-14"
     && L.extract_colon_location_suffix "src/a.rs:10:2" = Some ":10:2"
     && L.is_local_path_like_link "./a.rs"
     && L.markdown_fence_contains_table "| A |\n| --- |" false);
  check "body popup catalog surface"
    (let module P = Codex_popup_catalog_surface in
     P.max_popup_rows = 8 && P.mention_name_truncate_len = 28
     && P.requires_explicit_selection (P.Item_builtin "exit")
     && P.skill_popup_hint_line = "enter insert \xc2\xb7 esc close");
  check "body launch statusline surface"
    (let module L = Codex_launch_statusline_surface in
     L.target = "gpt-6.3-astra" && L.sol = "gpt-6.2-sol"
     && L.consumer_or_business "plus"
     && L.status_line_run_state ~mcp_startup_status_present:true
          ~is_task_running:false ~terminal_title_status:"working"
        = L.Run_starting);

  check "body pager sixel surface"
    (let module P = Codex_pager_sixel_surface in
     P.actions_per_hint = 2
     && P.has_unloaded_history P.History_partial
     && not (P.has_unloaded_history P.History_complete)
     && P.rgb332_index 255 0 0 = 224
     && (match P.encode_rgba "\xff\x00\x00\xff" 1 1 with
         | Ok s -> String.length s > 10
         | Error _ -> false)
     && P.encode_rgba "" 0 1
        = Error "sixel image dimensions must be non-zero");
  check "body windows console ui tree surface"
    (let module W = Codex_windows_console_ui_tree_surface in
     W.input_record_mode 0x2ff = 0xff
     && W.restored_input_mode 0xff W.Vt_enabled = 0x2ff
     && W.ui_extensions_version = 1
     && W.icon_name_token W.Icon_empty_circle = "empty-circle"
     && W.badge_children_count (W.Badge_label "x") = 1);
  check "body image protocol submission surface"
    (let module I = Codex_image_protocol_submission_surface in
     I.parse_dotted_version (Some "3.6") = Some (3, 6, 0)
     && I.version_is_at_least (Some "3.6.1") I.iterm2_kitty_min_version
     && I.same_cloud_speed "fast" "priority"
     && I.jsonrpc_server_overloaded = -32001
     && (match
           I.active_turn_steer_race
             { I.message = "expected active turn id `a` but found `b`";
               is_model_provider_error = false;
               is_unsupported_legacy_permission_profile = false;
               server_code = Some (-32600);
               server_method = Some "turn/steer";
               turn_error_not_steerable = false }
         with
         | Some (I.Race_expected_turn_mismatch "b") -> true
         | _ -> false));
  check "body async question picker usage surface"
    (let module A = Codex_async_question_picker_usage_surface in
     A.history_limit = 50 && A.mention_file = "mention_usage.json"
     && A.append_recent [ "a" ] "b" = [ "a"; "b" ]
     && A.lock_path "x/mention_usage.json" = "x/mention_usage.lock");
  check "body clipboard permission surface"
    (let module C = Codex_clipboard_permission_surface in
     C.image_paste_repeat_window_ms = 250
     && C.view_id = "permission-profiles"
     && C.parse_reviewer "auto_review" = Ok "auto_review"
     && Result.is_error (C.parse_reviewer "root"));
  check "body statusline reader asset pack surface"
    (let module S = Codex_statusline_reader_asset_pack_surface in
     S.input_debounce_ms = 300 && S.retry_delays_ms = [ 1000; 2000 ]
     && S.pet_pack_version = "v1"
     && S.builtin_pet_url "dewey-spritesheet-v4.webp"
        = Ok
            "https://persistent.oaistatic.com/codex/pets/v1/dewey-spritesheet-v4.webp"
     && Result.is_error
          (S.append_download_chunk "1234" "56789" 8 "https://x/y"));
  check "body windows probe dot upload surface"
    (let module D = Codex_windows_probe_dot_upload_surface in
     D.max_windows_probe_records = 65536
     && D.max_image_bytes = 20 * 1024 * 1024
     && D.is_image_type "image/png; charset=x" = Some true
     && D.is_image_type "text/plain" = Some false
     && D.valid_id "abc-1_2" && not (D.valid_id "a/b"));
  check "body effort ignition surface"
    (let module E = Codex_effort_ignition_surface in
     E.ignition_frame_tick_ms = 33
     && E.total_duration_ms E.Style_wave E.Tier_ultra = 1300
     && E.from_effort (Some "max") = Some E.Tier_max
     && E.crest 0.0 = 1.0 && E.ease_in_out 0.5 = 0.5);
  check "body local settings reflow surface"
    (let module L = Codex_local_settings_reflow_surface in
     L.transcript_reflow_debounce_ms = 75
     && (let state, change = L.note_width L.reflow_state_default 80 in
         change.L.initialized
         && not (L.reflow_needed_for_width state 80)));
  check "body agent navigation voice owner surface"
    (let module N = Codex_agent_navigation_voice_owner_surface in
     N.status_columns_min_width = 57
     && N.selection_index N.Row_show_more = Some max_int
     && N.selection_index (N.Row_group 3) = None);
  check "body mcp startup exec model surface"
    (let module M = Codex_mcp_startup_exec_model_surface in
     M.mcp_startup_single_header_prefix = "Booting MCP server:"
     && M.is_diagnostic M.Mcp_cancelled
     && not (M.is_diagnostic M.Mcp_ready));
  check "body thread usage session recovery surface"
    (let module T = Codex_thread_usage_session_recovery_surface in
     T.format_credit_micros 1_500_000 = "1.5"
     && T.format_estimated_usd_micros 50 = Some "~$0.000050"
     && T.models_label = "  Models");
  check "body side thread surface"
    (let module S = Codex_side_thread_surface in
     S.parent_status_label S.Needs_input true = "main needs input"
     && S.side_parent_status_change_for_notification
          (S.Notif_turn_completed S.Turn_failed)
        = Some (S.Change_set S.Failed)
     && S.side_start_error_message [ "no rollout found for thread id x" ]
        = S.side_no_started_conversation_message
     && S.side_chat_prompt_preview ~is_realtime_delegation:false
          ~decode_mentions:(fun s -> s)
          [ S.Input_image ]
        = Some "[Image]"
     && S.latest_side_chat_prompts_concurrency = 4);
  check "body terminal handoff exec render surface"
    (let module T = Codex_terminal_handoff_exec_render_surface in
     T.enable_alternate_scroll_ansi T.Enable_alternate_scroll
     = "\x1b[?1007h"
     && T.disable_alternate_scroll_ansi T.Disable_alternate_scroll
        = "\x1b[?1007l"
     && T.output_ellipsis_text 1
        = "\xe2\x80\xa6 +1 line (ctrl + t to view transcript)"
     && T.prefixed_block_wrap_width T.exec_display_layout.output_block 20
        = 16
     && T.enable_for_handle ~handle_invalid:false
          ~get_mode:(Some 0) ~set_mode_ok:true
        = Ok [ 0x0005 ]);
  check "body keymap setup capture surface"
    (let module K = Codex_keymap_setup_capture_surface in
     K.keymap_action_menu_view_id = "keymap-action-menu"
     && K.key_parts_to_config_key_spec (K.Char 'A')
          { K.no_modifiers with ctrl = true }
        = Ok "ctrl-shift-a"
     && K.key_parts_to_config_key_spec (K.F 25) K.no_modifiers
        = Error
            "Only function keys F1 through F24 can be stored in `tui.keymap`."
     && K.dedup_bindings [ "a"; "b"; "a" ] = [ "a"; "b" ]
     && List.length K.move_up = 2 && List.length K.quit = 3);
  check "body theme status style surface"
    (let module T = Codex_theme_status_style_surface in
     T.status_line_separator = " \xc2\xb7 "
     && T.for_item T.Git_branch = T.Accent_branch
     && T.fallback_color T.Accent_branch = T.Magenta
     && T.weighted_luma 255 0 0 = 76
     && T.soften_status_line_color (T.Rgb (255, 0, 0))
        = T.Rgb (228, 11, 11)
     && T.hex_rgb_try_from "#0a1B2c" = Ok (10, 27, 44)
     && List.length T.narrow_preview_rows = 4
     && List.length T.wide_preview_rows = 8);
  check "body startup misalignment warnings surface"
    (let module S = Codex_startup_misalignment_warnings_surface in
     S.precaution_view = "misalignment_precaution"
     && S.rejects_misalignment_policy_op
          (Some
             { S.violation_turn_id = None; review = None;
               retired_voice = false })
          S.Other_command
     && S.fallback_model_metadata_warning_slug
          (S.fallback_model_metadata_warning_prefix ^ "gpt-x"
           ^ S.fallback_model_metadata_warning_suffix)
        = Some "gpt-x");
  check "body bottom startup questions banner surface"
    (let module B = Codex_bottom_startup_questions_banner_surface in
     B.is_startup_cursor_key [ "move_left" ]
     && B.is_safe_startup_editor_key [ "yank" ]
     && not (B.is_startup_composer_action [ "toggle_shortcuts" ]
               ~composer_empty:false)
     && B.question_input_enabled ~composer_input_enabled:true
          ~blocks_direct_input:false
     && (match
           B.set_inline_banner
             (Some
                { B.actionable_banner_default with
                  title = "Hi"; actions = [ "Go" ] })
         with
         | Some banner, _ ->
             banner.B.hint
             = "Press a number to choose \xc2\xb7 esc to dismiss \xc2\xb7 type to continue"
         | None, _ -> false));
  check "body backend agent thread settings surface"
    (let module B = Codex_backend_agent_thread_settings_surface in
     B.agent_picker_view_id = "agent-picker"
     && B.agent_picker_page_size = 100
     && B.agent_picker_max_threads = 1000
     && (let sessions = B.from_initial "local" [ "cloud" ] in
         B.session_at sessions (B.registered_slot sessions "cloud")
         = "cloud"
         && B.displayed_name sessions 1 ~is_cloud:false
            = Some "Connection 2")
     && not
          (B.thread_settings_update_has_changes
             (B.settings_params_default "t1")));
  check "body git goal status format surface"
    (let module G = Codex_git_goal_status_format_surface in
     G.parse_git_action
       { G.name = "git-push";
         attributes = [ ("cwd", "/repo"); ("branch", "feat") ]; raw = "" }
     = Some (G.Push ("/repo", "feat"))
     && G.title_has_priority "[P2] Fix"
     && G.image_extension "a/photo.PNG" = "PNG"
     && G.image_extension "a/noext" = "png"
     && G.max_thread_goal_objective_chars = 4000
     && (G.from_labels [ "Model"; "Directory" ] 20 "  ").G.value_offset
        = 14);
  check "body transcript select keyboard surface"
    (let module T = Codex_transcript_select_keyboard_surface in
     T.rows = 6 && T.width_const = 72
     && T.for_width 92 = T.Roomy && T.for_width 91 = T.Compact
     && T.nav_start T.Roomy = 69
     && T.unshift '~' = Some '`'
     && T.unshift 'a' = None);
  check "body realtime exec mentions surface"
    (let module R = Codex_realtime_exec_mentions_surface in
     R.animation_duration_ms = 675
     && R.flap_glyph "a" 0 200 0 [ 65 ] = ("a", false)
     && R.flap_glyph "a" 0 10 0 [ 65 ] = (" ", true)
     && R.is_flippable "a" && not (R.is_flippable "\xc3\xa9")
     && R.max_recent_chunks = 3
     && R.popup_height = 17
     && R.is_unified_exec_source "unified_exec_startup");
  check "body composer reconnect mentions surface"
    (let module C = Codex_composer_reconnect_mentions_surface in
     C.is_handoff C.Draft_handoff
     && not (C.is_handoff C.Disconnected)
     && C.choices "goal" ~member_usage_hidden:false
        = [ "clear"; "edit"; "pause"; "resume" ]
     && C.probe = "__codex_completion_probe__"
     && C.dollar_query_kind ~is_common_env_var:(fun s -> s = "HOME")
          "HOME"
        = C.Shell_variable
     && C.dollar_query_kind ~is_common_env_var:(fun _ -> false) "1a"
        = C.Ambiguous_shell_parameter
     && C.plugin_mention_name ~is_common_env_var:(fun _ -> false)
          "my-plugin" "My Plugin"
        = "My-Plugin"
     && C.empty_message C.file_search_default = "no matches"
     && C.mentions_calculate_required_height 80 = 17);
  check "body terminal palette stderr alternate surface"
    (let module T = Codex_terminal_palette_stderr_alternate_surface in
     T.rgb_color (1, 2, 3) = T.Rgb (1, 2, 3)
     && T.xterm_fixed_color 16 = Some (0, 0, 0)
     && T.xterm_fixed_color 231 = Some (255, 255, 255)
     && T.xterm_fixed_color 255 = Some (238, 238, 238)
     && T.default_color_query = "\x1b]10;?\x1b\\\x1b]11;?\x1b\\"
     && T.enable_pointer_capture_ansi
        = "\x1b[?1000h\x1b[?1002h\x1b[?1003h"
     && T.set_status_ansi ~id:None
          ~status:(T.Blocked T.Permission) ~iterm_detail:""
          ~emit_iterm_status:false
        = "\x1b]7501;state=blocked:app=codex:kind=permission\x1b\\"
     && T.iterm_indicator T.Working = "#ff9500");
  check "body pets catalog preview protocol surface"
    (let module P = Codex_pets_catalog_preview_protocol_surface in
     P.spritesheet_width = 1536 && P.spritesheet_height = 1872
     && List.length P.builtin_pets = 8
     && (match P.builtin_pet "dewey" with
         | Some pet -> pet.P.display_name = "Dewey"
         | None -> false)
     && P.protocol_selection_of_string "sixel" = Ok P.Sixel
     && P.kitty_delete_image ~wrap:(fun s -> s) 7
        = "\x1b_Ga=d,d=I,i=7,q=2;\x1b\\"
     && P.sixel_cache_path ~cache_dir:"/c" ~stem:"f" ~height_px:40
        = "/c/f_h40_v2.six"
     && P.preview_desired_height 80 = 4);
  check "body recap inline visualization surface"
    (let module R = Codex_recap_inline_visualization_surface in
     R.year = 2026
     && R.in_season ~day_year:2026 ~day_month:12
     && R.in_season ~day_year:2027 ~day_month:1
     && not (R.in_season ~day_year:2027 ~day_month:2)
     && R.animation_image_id = 0xC0E0
     && R.lightness (10, 20, 30) = 150
     && (R.quadrant [| (0, 0, 0); (0, 0, 0); (0, 0, 0); (0, 0, 0) |]).R.mask
        = 0
     && R.max_fragment_bytes = 2 * 1024 * 1024
     && R.parse_directive_file "::codex-inline-vis{file=\"a.html\"}"
          ~json_path:None
        = Some "a.html");
  check "body app event link provider surface"
    (let module A = Codex_app_event_link_provider_surface in
     A.server_notification_thread_target ~kind:"Warning"
       ~thread_id:None ~parse_thread_id:(fun s -> Some s)
     = A.Global
     && A.server_notification_thread_target
          ~kind:"McpServerStatusUpdated" ~thread_id:None
          ~parse_thread_id:(fun s -> Some s)
        = A.App_scoped
     && A.loading_view = "model_provider_loading"
     && A.create_custom_provider = "Create a custom provider or gateway"
     && A.provider_field_absent "variable" = "None");
  check "body app terminal resume star statusline surface"
    (let module S = Codex_app_terminal_resume_star_statusline_surface in
     S.max_report_bytes = 2048
     && S.uses_default_home ~codex_home:"/home/u/.codex"
          ~user_home:"/home/u" ~canonical_default:None
     && S.star_width = 60 && S.star_height = 15 && S.star = 41
     && S.glyphs "gpt-5.2-codex" = Some [ 5; 10; 2 ]
     && S.glyphs "other" = None
     && S.picker = "statusline-providers"
     && S.discovery_failure_reason `Timed_out
        = "no result by the 5-second discovery deadline");
  check "body bottom async questions verification surface"
    (let module B = Codex_bottom_async_questions_verification_surface in
     B.other_selected ~has_options:true ~selected:(Some 3)
       ~options_len:3
     && B.other_prefix_width ~options_len:3 ~width:40 = 5
     && B.desired_spacers_between_sections = 2
     && List.length
          (B.user_verification_options ~approve_shortcuts:[]
             ~cancel_shortcuts:[])
        = 2
     && B.waiting_title = "Waiting for verification\xe2\x80\xa6"
     && (match B.rate_limit_preview_copy "5h 42% left" with
         | Some copy -> copy.B.copy_name = "five-hour-limit"
         | None -> false));
  check "body chatwidget config image transcript surface"
    (let module C = Codex_chatwidget_config_image_transcript_surface in
     C.reasoning_summary_unavailable
     = "Reasoning summary is unavailable."
     && C.max_image_bytes = 32 * 1024 * 1024
     && C.prepare_image_budget ~remote_bytes:0 ~file_sizes:[ 10 ]
          ~inline_lengths:[ 16 ]
        = Ok (C.max_image_bytes - 16)
     && C.has_undispatched_input [ ("a", None) ]
     && not (C.has_undispatched_input [ ("a", Some "a") ])
     && C.transcript_state_default.C.response_order = 0);
  check "body windows sandbox pipe snapshot surface"
    (let module W = Codex_windows_sandbox_pipe_snapshot_surface in
     W.elevated_windows_sandbox_setup_required
       ~requires_elevated:true ~host_is_local:true
       ~elevated_setup_complete:false
     && List.length
          (W.enable_prompt_items ~allow_elevated:true
             ~allow_unelevated:true)
        = 3
     && W.timeout_io_error = "timed out waiting for IDE context"
     && W.remaining_timeout_ms ~now_ms:100 ~deadline_ms:100 = 0
     && W.snapshot_source ~selection_present:false ~held_present:true
        = `Held_reading);
  check "body analytics report sections client surface"
    (let module A = Codex_analytics_report_sections_client_surface in
     A.credit_groupings A.Consumer = [ A.Surface ]
     && A.thread_usage_supported (Some "Business")
     && not (A.thread_usage_supported (Some "Plus"))
     && A.visible_sections (Some A.Unknown_kind) ~thread_usage:false
        = [ A.Summary_section ]
     && A.section_range_days 0 = 7 && A.section_range_days 1 = 30
     && A.route A.Plugins_report A.Surface A.Enterprise
        = Some (A.Plugins_route 8)
     && A.request_error (Some 404)
        = "This report endpoint is unavailable. Press R to retry.");
  check "body app dynamic tools view history surface"
    (let module D = Codex_app_dynamic_tools_view_history_surface in
     D.wait_for_archive_decision ~latest_turn_id:(Some "t1")
       ~turn_id:"t1" ~turn_in_progress:true ~call_completed:false
     && D.accept_backend_completion ~is_completion:true
          ~generation_matches:false
        = false
     && D.finish_stream_reflow (Some "Preserve") = D.Preserve_reflow
     && D.no_selection = max_int
     && D.cancel_browsing (Some D.Inline_origin) = (true, [])
     && D.browsing_details ~overlay_is_transcript:false
          ~overlay_detailed:true ~view_detailed:false
        = false);
  check "body structured session live image surface"
    (let module S = Codex_structured_session_live_image_surface in
     S.structured_turn_timeout_secs = 30
     && S.structured_response_max_bytes = 8192
     && S.segment_bytes = 1048576 && S.retention_secs = 259200
     && S.live_command_output_max_lines = 50
     && S.sixel_pixels = 12800
     && (match S.collect_structured_response ~turn_id:"t"
               [ S.Item_completed_agent ("t", "ok");
                 S.Turn_completed ("t", "Completed") ] with
         | Ok "ok" -> true
         | _ -> false)
     && S.parse_segment_name
          "12345678-1234-1234-1234-123456789abc.2.log"
        = Some ("12345678-1234-1234-1234-123456789abc", 2));
  check "body migration workspace worktree surface"
    (let module M = Codex_migration_workspace_worktree_surface in
     M.external_agent_config_migration_no_items_message
       = "No compatible setup was found to import."
     && M.remaining_items_handoff 1 <> None
     && M.remaining_items_handoff 0 = None
     && M.workspace_command_new ~argv:[ "git" ] ~cwd:"/r"
        |> M.disable_output_cap
        |> fun c -> c.M.wc_disable_output_cap
     && M.project_is_untrusted ~active_project_present:true
          ~is_untrusted:true
     && M.worktree_requires_idle <> "");
  check "body palette agent status remote overview surface"
    (let module P =
       Codex_palette_agent_status_remote_overview_surface in
     P.agent_status_preview_items = 6
     && P.palette_glyph
          (P.palette_from_parts ~default_fg:None ~default_bg:None
             ~color_level:"Ansi16" ~anchor:None
             ~fallback_active:"x")
          ~view:"Daily" ~level:0
        = P.empty_cell_glyph
     && P.preview_chars = 512
     && P.hash_identity_part ~tag:"unix:" ~value:"/s" <> "");
  check "body dots images account links sending surface"
    (let module D = Codex_dots_images_account_links_sending_surface in
     D.max_previews = 64 && D.refresh_interval_secs = 30
     && D.uploading ~image_count:2 ~completed:(Some 0)
        = Some "Uploading image 1 of 2\xe2\x80\xa6"
     && D.dot_is_active ~has_room:true ~feature_enabled:true
     && not (D.dot_is_active ~has_room:true ~feature_enabled:false));
  check "body pets platform paste tab strip surface"
    (let module P = Codex_pets_platform_paste_tab_strip_surface in
     P.windows_sandbox_ready_timeout_secs = 5
     && P.side_return_shortcut_matches ~code:'c' ~ctrl:true
          ~kind:"Press"
     && P.tab_gap = 1 && P.min_tab_width = 12
     && P.paint_control_text ~glyph:"+" ~width:3 = " + ");
  check "body async questions layout selection turn end surface"
    (let module A =
       Codex_async_questions_layout_selection_turn_end_surface in
     A.desired_spacers_between_sections = 2
     && A.other_placeholder [ "Other" ]
        = "Other (write an answer)"
     && A.spacer_rows ~has_options:true ~notes_visible:false = 2
     && A.container_name ":::question_for_user"
        = Some "question_for_user"
     && A.container_name ":::codex-file-citation" = None);
  check "body hook keymap model status surface"
    (let module H = Codex_hook_keymap_model_status_surface in
     H.status_details_default_max_lines = 3
     && H.default_status_state.H.ss_current_status.H.sis_header
        = "Working"
     && H.guardian_status_indicator_state [] = None
     && H.service_tier_default_request_value = "default");
  check "body worktree picker config bindings cli surface"
    (let module W =
       Codex_worktree_picker_config_bindings_cli_surface in
     W.browser_view_id = "managed-worktrees"
     && W.worktree_updated_ago ~updated_at:0 ~now:30 = "just now"
     && W.worktree_updated_ago ~updated_at:0 ~now:7200 = "2h ago"
     && W.keymap_action_id ~context:"global"
          ~action:"hide_all_sidebars"
        = Some W.hide_all_sidebars
     && List.length (W.runtime_action_bindings ~lookup:(fun _ -> []))
        > 150);
  check "body gateway welcome resume tier surface"
    (let module G = Codex_gateway_welcome_resume_tier_surface in
     G.use_custom_provider = "Use a custom provider or gateway"
     && G.animation_width = 60 && G.min_animation_height = 41
     && G.preset_permissions.G.rp_confirm_preset
     && G.configured_service_tier ~tier:None
          ~fast_default_opt_out:(Some true)
        = Some "default");
  check "body startup replay document history surface"
    (let module S = Codex_startup_replay_document_history_surface in
     S.max_replayed_osc_bytes = 1024 && S.cells_per_frame = 32
     && (S.pending_color_replies "\x1b]10;rgb:00/00/00\x07")
          .S.pcr_foreground
        = false
     && S.document_gutter ~line_count:9 ~area_width:80 = 2);
  check "body exit attachment rename tips chooser surface"
    (let module E =
       Codex_exit_attachment_rename_tips_chooser_surface in
     E.working_delay_secs = 30 && E.completion_limit = 2
     && E.is_final_answer ~text:"done" ~phase:None
     && E.chooser_wheel_delta ~scroll_up:true = -3
     && E.name_update ~thread_id:"t" ~thread_name:None
        = ("ThreadNameUpdated", "t", None));
  check "body terminal input launch directive prompt surface"
    (let module T =
       Codex_terminal_input_launch_directive_prompt_surface in
     T.is_launch_source "SessionFlags"
     && not (T.is_launch_source "Project")
     && (match
           T.parse_assistant_directive
             "::git-create-pr{cwd=\"/repo\" isDraft=true}"
             T.Literal
         with
         | Some d ->
             d.T.ad_name = "git-create-pr"
             && List.assoc_opt "cwd" d.T.ad_attributes
                = Some "/repo"
         | None -> false)
     && T.picker_desired_height ~width:40 ~header_height:2
          ~textarea_height:20
        = 14);
  check "body cloud ide permissions plan readonly surface"
    (let module C =
       Codex_cloud_ide_permissions_plan_readonly_surface in
     C.cloud_plugins_view_id = "cloud-plugins"
     && C.plan_implementation_title = "Implement this plan?"
     && C.is_archived_view (Some C.Archived)
     && (C.handle_ide_command_args C.ide_context_default "bogus"
         |> snd)
        = [ "error:Usage: /ide [on|off|status]" ]);
  check "body safety status export usage compaction surface"
    (let module S =
       Codex_safety_status_export_usage_compaction_surface in
     S.switch_model_title = "Turn on Daybreak for this chat?"
     && S.heading_rows = 3 && S.report_gaps = 2
     && S.spend_threshold ~used:85 ~spend_control_reached:false
        = Some 85
     && S.compaction_header = "Compacting context");
  check "body empty migration keyhint motion collaboration surface"
    (let module E =
       Codex_empty_migration_keyhint_motion_collaboration_surface
     in
     E.settled_blossom = 0.5 && E.stage_rows = 21
     && E.min_stage_rows = 14
     && E.loading_frame_interval_ms = 100
     && E.c0_control_char_to_ctrl_char '\x01' = Some 'a'
     && E.external_agent_config_migration_type_label "Sessions"
        = "Chat sessions");
  check "body queue statusline commit contrast timer surface"
    (let module Q =
       Codex_queue_statusline_commit_contrast_timer_surface in
     Q.thread_queue_add_method = "thread/queue/add"
     && Q.lookup_timeout_secs = 5
     && Q.min_text_contrast = 4.5
     && Q.max_cached_foregrounds = 512
     && Q.contrast_ratio (0, 0, 0) (255, 255, 255) > 20.0);
  check "body thread copy tabs palette selection surface"
    (let module T =
       Codex_thread_copy_tabs_palette_selection_surface in
     T.palette_status_query = "\x1b[?2031$p"
     && T.is_response "AgentMarkdownCell"
     && T.tab_width ~column:3 ~width:80 = 5
     && T.copies_clipboard T.selection_copy_explicit
     && not (T.publishes_primary T.selection_copy_explicit));
  check "body decode updates chrome center backend surface"
    (let module D =
       Codex_decode_updates_chrome_center_backend_surface in
     D.ui_tree_max_nodes = 256
     && D.homebrew_cask_api_url
        = "https://formulae.brew.sh/api/cask/codex.json"
     && D.directory_group_label = "Directory"
     && D.help_shortcut_available ~plain_bound:false
          ~shifted_bound:false);
  check "body welcome provider recap resume backtrack surface"
    (let module W =
       Codex_welcome_provider_recap_resume_backtrack_surface in
     W.astra = "gpt-6.3-astra" && W.older_astra "gpt-6-astra"
     && W.recap_history_max_turns = 8
     && W.excerpt "abcdefghij" ~max_bytes:10 = "abcdefghij"
     && W.queue_interactive_resume "t1"
        = ("/resume t1", "ParseSlash"));
  check "body startup reply reasoning model usage surface"
    (let module S =
       Codex_startup_reply_reasoning_model_usage_surface in
     S.max_field_bytes = 512
     && S.model_field "\"$x\"" = "\"\\u0024x\""
     && S.next_reasoning_effort [ "low"; "high" ]
          ~current:(Some "low") ~direction:S.Raise
        = Some "high"
     && S.note_stream_consolidation_completed 0 = 0);
  check "body ide insert onboarding pets surface"
    (let module I = Codex_ide_insert_onboarding_pets_surface in
     I.max_active_selection_chars = 40_000
     && I.max_open_tabs = 100
     && I.reset_scroll_region_ansi = "\x1b[r"
     && I.pet_picker_view_id = "pet-picker"
     && I.pet_picker_preview_width = 30);
  check "body session resume start footer scroll surface"
    (let module S =
       Codex_session_resume_start_footer_scroll_surface in
     S.effective_resume_cwd_mode ~configured_mode:None
       ~cwd_override:(Some "/tmp")
     = Some "Current"
     && S.session_start_verb S.Fork_action = "fork"
     && S.reveal_duration_ms = 240
     && S.is_loading_history "LoadingOlder");
  check "body gitdiff npm renderable screenreader inventory sleep surface"
    (let module G =
       Codex_gitdiff_npm_renderable_screenreader_inventory_sleep_surface
     in
     G.diff_command_timeout_secs = 30
     && G.disable_hooks_config ~windows:true
        = "core.hooksPath=NUL"
     && G.package_url
        = "https://registry.npmjs.org/@openai%2fcodex"
     && G.detection_timeout_ms = 450
     && G.local_server_eligible (Some `Null)
     && G.linux_sleep_backoff 20 = 30);
  check "body resize history preview tile job analytics surface"
    (let module R =
       Codex_resize_history_preview_tile_job_analytics_surface in
     R.vscode_resize_reflow_max_rows = 1_000
     && R.windows_terminal_resize_reflow_max_rows = 9_001
     && R.max_preview_line_bytes = 16_384
     && R.tile_width_cells = 6 && R.tile_height_cells = 3
     && R.compact_amount 1_500.0 = "1.5K"
     && R.credit_amount 2.5 = "2.50");
  check "body center pins usage plugins provider ratelimit surface"
    (let module C =
       Codex_center_pins_usage_plugins_provider_ratelimit_surface
     in
     C.pin_recheck_secs = 60 && C.pin_retry_secs = 10
     && C.overview_usage_refresh_interval_secs = 60
     && C.plugin_is_eligible_for_mentions ~installed:true
          ~enabled:true ~availability:"Available"
     && not
          (C.plugin_is_eligible_for_mentions ~installed:true
             ~enabled:true ~availability:"DisabledByAdmin"));
  check "body picker sidebar buffer threadopen appinfo account surface"
    (let module P =
       Codex_picker_sidebar_buffer_threadopen_appinfo_account_surface
     in
     P.max_coalesced_agent_message_delta_bytes = 4_096
     && P.max_buffered_agent_message_delta_bytes = 262_144
     && P.history_read_error "boom"
        = "Failed to load chat history: boom"
     && P.local_chatgpt_identity ~user:" u " ~workspace:"w"
        = Some (" u ", "w"));
  check "body approval options mentions picker links title surface"
    (let module A =
       Codex_approval_options_mentions_picker_links_title_surface
     in
     A.tag_width = 6
     && A.mention_is_filesystem A.Mention_file
     && A.default_available_decisions ~network_context:None
          ~execpolicy_amendment:None ~network_amendments:None
          ~additional_permissions:(Some "x")
        = [ "Accept"; "Cancel" ]
     && A.separator_from_previous "Status" (Some "Spinner")
        = " "
     && A.preview_item "Spinner" = None);
  check "body empty goal realtime recourse status cd surface"
    (let module E =
       Codex_empty_goal_realtime_recourse_status_cd_surface in
     E.edited_goal_status "BudgetLimited" = "Active"
     && E.edited_goal_status "Paused" = "Paused"
     && E.valid_text " x " ~max_chars:80
     && not (E.valid_text "  " ~max_chars:80)
     && E.cd_requires_idle
        = "Changing directories requires an idle primary \
           session without queued input.");
  check "body clipboard dot catalog jpeg copy math surface"
    (let module C = Codex_clipboard_dot_catalog_jpeg_copy_math_surface in
     C.max_pasted_image_bytes = 1_073_741_824
     && C.encoded_image_format_label C.Format_jpeg = "JPEG"
     && C.dot_live_topic = "calpico-chatgpt-messaging"
     && C.jpeg_get_pixel ~direct_rgb:true [ 1; 2; 3 ]
        = (1, 2, 3)
     && C.push_prose ~output:"PlainText" ~plain:"p"
          ~markdown:(fun () -> "m")
        = "p");
  check "body stream devicecode lock portal header shimmer surface"
    (let module S =
       Codex_stream_devicecode_lock_portal_header_shimmer_surface
     in
     S.chooser_timeout_secs = 120
     && S.portal_service = "org.freedesktop.portal.Desktop"
     && S.local_x_display ":0.1" = Some 0
     && S.local_x_display "unix/:2" = Some 2
     && S.heading_text "**Working**" = Some "Working"
     && S.shimmer_start_delay_ms = 600);
  check "body macos replay tmux gap frame painting surface"
    (let module M =
       Codex_macos_replay_tmux_gap_frame_painting_surface in
     M.max_terminal_color_response_bytes = 1_024
     && M.paste_start = "\x1b[200~"
     && M.tmux_probe_timeout_secs = 1
     && M.mouse_capture_parse "off" = Some "Disabled"
     && M.frame_scheduler_one_year_secs = 31_536_000
     && M.plot_row_y ~direction:"Positive" ~baseline:5 ~row:0
        = 4);
  check "body summary task hints preload archived cloudswitch surface"
    (let module S =
       Codex_summary_task_hints_preload_archived_cloudswitch_surface
     in
     S.token_activity_views
     = [ "Daily"; "Weekly"; "Cumulative" ]
     && S.task_metrics
        = [ "Weekly %"; "5-hour %"; "Balance credits" ]
     && S.task_lines_geometry 200 = (111, 110)
     && S.show_cached_read_only_thread_reason ~has_channel:true
          ~archived:true ~external_writer:true
        = Some "Archived");
  check "body reactions loaded realtime reconnect safety path surface"
    (let module R =
       Codex_reactions_loaded_realtime_reconnect_safety_path_surface
     in
     R.voice_settings_timeout_secs = 15
     && R.find_loaded_subagent_threads ~root:"root"
          [ ("a", Some "root"); ("b", Some "a");
            ("root", Some "a") ]
        = [ "a"; "b" ]
     && (match R.safety_retry_fork_point [ ("t", "Completed") ] "t" with
         | Ok 0 -> true
         | _ -> false));
  check "body sidebar verify import preview provider readstate surface"
    (let module S =
       Codex_sidebar_verify_import_preview_provider_readstate_surface
     in
     S.preview_error_message S.Preview_too_large
     = "File exceeds the 8 MiB preview limit"
     && S.explicit_provider ~highest_layer:(Some "SessionFlags")
          ~provider_id:"openai"
        = Some "openai"
     && S.consume_external_agent_config_import_completion
          (Some "i1") "i1"
        = (None, true));
  check "body agent center overview ownership connector surface"
    (let module A =
       Codex_agent_center_overview_ownership_connector_surface in
     A.app_read_batch_size = 100
     && A.task_filters
        = [ ("All", None); ("Needs you", Some "NeedsYou");
            ("Working", Some "Working");
            ("Ready", Some "Ready");
            ("Inactive", Some "Finished") ]
     && A.selectable_indices ~visible:[ 1 ] ~status_filter:0
          ~dots:[ 9 ] ~more_available:true
        = [ 9; 1; max_int ]
     && A.fetch_installed_connector_mentions_fallback
          ~code:(-32601) ~message:""
     && A.pin_reconnect_message
        = "Reconnect to this task before changing its pin.");
  check "body legacy key provider replay reconnect surface"
    (let module L =
       Codex_legacy_key_provider_replay_reconnect_surface in
     L.saving_view = "model_provider_saving"
     && L.supports_server_plan ~version:(Some (0, 151, 0))
          ~embedded:false
     && not
          (L.supports_server_plan ~version:(Some (0, 150, 9))
             ~embedded:true)
     && L.image_action_button_width = 21
     && L.rewrite_permissions_updating_message
        = "permissions are still updating");
  check "body worktree cloudpreview realtime attachment surface"
    (let module W =
       Codex_worktree_cloudpreview_realtime_attachment_surface in
     W.max_snapshot_bytes = 8_388_608
     && W.calculate_required_height 0 = 3
     && W.calculate_required_height 20 = 10
     && W.attachment_dir = "attachments"
     && W.usage_url = "https://chatgpt.com/settings/usage");
  check "body hooks mentions picker tabs statusline surface"
    (let module H =
       Codex_hooks_mentions_picker_tabs_statusline_surface in
     H.hooks_narrow_width = 72
     && H.status_line_preview_item "ModelName" = "Model"
     && H.tab_bar_height ~tabs:0 ~width:80 = 0
     && H.dialog_area ~area_x:0 ~area_y:0 ~area_width:100
          ~area_height:40 ~desired_height:10
        = (14, 15, 72, 10));
  check "body warnings hooks queue provider review surface"
    (let module W =
       Codex_warnings_hooks_queue_provider_review_surface in
     W.active_warning_plan ~has_view:true
          ~view_stack_empty:true ~questions_expanded:false
     && W.side_chat_creation_state ~has_thread:true
          ~has_turn_history:false
        = "WaitingForMainMessage"
     && W.has_switch
          { W.pca_positionals = [];
            W.pca_named =
              [ { W.na_name = "force"; W.na_value = W.Switch } ] }
          "force");
  check "body title statusline clipboard dot daemon surface"
    (let module T =
       Codex_title_statusline_clipboard_dot_daemon_surface in
     T.default_terminal_title_items
     = [ "activity"; "thread-name"; "project-name" ]
     && List.length T.terminal_title_spinner_frames = 10
     && T.osc52_chunk_size = 252
     && T.command_max_output_bytes = 4096
     && T.reply_blocked_plan ~account_user_id:(Some "me")
          ~viewer:"me" ~role:"user" ~deleted:false ~id:"x"
        = Some "You can only reply to messages from your Dot.");
  check "body migration footer hook ide jpeg viewer surface"
    (let module M =
       Codex_migration_footer_hook_ide_jpeg_viewer_surface in
     M.hook_run_reveal_delay_ms = 300
     && M.quiet_hook_min_visible_ms = 600
     && M.scroll_keys ~offset:1 ~max_offset:2
          ~up:(Some "k") ~down:(Some "j")
        = Some "k/j"
     && M.viewer_directory_name = ".codex-viewers"
     && M.skip_ac_symbol_plan ~remaining:63 ~symbol:0
        = `End_of_block);
  check "body named session osc gateway oss projectless surface"
    (let module N =
       Codex_named_session_osc_gateway_oss_projectless_surface in
     N.max_pending_documents = 32
     && N.oss_move_left_keys = [ "Left"; "ctrl-h" ]
     && N.voice_provider_url "https://x/backend-api/"
        = "https://x/backend-api/codex"
     && N.has_only_local_environments [ false; false ]);
  check "body selection lock shimmer skills streaming surface"
    (let module S =
       Codex_selection_lock_shimmer_skills_streaming_surface in
     S.shimmer_color_for_level 0.1 = "DIM"
     && S.shimmer_color_for_level 0.9 = "BOLD"
     && S.skill_display_name_plan ~interface_name:None
          ~name:"plug:skill"
        = "skill (plug)"
     && S.max_concurrent_probes = 4
     && S.oldest_queued_age [ 10 ] 25 = Some 15);
  check "body tableholdback sleep keyboard groups tooltip surface"
    (let module T =
       Codex_tableholdback_sleep_keyboard_groups_tooltip_surface in
     T.reset_keyboard_enhancement_ansi = "\027[<u"
     && T.enable_modify_other_keys_ansi = "\027[>4;2m"
     && T.inline_screen_for_plan ~primary:(Some "1;2")
          ~secondary:(Some "1;95;0") ~display:None
        = Some true
     && T.image_recently_denied
          ~denied_elapsed_secs:(Some 4));
  check "body transcript search yank blocks images input surface"
    (let module T =
       Codex_transcript_search_yank_blocks_images_input_surface in
     T.min_frame_interval_ns = 8_333_334
     && T.checked_pixels 256 256 = Some (256, 256)
     && T.checked_pixels 257 256 = None
     && T.can_yank_lines ~y_singly_bound:false
     && T.pointer_shape_code T.Link = 2);
  check "body screen size monitor windowskey uitree surface"
    (let module S =
       Codex_screen_size_monitor_windowskey_uitree_surface in
     S.size_check_interval_ms = 500
     && S.mouse_check_interval_secs = 2
     && S.windows_key_sequence_timeout_ms = 50
     && S.spacing_limit (S.Grow 1) 10 = 9
     && S.transcript_reflow_debounce_ms = 75);
  check "body update action prompt windows sandbox surface"
    (let module U =
       Codex_update_action_prompt_windows_sandbox_surface in
     U.update_command_args "PnpmGlobalLatest"
     = ("pnpm", [ "add"; "-g"; "@openai/codex" ])
     && U.update_action_from_install_context "Other" = None
     && U.release_notes_url
        = "https://github.com/openai/codex/releases/latest"
     && U.windows_sandbox_host_from_environments
          (Some [ "local"; "remote1" ])
        = "Mixed");
  check "body pets status agents dots surface"
    (let module P = Codex_pets_status_agents_dots_surface in
     P.compose_model_display "m"
       [ ("reasoning effort", "High");
         ("reasoning summaries", "off") ]
     = ("m", [ "reasoning high"; "summaries off" ])
     && P.loading_view_id = "cloud_environment_loading"
     && P.take_next_read_plan ~failure:false ~requested:false
          ~refresh:[ "r1" ]
        = Some "r1");
  check "body app submission sidebar startup surface"
    (let module A =
       Codex_app_submission_sidebar_startup_surface in
     A.feedback_dir = "feedback"
     && A.uses_server_owned_fresh_bootstrap
          ~selection:"StartFresh" ~has_profile_override:false
     && A.diff_lines_per_chunk = 128
     && A.transcript_select_exit_key_plan ~is_key:true
          ~press:true ~modifiers:"NONE" ~code:"Esc");
  check "body bottom chatwidget goal permission surface"
    (let module B =
       Codex_bottom_chatwidget_goal_permission_surface in
     B.action_required_preview_prefix
     = "[ ! ] Action Required"
     && B.build_action_required_title_text "P"
          [ ("Spinner", false, Some "s");
            ("Model", false, Some "m") ]
        = "P | m"
     && B.warning_panel_content_rows = 10
     && List.length B.remote_marketplace_sections = 2);
  check "body chatwidget statusline keymap trust surface"
    (let module C =
       Codex_chatwidget_statusline_keymap_trust_surface in
     C.rate_limit_warning_thresholds = [ 50.0; 75.0; 90.0; 95.0 ]
     && C.thread_usage_settlement_delays_secs = [ 15; 60; 120 ]
     && C.keymap_capture_accepts_input_when_disconnected
     && C.reset_credit_fallback.rco_name = "Full reset");
  check "body root approval terminal tools surface"
    (let module R = Codex_root_approval_terminal_tools_surface in
     R.mcp_server_label "srv" (Some "env1")
     = "srv (environment env1)"
     && R.delegation_tools
        = [ "create_thread"; "send_message_to_thread";
            "fork_thread" ]
     && R.dynamic_tools_max_response_bytes = 8_000
     && R.live_call_model = "gpt-live-1.1-codex");
  check "body root startup thread usage surface"
    (let module R = Codex_root_startup_thread_usage_surface in
     R.reactive_retained_reads = 8
     && R.sidebar_image_supported_format "WebP"
     && not (R.sidebar_image_supported_format "Bmp")
     && R.shortcut_help_column_gap = 4);
  check "body root selection session server surface"
    (let module R =
       Codex_root_selection_session_server_surface in
     R.selection_granularity_from_clicks 2 = "Word"
     && R.multi_click_interval_ms = 400
     && R.daemon_update_command_args "ThisCli"
        = [ "app-server"; "daemon"; "update"; "--from-cli";
            "--yes" ]
     && R.version_filename = "version.json");
  check "body dot markdown streaming notify surface"
    (let module D = Codex_dot_markdown_streaming_notify_surface in
     D.max_math_bytes = 4096
     && D.has_closing_fence_plan ~block:"```rust"
          ~suffix:"\n```\n"
     && D.notification_backend_for_method ~method_:"Bel"
          ~osc9_detected:true
        = D.Bel D.Bel_backend
     && D.document_links_for_session ~mode:"Cloud"
          ~enabled:true
        = "Cloud");
  check "body render terminal history transcript surface"
    (let module R =
       Codex_render_terminal_history_transcript_surface in
     R.raw_diff_summary_width = 10_000
     && R.max_artifact_candidates = 16
     && R.osc_payload_end "abc\007rest" = Some (3, 1)
     && R.find_subslice "hello" "ll" = Some 2
     && List.length R.model_themes = 6);
  check "body analytics dashboard plot surface"
    (let module A = Codex_analytics_dashboard_plot_surface in
     A.series_colors = [ "Cyan"; "Magenta"; "Green"; "Reset" ]
     && A.axis_max 0.0 A.Unit_tokens = 2.0
     && A.axis_max 0.0 A.Unit_credits = 1.0
     && A.axis_max 9.0 A.Unit_tokens = 10.0
     && A.list_params.A.tlp_limit = Some 100
     && A.join_columns [ "a" ] [ "b"; "c" ] 2
        = [ "a     b"; "      c" ]
     && A.has_complete_attribution
          [ { A.ar_date = "2026-01-01";
              A.ar_has_attribution = true } ]
          "2026-01-01" "2026-01-31"
        = Ok true);
  check "body analytics dashboard summary surface"
    (let module A = Codex_analytics_dashboard_plot_surface in
     let module S = Codex_analytics_dashboard_summary_surface in
     S.count_value (Some 1234567) = "1,234,567"
     && S.count_value None = "—"
     && (match
           S.filtered_history
             ~records:
               [ { S.tr_date = "2026-01-02";
                   S.tr_groups =
                     Some
                       [ { S.tg_model = "m";
                           S.tg_counts =
                             [ Some 1.0; Some 2.0; Some 3.0 ];
                           S.tg_total = None } ] } ]
             ~grouping:S.Group_by_model
             ~start_date:"2026-01-01" ~end_date:"2026-01-31"
             ~model_filter:None ~updated_at:None
         with
         | Ok history ->
             history.A.ah_data
             = [ { A.ad_date = "2026-01-02"; A.ad_total = 6.0;
                   A.ad_values =
                     [ { A.dv_key = "m"; A.dv_label = "m";
                         A.dv_value = 6.0 } ] } ]
         | Error _ -> false));
  check "body recap empty state animation surface"
    (let module R = Codex_recap_empty_state_animation_surface in
     R.sample_rate = 48_000
     && R.width = 320 && R.height = 144
     && R.quantity 1234 "prompt" = "1,234 prompts"
     && R.quantity 1 "day" = "1 day"
     && R.goal_time 30 = "under a minute"
     && R.goal_time (26 * 3600) = "1 day and 2 hours"
     && List.length R.notes = 38
     && List.length R.arc = 10
     && R.static_fade_ms = 400 && R.loop_seconds = 7.2
     && R.image_succeeded ~status:"generating"
          ~image:(R.Image_inline "x")
          ~saved_path:(Some "/tmp/x")
     && not
          (R.image_succeeded ~status:"generating"
             ~image:(R.Image_inline "") ~saved_path:None)
     && List.length
          (R.bezier
             [ (0.0, 0.0); (1.0, 1.0); (2.0, 1.0); (3.0, 0.0) ])
        = 11);
  check "body ui tree render checks"
    (let module U = Codex_ui_tree_render_checks in
     List.length U.all_cases = 116
     && (U.exactly_fitting_halfwidth_voiced_katakana_is_visible ()).U.expect
        = [ "ｶﾞ" ]
     && (U.between_rounds_each_fractional_position_to_the_nearest_cell ())
          .U.expect
        = [ "A  B C  D E  F" ]);
  check "body markdown render checks"
    (let module M = Codex_markdown_render_checks in
     List.length M.all_cases = 123
     && (M.paragraph_multiple ()).M.expect
        = [ "Paragraph 1"; ""; "Paragraph 2" ]
     && (M.horizontal_rule_renders_em_dashes ()).M.expect
        = [ "Before"; ""; "———"; ""; "After" ]);
  check "body keymap chords checks"
    (let module K = Codex_keymap_chords_checks in
     List.length K.all_scenarios = 32
     && K.binding "ctrl-x" = "One(ctrl-x)"
     && K.bindings [ "a"; "b" ] = "Many[a; b]");
  check "body status surface preview checks"
    (let module S = Codex_status_surface_preview_checks in
     List.length S.all_scenarios = 23
     && List.length (S.cache_rate_limit_snapshot ()).S.steps = 1);
  check "body live palette checks"
    (let module L = Codex_live_palette_checks in
     List.length L.all_scenarios = 11
     && L.status = "\x1b[?2031$p"
     && L.draft_color [ ("x", "red"); ("λ", "blue") ]
        = Some "blue"
     && L.draft_color [ ("x", "red") ] = None);
  check "body vim register checks"
    (let module V = Codex_vim_register_checks in
     List.length V.all_scenarios = 22
     && V.skill_path = "/original/skill/SKILL.md");
  check "body transcript text checks"
    (let module T = Codex_transcript_text_checks in
     List.length T.all_scenarios = 23);
  check "body history cell checks"
    (let module H = Codex_history_cell_checks in
     List.length H.all_scenarios = 130
     && H.width = 44
     && String.length H.small_png_base64 = 96
     && List.length (H.connected_server_version_notice_snapshot ()).H.steps
        >= 3);
  check "body transcript view select checks"
    (let module T = Codex_transcript_view_select_checks in
     List.length T.all_scenarios = 102
     && (T.make_test_cell ~text:"x" ~renders:(ref 0)).T.text = "x"
     && (T.make_mutable_history_cell ~version:(ref 1) ~renders:(ref 0))
          .T.version
        = ref 1);
  check "body transcript search copy checks"
    (let module S = Codex_transcript_search_copy_checks in
     List.length S.all_scenarios = 79
     && (S.make_test_cell "needle").S.payload = "needle"
     && List.length
          (S.entering_dot_messages_prefers_the_accepted_find_result ())
            .S.steps
        >= 5);
  check "body transcript input copy mode checks"
    (let module I = Codex_transcript_input_copy_mode_checks in
     List.length I.all_scenarios = 46);
  check "body chatwidget status indicator checks"
    (let module S = Codex_chatwidget_status_indicator_checks in
     List.length S.all_scenarios = 101
     && (S.make_width_cell ~recorded_width:(ref 69)).S.recorded_width
        = ref 69
     && List.length (S.ambient_pet_can_be_disabled ()).S.steps >= 2);
  check "body chatwidget footer layout checks"
    (let module F = Codex_chatwidget_footer_layout_checks in
     List.length F.all_scenarios = 100
     && (F.make_footer_command_runner ()).F.runner = ());
  check "body chatwidget slash queue goal checks"
    (let module Q = Codex_chatwidget_slash_queue_goal_checks in
     List.length Q.all_scenarios = 88
     && List.length (Q.force_pet_image_support ()).Q.steps = 1);
  check "body chatwidget slash picker session checks"
    (let module P = Codex_chatwidget_slash_picker_session_checks in
     List.length P.all_scenarios = 88);
  check "body chatwidget test helpers checks"
    (let module H = Codex_chatwidget_test_helpers_checks in
     List.length H.all_scenarios = 101
     && String.length H.completion_footer_pattern > 100
     && List.length (H.test_config ()).H.steps >= 5);
  check "body chatwidget popups model checks"
    (let module P = Codex_chatwidget_popups_model_checks in
     List.length P.all_scenarios = 51);
  check "body chatwidget settings panel checks"
    (let module S = Codex_chatwidget_settings_panel_checks in
     List.length S.all_scenarios = 51);
  check "body chatwidget composer submission checks"
    (let module C = Codex_chatwidget_composer_submission_checks in
     List.length C.all_scenarios = 91);
  check "body chatwidget permissions checks"
    (let module P = Codex_chatwidget_permissions_checks in
     List.length P.all_scenarios = 56);
  check "body chatwidget startup status checks"
    (let module S = Codex_chatwidget_startup_status_checks in
     List.length S.all_scenarios = 42);
  check "body chatwidget activity terminal checks"
    (let module A = Codex_chatwidget_activity_terminal_checks in
     List.length A.all_scenarios = 29
     && A.prefix = "The top is PR #42.\n\n"
     && A.activity = "\u{2022} Completed `/root/stack_tip`\n");
  check "body chatwidget usage checks"
    (let module U = Codex_chatwidget_usage_checks in
     List.length U.all_scenarios = 58
     && U.test_overlay_view_id = "usage-test-overlay");
  check "body chatwidget thread usage checks"
    (let module T = Codex_chatwidget_thread_usage_checks in
     List.length T.all_scenarios = 26);
  check "body chatwidget plan mode checks"
    (let module P = Codex_chatwidget_plan_mode_checks in
     List.length P.all_scenarios = 70);
  check "body chatwidget exec flow checks"
    (let module E = Codex_chatwidget_exec_flow_checks in
     List.length E.all_scenarios = 54);
  check "body chatwidget questions checks"
    (let module Q = Codex_chatwidget_questions_checks in
     List.length Q.all_scenarios = 48);
  check "body chatwidget review mode checks"
    (let module R = Codex_chatwidget_review_mode_checks in
     List.length R.all_scenarios = 44
     && List.length R.tiny_png_bytes = 68
     && List.hd R.tiny_png_bytes = 137);
  check "body chatwidget goal statusline checks"
    (let module G = Codex_chatwidget_goal_statusline_checks in
     List.length G.all_scenarios = 60
     && (G.make_reader ~collector:"c" ~metrics:"m" ~chat:"chat"
           ~owner:"o" ~events:"e" ~requests:"r").G.chat
        = "chat"
     && G.contract_tests_module
        = "#[path = \"statusline_contract_tests.rs\"] mod contract_tests;");
  check "body chatwidget realtime controls checks"
    (let module R = Codex_chatwidget_realtime_controls_checks in
     List.length R.all_scenarios = 39
     && (R.make_plain_transcript_cell "hi").R.plain_text = "hi"
     && R.plain_transcript_cell_display_prefix = "› ");
  check "body chatwidget realtime lifecycle checks"
    (let module R = Codex_chatwidget_realtime_lifecycle_checks in
     List.length R.all_scenarios = 72);
  check "body chatwidget realtime transcript checks"
    (let module R = Codex_chatwidget_realtime_transcript_checks in
     List.length R.all_scenarios = 46);
  check "body chatwidget rendering approval checks"
    (let module R = Codex_chatwidget_rendering_approval_checks in
     List.length R.all_scenarios = 41
     && List.length R.chatwidget_test_modules = 62
     && (R.make_counting_history_cell ~desired_height_calls:(ref 1)
           ~display_lines_calls:(ref 2) ~desired_height:3 ~line_count:4
           ~stable_height:true).R.line_count
        = 4
     && R.presentation_cell_line "compact" "x" = "compact x");
  check "body chatwidget app server checks"
    (let module A = Codex_chatwidget_app_server_checks in
     List.length A.all_scenarios = 58
     && A.safety_buffering_header_text
        = "Giving this request a little extra thought");
  check "body chatwidget compaction completion checks"
    (let module C = Codex_chatwidget_compaction_completion_checks in
     List.length C.all_scenarios = 29 && C.completed_at = 1_700_000_000);
  check "body chatwidget activity copy goal checks"
    (let module A = Codex_chatwidget_activity_copy_goal_checks in
     List.length A.all_scenarios = 40);
  check "body chatwidget guardian history checks"
    (let module G = Codex_chatwidget_guardian_history_checks in
     List.length G.all_scenarios = 64);
  check "body chatwidget mcp model checks"
    (let module M = Codex_chatwidget_mcp_model_checks in
     List.length M.all_scenarios = 60
     && M.error_message
        = "Responses API returned misalignment_policy_violation");
  check "body chatwidget permission plugin question checks"
    (let module P =
       Codex_chatwidget_permission_plugin_question_checks
     in
     List.length P.all_scenarios = 37
     && List.length P.main_inputs = 3
     && P.draft = "Review the current changes\nfor safety  ");
  check "body chatwidget reasoning session side checks"
    (let module R = Codex_chatwidget_reasoning_session_side_checks in
     List.length R.all_scenarios = 45);
  check "body bottom pane exec voice warnings checks"
    (let module B = Codex_bottom_pane_exec_voice_warnings_checks in
     List.length B.all_scenarios = 26
     && B.test_pane_symbol (B.make_test_pane ~presentation:"Inline")
          ~is_top:false
        = "."
     && B.test_pane_desired_height = 3);
  check "body root update width wrapping checks"
    (let module W = Codex_root_update_width_wrapping_checks in
     List.length W.all_scenarios = 75
     && W.reuse_tests_module
        = "#[path = \"wrapping_reuse_tests.rs\"] mod reuse_tests;");
  check "body custom terminal notification contrast checks"
    (let module C =
       Codex_custom_terminal_notification_contrast_checks
     in
     List.length C.all_scenarios = 41 && C.notification_method_pin
     && C.notification_capability_pin && C.osc_sequence_pin
     && C.osc_ghostty_truncation_pin && C.contrast_pin);
  check "body render highlight renderable checks"
    (let module R = Codex_render_highlight_renderable_checks in
     List.length R.all_scenarios = 58
     && R.highlight_test_statics_pin && R.renderable_shape_pin);
  check "body terminal capability image keyboard checks"
    (let module T =
       Codex_terminal_capability_image_keyboard_checks
     in
     List.length T.all_scenarios = 39
     && T.resize_reflow_max_rows_pin && T.keyboard_modes_pin
     && (T.make_env_var_guard ~name:"TERM" ~previous:"xterm").T.name
        = "TERM");
  check "body terminal probe tmux replay checks"
    (let module T = Codex_terminal_probe_tmux_replay_checks in
     List.length T.all_scenarios = 61 && T.terminal_probe_color_pin);
  check "body tui alternate event frame checks"
    (let module T = Codex_tui_alternate_event_frame_checks in
     List.length T.all_scenarios = 40 && T.frame_rate_limiter_pin);
  check "body tui image owned screen checks"
    (let module T = Codex_tui_image_owned_screen_checks in
     List.length T.all_scenarios = 48 && T.owned_screen_env_pin);
  check "body tui windows console input checks"
    (let module T = Codex_tui_windows_console_input_checks in
     List.length T.all_scenarios = 38 && T.windows_input_pin);
  check "body resume session archive checks"
    (let module R = Codex_resume_session_archive_checks in
     List.length R.all_scenarios = 50 && R.resume_session_pin);
  check "body startup draft hooks checks"
    (let module S = Codex_startup_draft_hooks_checks in
     List.length S.all_scenarios = 64 && S.slash_alias_pin
     && S.submission_tests_module = "mod submission_tests;");
  check "body status style shimmer checks"
    (let module S = Codex_status_style_shimmer_checks in
     List.length S.all_scenarios = 44 && S.status_style_pin);
  check "body terminal hyperlink palette checks"
    (let module T = Codex_terminal_hyperlink_palette_checks in
     List.length T.all_scenarios = 41 && T.terminal_title_pin);
  check "body test support text theme checks"
    (let module T = Codex_test_support_text_theme_checks in
     List.length T.all_scenarios = 50 && T.text_formatting_pin);
  check "body tooltip tool tui startup checks"
    (let module T = Codex_tooltip_tool_tui_startup_checks in
     List.length T.all_scenarios = 38 && T.tui_startup_pin);
  check "body turn end unarchive update checks"
    (let module T = Codex_turn_end_unarchive_update_checks in
     List.length T.all_scenarios = 29 && T.update_prompt_pin);
  check "body composer slash argument sparkle checks"
    (let module C = Codex_composer_slash_argument_sparkle_checks in
     List.length C.all_scenarios = 62 && C.slash_sparkle_pin);
  check "body composer status surface effort checks"
    (let module C = Codex_composer_status_surface_effort_checks in
     List.length C.all_scenarios = 50 && C.status_surface_pin);
  check "body command popup effort ignition checks"
    (let module C = Codex_command_popup_effort_ignition_checks in
     List.length C.all_scenarios = 55 && C.command_popup_effort_pin);
  check "body experimental feedback footer checks"
    (let module E = Codex_experimental_feedback_footer_checks in
     List.length E.all_scenarios = 45 && E.feedback_footer_pin);
  check "body hooks browser mentions checks"
    (let module H = Codex_hooks_browser_mentions_checks in
     List.length H.all_scenarios = 44 && H.hooks_mentions_pin);
  check "body list selection view checks"
    (let module L = Codex_list_selection_view_checks in
     List.length L.all_scenarios = 50 && L.list_selection_pin);
  check "body bottom pane view stack checks"
    (let module B = Codex_bottom_pane_view_stack_checks in
     List.length B.all_scenarios = 50 && B.bottom_pane_stack_pin);
  check "body multi select pending picker checks"
    (let module M = Codex_multi_select_pending_picker_checks in
     List.length M.all_scenarios = 42 && M.multi_select_pending_pin);
  check "body request user input form checks"
    (let module R = Codex_request_user_input_form_checks in
     List.length R.all_scenarios = 44
     && R.request_user_input_form_pin);
  check "body request user input question checks"
    (let module R = Codex_request_user_input_question_checks in
     List.length R.all_scenarios = 58
     && R.request_user_input_question_pin);
  check "body selection skill slash checks"
    (let module S = Codex_selection_skill_slash_checks in
     List.length S.all_scenarios = 66
     && S.selection_skill_slash_pin);
  check "body status line banner checks"
    (let module S = Codex_status_line_banner_checks in
     List.length S.all_scenarios = 38 && S.status_line_banner_pin);
  check "body textarea editing checks"
    (let module T = Codex_textarea_editing_checks in
     List.length T.all_scenarios = 53 && T.textarea_editing_pin);
  check "body textarea cursor wrap checks"
    (let module T = Codex_textarea_cursor_wrap_checks in
     List.length T.all_scenarios = 53
     && T.textarea_cursor_wrap_pin);
  check "body textarea image hyperlink mouse checks"
    (let module M = Codex_textarea_image_hyperlink_mouse_checks in
     List.length M.all_scenarios = 28 && M.textarea_image_hyperlink_pin && M.linkedCell_decl <> "");
  check "body textarea vim motion operator checks"
    (let module M = Codex_textarea_vim_motion_operator_checks in
     List.length M.all_scenarios = 24 && M.textarea_vim_motion_pin);
  check "body textarea vim text object checks"
    (let module M = Codex_textarea_vim_text_object_checks in
     List.length M.all_scenarios = 24 && M.textarea_vim_text_object_pin);
  check "body textarea wrapping title setup checks"
    (let module M = Codex_textarea_wrapping_title_setup_checks in
     List.length M.all_scenarios = 30 && M.textarea_wrapping_title_pin);
  check "body app link view checks"
    (let module M = Codex_app_link_view_checks in
     List.length M.all_scenarios = 26 && M.app_link_view_pin);
  check "body approval overlay checks"
    (let module M = Codex_approval_overlay_checks in
     List.length M.all_scenarios = 46 && M.approval_overlay_pin);
  check "body async question state checks"
    (let module M = Codex_async_question_state_checks in
     List.length M.all_scenarios = 28 && M.async_question_state_pin);
  check "body composer footer shell vim checks"
    (let module M = Codex_composer_footer_shell_vim_checks in
     List.length M.all_scenarios = 45 && M.composer_footer_shell_pin && M.effort_tests_module = "mod effort_tests;" && M.enter_tests_module = "mod enter_tests;");
  check "body composer skill plugin mention checks"
    (let module M = Codex_composer_skill_plugin_mention_checks in
     List.length M.all_scenarios = 52 && M.composer_skill_plugin_pin);
  check "body composer at token paste submit checks"
    (let module M = Codex_composer_at_token_paste_submit_checks in
     List.length M.all_scenarios = 50 && M.composer_at_token_pin && M.large_mixed_payload_const <> "");
  check "body composer queue slash completion checks"
    (let module M = Codex_composer_queue_slash_completion_checks in
     List.length M.all_scenarios = 45 && M.composer_queue_slash_pin);
  check "body composer paste image external edit checks"
    (let module M = Codex_composer_paste_image_external_edit_checks in
     List.length M.all_scenarios = 42 && M.composer_paste_image_pin);
  check "body composer agents blockquote edit checks"
    (let module M = Codex_composer_agents_blockquote_edit_checks in
     List.length M.all_scenarios = 53 && M.composer_agents_blockquote_pin);
  check "body composer edit history search checks"
    (let module M = Codex_composer_edit_history_search_checks in
     List.length M.all_scenarios = 53 && M.composer_edit_history_search_pin);
  check "body composer history mouse reconnect checks"
    (let module M = Codex_composer_history_mouse_reconnect_checks in
     List.length M.all_scenarios = 66 && M.composer_history_reconnect_pin);
  check "body clipboard copy paste config checks"
    (let module M = Codex_clipboard_copy_paste_config_checks in
     List.length M.all_scenarios = 51 && M.clipboard_config_pin && M.memoryClipboard_decl <> "" && M.status_const <> "");
  check "body keymap conflict unicode voice checks"
    (let module M = Codex_keymap_conflict_unicode_voice_checks in
     List.length M.all_scenarios = 38 && M.keymap_conflict_voice_pin);
  check "body keymap setup onboarding auth checks"
    (let module M = Codex_keymap_setup_onboarding_auth_checks in
     List.length M.all_scenarios = 47 && M.keymap_setup_onboarding_auth_pin
     && M.production_length_auth_url_const <> "");
  check "body onboarding screen trust exec checks"
    (let module M = Codex_onboarding_screen_trust_exec_checks in
     List.length M.all_scenarios = 47 && M.onboarding_trust_exec_pin);
  check "body history cell activity mcp checks"
    (let module M = Codex_history_cell_activity_mcp_checks in
     List.length M.all_scenarios = 51 && M.history_activity_mcp_pin);
  check "body history separator transcript follow checks"
    (let module M = Codex_history_separator_transcript_follow_checks in
     List.length M.all_scenarios = 53 && M.history_separator_follow_pin);
  check "body transcript view layout footer checks"
    (let module M = Codex_transcript_view_layout_footer_checks in
     List.length M.all_scenarios = 53 && M.transcript_layout_footer_pin
     && M.activity_cell_decl <> "");
  check "body transcript view selection table checks"
    (let module M = Codex_transcript_view_selection_table_checks in
     List.length M.all_scenarios = 48 && M.transcript_selection_table_pin
     && M.table_const <> "" && M.tab_tests_mod_decl <> "");
  check "body dot markdown render checks"
    (let module M = Codex_dot_markdown_render_checks in
     List.length M.all_scenarios = 47 && M.dot_markdown_render_pin);
  check "body markdown math mermaid link checks"
    (let module M = Codex_markdown_math_mermaid_link_checks in
     List.length M.all_scenarios = 55
     && M.markdown_math_mermaid_link_pin
     && M.display_tests_mod_decl <> ""
     && M.rendering_static <> "" && M.document_links_static <> "");
  check "body streaming controller fence checks"
    (let module M = Codex_streaming_controller_fence_checks in
     List.length M.all_scenarios = 59
     && M.streaming_controller_fence_pin
     && M.preview_tests_mod_decl <> "");
  check "body streaming render table checks"
    (let module M = Codex_streaming_render_table_checks in
     List.length M.all_scenarios = 53
     && M.streaming_render_table_pin && M.parsedLine_decl <> "");
  check "body ui tree visual fixture checks"
    (let module M = Codex_ui_tree_visual_fixture_checks in
     List.length M.all_scenarios = 41
     && M.ui_tree_visual_fixture_pin && M.visits_static <> ""
     && M.fixture_dir_const <> "" && M.fixture_decl <> ""
     && M.cellStyle_decl <> "" && M.fixtureUpdate_decl <> "");
  check "body app server session catalog checks"
    (let module M = Codex_app_server_session_catalog_checks in
     List.length M.all_scenarios = 49
     && M.app_server_session_catalog_pin
     && M.preview_tests_mod_decl <> ""
     && M.test_stack_size_bytes_const <> ""
     && M.test_stack_size_bytes_const_2 <> "");
  check "body external agent ide pager checks"
    (let module M = Codex_external_agent_ide_pager_checks in
     List.length M.all_scenarios = 42
     && M.external_agent_ide_pager_pin
     && M.maximumHeightRenderable_decl <> "");
  check "body pager transcript resume archive checks"
    (let module M =
       Codex_pager_transcript_resume_archive_checks
     in
     List.length M.all_scenarios = 36
     && M.pager_transcript_resume_archive_pin
     && M.testCell_decl <> "");
  check "body resume picker sources catalog checks"
    (let module M = Codex_resume_picker_sources_catalog_checks in
     List.length M.all_scenarios = 21
     && M.resume_picker_sources_catalog_pin);
  check "body session logs sleep daemon checks"
    (let module M = Codex_session_logs_sleep_daemon_checks in
     List.length M.all_scenarios = 22
     && M.session_logs_sleep_daemon_pin
     && M.featureOverride_decl <> "");
  check "body suite focus palette startup checks"
    (let module M = Codex_suite_focus_palette_startup_checks in
     List.length M.all_scenarios = 40
     && M.suite_focus_palette_startup_pin
     && M.startup_timeout_const <> ""
     && M.focus_input_timeout_const <> ""
     && M.focus_probe_input_const <> "");
  check "body suite resize vt100 worktree checks"
    (let module M = Codex_suite_resize_vt100_worktree_checks in
     List.length M.all_scenarios = 50
     && M.suite_resize_vt100_worktree_pin
     && M.tmuxSession_decl <> "" && M.testScenario_decl <> "");
  check "body analytics account activity chat checks"
    (let module M = Codex_analytics_account_activity_chat_checks in
     List.length M.all_scenarios = 42
     && M.analytics_account_activity_chat_pin);
  check "body analytics client connection data checks"
    (let module M = Codex_analytics_client_connection_data_checks in
     List.length M.all_scenarios = 39
     && M.analytics_client_connection_data_pin
     && M.testServer_decl <> ""
     && M.profile_identity_mod_decl <> "");
  check "body analytics navigation plan plot checks"
    (let module M = Codex_analytics_navigation_plan_plot_checks in
     List.length M.all_scenarios = 42
     && M.analytics_navigation_plan_plot_pin);
  check "body analytics recovery summary pets catalog checks"
    (let module M =
       Codex_analytics_recovery_summary_pets_catalog_checks
     in
     List.length M.all_scenarios = 35
     && M.analytics_recovery_summary_pets_catalog_pin
     && M.end_date_const <> "" && M.tool_daily_const <> ""
     && M.groups_const <> "" && M.test_spritesheet_static <> "");
  check "body pets image model picker checks"
    (let module M = Codex_pets_image_model_picker_checks in
     List.length M.all_scenarios = 45
     && M.pets_image_model_picker_pin
     && M.child_const <> "" && M.failingWriter_decl <> "");
  check "body pets sixel recap status helpers checks"
    (let module M = Codex_pets_sixel_recap_status_helpers_checks in
     List.length M.all_scenarios = 28
     && M.pets_sixel_recap_status_helpers_pin
     && M.expected_transparent_background_dcs_const <> "");
  check "body status card permissions limits checks"
    (let module M = Codex_status_card_permissions_limits_checks in
     List.length M.all_scenarios = 48
     && M.status_card_permissions_limits_pin);
  check "body status usage indicator provider tooltip analytics checks"
    (let module M =
       Codex_status_usage_indicator_provider_tooltip_analytics_checks
     in
     List.length M.all_scenarios = 38
     && M.status_usage_indicator_provider_tooltip_analytics_pin
     && M.call_decl <> "" && M.requests_decl <> ""
     && M.account_layout_mod_decl <> ""
     && M.consumer_refresh_mod_decl <> ""
     && M.tools_panel_mod_decl <> ""
     && M.terminal_styles_mod_decl <> ""
     && M.chats_table_mod_decl <> "");
  check "body backtrack command approval session bootstrap checks"
    (let module M =
       Codex_backtrack_command_approval_session_bootstrap_checks
     in
     List.length M.all_scenarios = 45
     && M.backtrack_command_approval_session_bootstrap_pin);
  check "body session lifecycle directives questions branch checks"
    (let module M =
       Codex_session_lifecycle_directives_questions_branch_checks
     in
     List.length M.all_scenarios = 42
     && M.session_lifecycle_directives_questions_branch_pin
     && M.fakeResponse_decl <> "" && M.fakeRunner_decl <> "");
  check "body clipboard copy html paste clock checks"
    (let module M = Codex_clipboard_copy_html_paste_clock_checks in
     List.length M.all_scenarios = 44
     && M.clipboard_copy_html_paste_clock_pin
     && M.pasted_search_query_tests_mod_decl <> ""
     && M.pasted_paths_tests_mod_decl <> "");
  check "body config terminal cwd daemon checks"
    (let module M = Codex_config_terminal_cwd_daemon_checks in
     List.length M.all_scenarios = 48
     && M.config_terminal_cwd_daemon_pin
     && M.shading_mod_decl <> "" && M.captureBackend_decl <> ""
     && M.rendered_frames_static <> "");
  check "body daybreak debug config device login diff checks"
    (let module M =
       Codex_daybreak_debug_config_device_login_diff_checks
     in
     List.length M.all_scenarios = 42
     && M.daybreak_debug_config_device_login_diff_pin);
  check "body diff gallery theme wrap checks"
    (let module M = Codex_diff_gallery_theme_wrap_checks in
     List.length M.all_scenarios = 43
     && M.diff_gallery_theme_wrap_pin);
  check "body dynamic tools empty state exec checks"
    (let module M = Codex_dynamic_tools_empty_state_exec_checks in
     List.length M.all_scenarios = 35
     && M.dynamic_tools_empty_state_exec_pin);
  check "body external editor footer checks"
    (let module M = Codex_external_editor_footer_checks in
     List.length M.all_scenarios = 26
     && M.external_editor_footer_pin
     && M.envguard_decl <> ""
     && M.buffer_tests_decl <> ""
     && M.editorpaths_decl <> "");
  check "body git diff directives goal image checks"
    (let module M = Codex_git_diff_directives_goal_image_checks in
     List.length M.all_scenarios = 32
     && M.git_diff_directives_goal_image_pin
     && M.staged_args_const <> ""
     && M.fakeresponse_decl <> ""
     && M.fakerunner_decl <> ""
     && M.local_runner_const <> ""
     && M.localrunner_decl <> "");
  check "body inline visualization iterm key hint checks"
    (let module M = Codex_inline_visualization_iterm_key_hint_checks in
     List.length M.all_scenarios = 44
     && M.inline_visualization_iterm_key_hint_pin
     && M.root_resolutions_static <> ""
     && M.code_block_scans_static <> ""
     && M.label_tests_decl <> "");
  check "body keymap shadowing pruning checks"
    (let module M = Codex_keymap_shadowing_pruning_checks in
     List.length M.all_scenarios = 47
     && M.keymap_shadowing_pruning_pin);
  check "body keymap conflict fixed parse checks"
    (let module M = Codex_keymap_conflict_fixed_parse_checks in
     List.length M.all_scenarios = 37
     && M.keymap_conflict_fixed_parse_pin);
  check "body keymap setup picker debug checks"
    (let module M = Codex_keymap_setup_picker_debug_checks in
     List.length M.all_scenarios = 43
     && M.keymap_setup_picker_debug_pin);
  check "body key capture replacement startup checks"
    (let module M = Codex_key_capture_replacement_startup_checks in
     List.length M.all_scenarios = 32
     && M.key_capture_replacement_startup_pin);
  check "body daemon lookup live wrap auth checks"
    (let module M = Codex_daemon_lookup_live_wrap_auth_checks in
     List.length M.all_scenarios = 43
     && M.daemon_lookup_live_wrap_auth_pin);
  check "body local settings managed markdown copy checks"
    (let module M = Codex_local_settings_managed_markdown_copy_checks in
     List.length M.all_scenarios = 38
     && M.local_settings_managed_markdown_copy_pin
     && M.model_tests_decl <> "");
  check "body markdown copy render table checks"
    (let module M = Codex_markdown_copy_render_table_checks in
     List.length M.all_scenarios = 44
     && M.markdown_copy_render_table_pin);
  check "body markdown stream migration motion checks"
    (let module M = Codex_markdown_stream_migration_motion_checks in
     List.length M.all_scenarios = 38
     && M.markdown_stream_migration_motion_pin);
  check "body multi agents named lookup oss checks"
    (let module M = Codex_multi_agents_named_lookup_oss_checks in
     List.length M.all_scenarios = 32
     && M.multi_agents_named_lookup_oss_pin
     && M.child_env_const <> ""
     && M.presentation_tests_decl <> "");
  check "body pager permission reactive resume footer checks"
    (let module M = Codex_pager_permission_reactive_resume_footer_checks in
     List.length M.all_scenarios = 38
     && M.pager_permission_reactive_resume_footer_pin
     && M.key_a_const <> ""
     && M.key_b_const <> ""
     && M.color_tests_decl <> ""
     && M.pagination_error_tests_decl <> "");
  check "body resume hint progress transcript checks"
    (let module M = Codex_resume_hint_progress_transcript_checks in
     List.length M.all_scenarios = 42
     && M.resume_hint_progress_transcript_pin);
  check "body resume density navigation checks"
    (let module M = Codex_resume_density_navigation_checks in
     List.length M.all_scenarios = 33
     && M.resume_density_navigation_pin);
  check "body resume transcript activity agent center checks"
    (let module M = Codex_resume_transcript_activity_agent_center_checks in
     List.length M.all_scenarios = 33
     && M.resume_transcript_activity_agent_center_pin
     && M.activitykind_decl <> ""
     && M.wheel_down_const <> "");
  check "body agent center navigation overview actions checks"
    (let module M = Codex_agent_center_navigation_overview_actions_checks in
     List.length M.all_scenarios = 46
     && M.agent_center_navigation_overview_actions_pin
     && M.progress_tests_decl <> "");
  check "body overview discovery pins preload checks"
    (let module M = Codex_overview_discovery_pins_preload_checks in
     List.length M.all_scenarios = 38
     && M.overview_discovery_pins_preload_pin);
  check "body overview rows details refresh checks"
    (let module M = Codex_overview_rows_details_refresh_checks in
     List.length M.all_scenarios = 38
     && M.overview_rows_details_refresh_pin
     && M.overview_timestamp_const <> "");
  check "body overview grouping command usage checks"
    (let module M = Codex_overview_grouping_command_usage_checks in
     List.length M.all_scenarios = 39
     && M.overview_grouping_command_usage_pin
     && M.resumeroundtrip_decl <> "");
  check "body event targets requests background cloud checks"
    (let module M = Codex_event_targets_requests_background_cloud_checks in
     List.length M.all_scenarios = 37
     && M.event_targets_requests_background_cloud_pin);
  check "body config panel persistence connector daemon checks"
    (let module M = Codex_config_panel_persistence_connector_daemon_checks in
     List.length M.all_scenarios = 38
     && M.config_panel_persistence_connector_daemon_pin
     && M.mockresponses_decl <> "");
  check "body dots automation directory checks"
    (let module M = Codex_dots_automation_directory_checks in
     List.length M.all_scenarios = 32
     && M.dots_automation_directory_pin);
  check "body dots reader reply history checks"
    (let module M = Codex_dots_reader_reply_history_checks in
     List.length M.all_scenarios = 35
     && M.dots_reader_reply_history_pin);
  check "body dots reply empty history input checks"
    (let module M = Codex_dots_reply_empty_history_input_checks in
     List.length M.all_scenarios = 42
     && M.dots_reply_empty_history_input_pin
     && M.ownership_tests_decl <> "");
  check "body loaded welcome native owned browsing input checks"
    (let module M = Codex_loaded_welcome_native_owned_browsing_input_checks in
     List.length M.all_scenarios = 39
     && M.loaded_welcome_native_owned_browsing_input_pin
     && M.follow_tests_decl <> "");
  check "body owned transcript details search scroll checks"
    (let module M = Codex_owned_transcript_details_search_scroll_checks in
     List.length M.all_scenarios = 40
     && M.owned_transcript_details_search_scroll_pin);
  check "body pending replay plugin provider checks"
    (let module M = Codex_pending_replay_plugin_provider_checks in
     List.length M.all_scenarios = 42
     && M.pending_replay_plugin_provider_pin);
  check "body recap history caps deadline checks"
    (let module M = Codex_recap_history_caps_deadline_checks in
     List.length M.all_scenarios = 39
     && M.recap_history_caps_deadline_pin);
  check "body recap remote resize reply paste safety checks"
    (let module M = Codex_recap_remote_resize_reply_paste_safety_checks in
     List.length M.all_scenarios = 35
     && M.recap_remote_resize_reply_paste_safety_pin
     && M.ssh_unavailable_const <> "");
  check "body session side sidebar document checks"
    (let module M = Codex_session_side_sidebar_document_checks in
     List.length M.all_scenarios = 37
     && M.session_side_sidebar_document_pin
     && M.windows_preview_tests_decl <> "");
  check "body sidebar files startup statusline resume checks"
    (let module M = Codex_sidebar_files_startup_statusline_resume_checks in
     List.length M.all_scenarios = 37
     && M.sidebar_files_startup_statusline_resume_pin
     && M.token_const <> "");
  check "body test support app replay checks"
    (let module M = Codex_test_support_app_replay_checks in
     List.length M.all_scenarios = 31
     && M.test_support_app_replay_pin
     && M.cloud_feedback_decl <> "");
  check "body app replay agent picker checks"
    (let module M = Codex_app_replay_agent_picker_checks in
     List.length M.all_scenarios = 34
     && M.app_replay_agent_picker_pin
     && M.notifyondrop_decl <> "");
  check "body agent picker memory guardian approval checks"
    (let module M = Codex_agent_picker_memory_guardian_approval_checks in
     List.length M.all_scenarios = 28
     && M.agent_picker_memory_guardian_approval_pin
     && M.duringopen_decl <> "");
  check "body inactive approval side fork discard checks"
    (let module M = Codex_inactive_approval_side_fork_discard_checks in
     List.length M.all_scenarios = 39
     && M.inactive_approval_side_fork_discard_pin);
  check "body goal reflow feedback turn race checks"
    (let module M = Codex_goal_reflow_feedback_turn_race_checks in
     List.length M.all_scenarios = 39
     && M.goal_reflow_feedback_turn_race_pin);
  check "body backtrack resume cyber reconnect checks"
    (let module M = Codex_backtrack_resume_cyber_reconnect_checks in
     List.length M.all_scenarios = 37
     && M.backtrack_resume_cyber_reconnect_pin
     && M.active_reconnect_decl <> "");
  check "body reconnect navigation backend banner checks"
    (let module M = Codex_reconnect_navigation_backend_banner_checks in
     List.length M.all_scenarios = 38
     && M.reconnect_navigation_backend_banner_pin
     && M.delivery_decl <> "");
  check "body banner recovery backend ownership exit checks"
    (let module M = Codex_banner_recovery_backend_ownership_exit_checks in
     List.length M.all_scenarios = 39
     && M.banner_recovery_backend_ownership_exit_pin);
  check "body background exit task defaults buffered replay checks"
    (let module M = Codex_background_exit_task_defaults_buffered_replay_checks in
     List.length M.all_scenarios = 39
     && M.background_exit_task_defaults_buffered_replay_pin);
  check "body cloud rows config connector width disconnect checks"
    (let module M = Codex_cloud_rows_config_connector_width_disconnect_checks in
     List.length M.all_scenarios = 37
     && M.cloud_rows_config_connector_width_disconnect_pin
     && M.cloudnavigation_decl <> "");
  check "body disconnect fork sparkle history hydration checks"
    (let module M = Codex_disconnect_fork_sparkle_history_hydration_checks in
     List.length M.all_scenarios = 35
     && M.disconnect_fork_sparkle_history_hydration_pin
     && M.stack_size_decl <> "");
  check "body key chords layout vim sidebar checks"
    (let module M = Codex_key_chords_layout_vim_sidebar_checks in
     List.length M.all_scenarios = 48
     && M.key_chords_layout_vim_sidebar_pin);
  check "body local command mcp model catalog checks"
    (let module M = Codex_local_command_mcp_model_catalog_checks in
     List.length M.all_scenarios = 70
     && M.local_command_mcp_model_catalog_pin);
  check "body new session pagination patch permission checks"
    (let module M = Codex_new_session_pagination_patch_permission_checks in
     List.length M.all_scenarios = 72
     && M.new_session_pagination_patch_permission_pin);
  check "body plugin projectless rate limits realtime checks"
    (let module M = Codex_plugin_projectless_rate_limits_realtime_checks in
     List.length M.all_scenarios = 66
     && M.plugin_projectless_rate_limits_realtime_pin);
  check "body reasoning recap safety buffering saved chat checks"
    (let module M = Codex_reasoning_recap_safety_buffering_saved_chat_checks in
     List.length M.all_scenarios = 50
     && M.reasoning_recap_safety_buffering_saved_chat_pin);
  check "body session lifecycle cloud recovery question checks"
    (let module M = Codex_session_lifecycle_cloud_recovery_question_checks in
     List.length M.all_scenarios = 41
     && M.session_lifecycle_cloud_recovery_question_pin);
  check "body session lifecycle resume archive pagination checks"
    (let module M = Codex_session_lifecycle_resume_archive_pagination_checks in
     List.length M.all_scenarios = 50
     && M.session_lifecycle_resume_archive_pagination_pin);
  check "body side chat sidebar startup checks"
    (let module M = Codex_side_chat_sidebar_startup_checks in
     List.length M.all_scenarios = 70
     && M.side_chat_sidebar_startup_pin);
  check "body startup defaults warnings transcript turn checks"
    (let module M = Codex_startup_defaults_warnings_transcript_turn_checks in
     List.length M.all_scenarios = 68
     && M.startup_defaults_warnings_transcript_turn_pin);
  check "body unavailable verification view routing thread events checks"
    (let module M = Codex_unavailable_verification_view_routing_thread_events_checks in
     List.length M.all_scenarios = 77
     && M.unavailable_verification_view_routing_thread_events_pin);
  check "body thread goal title export verification warnings checks"
    (let module M = Codex_thread_goal_title_export_verification_warnings_checks in
     List.length M.all_scenarios = 80
     && M.thread_goal_title_export_verification_warnings_pin);
  check "body residual registry pins"
    Codex_transcription_residual_registry.registry_pins_hold;
  check "attribute activation app surface"
    Codex_attribute_activation_to_app_event_surface
    .attribute_activation_app_pin;
  check "attribute app event cli surface"
    Codex_attribute_app_event_to_cli_surface
    .attribute_app_event_cli_pin;
  check "attribute cli history cell surface"
    Codex_attribute_cli_to_history_cell_surface
    .attribute_cli_history_cell_pin;
  check "attribute history cell system sleep surface"
    Codex_attribute_history_cell_to_system_sleep_surface
    .attribute_history_cell_system_sleep_pin;
  check "attribute system sleep wrapping surface"
    Codex_attribute_system_sleep_to_wrapping_surface
    .attribute_system_sleep_wrapping_pin;
  check "attribute analytics plot right click paste surface"
    Codex_attribute_analytics_plot_to_right_click_paste_surface
    .attribute_analytics_plot_right_click_paste_pin;
  check "attribute right click paste key chords surface"
    Codex_attribute_right_click_paste_to_key_chords_surface
    .attribute_right_click_paste_key_chords_pin;
  check "attribute key chords thread events surface"
    Codex_attribute_key_chords_to_thread_events_surface
    .attribute_key_chords_thread_events_pin;
  check "attribute thread events warning notice surface"
    Codex_attribute_thread_events_to_warning_notice_surface
    .attribute_thread_events_warning_notice_pin;
  check "attribute warning notice long question surface"
    Codex_attribute_warning_notice_to_long_question_surface
    .attribute_warning_notice_long_question_pin;
  check "attribute long question app server surface"
    Codex_attribute_long_question_to_app_server_surface
    .attribute_long_question_app_server_pin;
  check "attribute app server questions surface"
    Codex_attribute_app_server_to_questions_surface
    .attribute_app_server_questions_pin;
  check "attribute questions clipboard worker surface"
    Codex_attribute_questions_to_clipboard_worker_surface
    .attribute_questions_clipboard_worker_pin;
  check "attribute clipboard worker ide context surface"
    Codex_attribute_clipboard_worker_to_ide_context_surface
    .attribute_clipboard_worker_ide_context_pin;
  check "attribute ide context markdown render surface"
    Codex_attribute_ide_context_to_markdown_render_surface
    .attribute_ide_context_markdown_render_pin;
  check "attribute markdown render startup draft surface"
    Codex_attribute_markdown_render_to_startup_draft_surface
    .attribute_markdown_render_startup_draft_pin;
  check "attribute startup draft copy mode surface"
    Codex_attribute_startup_draft_to_copy_mode_surface
    .attribute_startup_draft_copy_mode_pin;
  check "attribute copy mode ui tree surface"
    Codex_attribute_copy_mode_to_ui_tree_surface
    .attribute_copy_mode_ui_tree_pin;
  check "attribute ui tree test backend surface"
    Codex_attribute_ui_tree_to_test_backend_surface
    .attribute_ui_tree_test_backend_pin;
  check "attribute census registry pins"
    Codex_attribute_census_registry.census_pins_hold;
  check "key code activation dots reader surface"
    Codex_key_code_activation_to_dots_reader_surface
    .key_code_activation_dots_reader_pin;
  check "key code dots reader background exit surface"
    Codex_key_code_dots_reader_to_background_exit_surface
    .key_code_dots_reader_background_exit_pin;
  check "key code background task app tests surface"
    Codex_key_code_background_task_app_tests_surface
    .key_code_background_task_app_tests_pin;
  check "key code app tests slash input surface"
    Codex_key_code_app_tests_to_slash_input_surface
    .key_code_app_tests_slash_input_pin;
  check "key code slash input mcp elicitation surface"
    Codex_key_code_slash_input_to_mcp_elicitation_surface
    .key_code_slash_input_mcp_elicitation_pin;
  check "key code mcp elicitation app server tests surface"
    Codex_key_code_mcp_elicitation_to_app_server_tests_surface
    .key_code_mcp_elicitation_app_server_tests_pin;
  check "key code app server review mode tests surface"
    Codex_key_code_app_server_to_review_mode_tests_surface
    .key_code_app_server_review_mode_tests_pin;
  check "key code review mode keymap chords surface"
    Codex_key_code_review_mode_to_keymap_chords_surface
    .key_code_review_mode_keymap_chords_pin;
  check "key code keymap chords oss selection surface"
    Codex_key_code_keymap_chords_to_oss_selection_surface
    .key_code_keymap_chords_oss_selection_pin;
  check "key code oss selection transcript select mode surface"
    Codex_key_code_oss_selection_to_transcript_select_mode_surface
    .key_code_oss_selection_transcript_select_mode_pin;
  check "key code transcript select mode update prompt surface"
    Codex_key_code_transcript_select_mode_to_update_prompt_surface
    .key_code_transcript_select_mode_update_prompt_pin;
  check "key code census registry pins"
    Codex_key_code_census_registry.census_pins_hold;
  check "app event occurrence account status event dispatch surface"
    Codex_app_event_occurrence_account_status_to_event_dispatch_surface
    .app_event_account_status_event_dispatch_pin;
  check "app event occurrence event dispatch mcp login tests surface"
    Codex_app_event_occurrence_event_dispatch_to_mcp_login_tests_surface
    .app_event_event_dispatch_mcp_login_tests_pin;
  check "app event occurrence mcp login tests view routing surface"
    Codex_app_event_occurrence_mcp_login_tests_to_view_routing_surface
    .app_event_mcp_login_tests_view_routing_pin;
  check "app event occurrence view routing composer submission surface"
    Codex_app_event_occurrence_view_routing_to_composer_submission_surface
    .app_event_view_routing_composer_submission_pin;
  check "app event occurrence composer submission worktree browser surface"
    Codex_app_event_occurrence_composer_submission_to_worktree_browser_surface
    .app_event_composer_submission_worktree_browser_pin;
  check "app event occurrence census registry pins"
    Codex_app_event_occurrence_census_registry.census_pins_hold;
  check "render style occurrence analytics spoken artifacts surface"
    Codex_render_style_occurrence_analytics_palette_to_spoken_artifacts_surface
    .render_style_analytics_spoken_artifacts_pin;
  check "render style occurrence spoken artifacts wrapping surface"
    Codex_render_style_occurrence_spoken_artifacts_to_wrapping_surface
    .render_style_spoken_artifacts_wrapping_pin;
  check "render style occurrence census registry pins"
    Codex_render_style_occurrence_census_registry.census_pins_hold;
  check "widget layout occurrence analytics feedback view surface"
    Codex_widget_layout_occurrence_analytics_to_feedback_view_surface
    .widget_layout_analytics_feedback_view_pin;
  check "widget layout occurrence feedback view config panel surface"
    Codex_widget_layout_occurrence_feedback_view_to_config_panel_surface
    .widget_layout_feedback_view_config_panel_pin;
  check "widget layout occurrence config panel markdown render surface"
    Codex_widget_layout_occurrence_config_panel_to_markdown_render_surface
    .widget_layout_config_panel_markdown_render_pin;
  check "widget layout occurrence markdown render transcript view surface"
    Codex_widget_layout_occurrence_markdown_render_to_transcript_view_surface
    .widget_layout_markdown_render_transcript_view_pin;
  check "widget layout occurrence transcript view vt100 surface"
    Codex_widget_layout_occurrence_transcript_view_to_vt100_surface
    .widget_layout_transcript_view_vt100_pin;
  check "widget layout occurrence census registry pins"
    Codex_widget_layout_occurrence_census_registry.census_pins_hold;
  check "buffer text occurrence analytics mouse markdown render surface"
    Codex_buffer_text_occurrence_analytics_mouse_to_markdown_render_surface
    .buffer_text_analytics_mouse_markdown_render_pin;
  check "buffer text occurrence markdown render ui tree surface"
    Codex_buffer_text_occurrence_markdown_render_to_ui_tree_surface
    .buffer_text_markdown_render_ui_tree_pin;
  check "buffer text occurrence census registry pins"
    Codex_buffer_text_occurrence_census_registry.census_pins_hold;
  check "time occurrence activation key guard sparkle surface"
    Codex_time_occurrence_activation_key_guard_to_sparkle_surface
    .time_activation_key_guard_sparkle_pin;
  check "time occurrence sparkle ide context surface"
    Codex_time_occurrence_sparkle_to_ide_context_surface
    .time_sparkle_ide_context_pin;
  check "time occurrence ide context startup color surface"
    Codex_time_occurrence_ide_context_to_startup_color_surface
    .time_ide_context_startup_color_pin;
  check "time occurrence startup color worktree surface"
    Codex_time_occurrence_startup_color_to_worktree_surface
    .time_startup_color_worktree_pin;
  check "time occurrence census registry pins"
    Codex_time_occurrence_census_registry.census_pins_hold;
  check "path occurrence additional dirs job control surface"
    Codex_path_occurrence_additional_dirs_to_job_control_surface
    .path_additional_dirs_job_control_pin;
  check "path occurrence census registry pins"
    Codex_path_occurrence_census_registry.census_pins_hold;
  check "unit expansion clock format"
    Codex_unit_test_expansion_checks.clock_pin;
  check "unit expansion motion reduced"
    Codex_unit_test_expansion_checks.motion_pin;
  check "unit expansion scroll state"
    Codex_unit_test_expansion_checks.scroll_pin;
  check "unit expansion goal display"
    Codex_unit_test_expansion_checks.goal_pin;
  check "unit expansion status state"
    Codex_unit_test_expansion_checks.status_state_pin;
  check "unit expansion width"
    Codex_unit_test_expansion_checks.width_pin;
  check "unit expansion terminal title"
    Codex_unit_test_expansion_checks.terminal_title_pin;
  check "unit expansion osc notifications"
    Codex_unit_test_expansion_checks.osc_pin;
  check "unit expansion status helpers"
    Codex_unit_test_expansion_checks.status_helpers_pin;
  check "unit expansion key hint"
    Codex_unit_test_expansion_checks.key_hint_pin;
  check "unit expansion live wrap"
    Codex_unit_test_expansion_checks.live_wrap_pin;
  check "unit expansion additional dirs"
    Codex_unit_test_expansion_checks.additional_dirs_pin;
  check "unit expansion exec command"
    Codex_unit_test_expansion_checks.exec_command_pin;
  check "journey empty error state"
    Codex_unit_test_expansion_checks.journey_empty_error_pin;
  check "journey approval bottom stable"
    Codex_unit_test_expansion_checks
    .journey_approval_bottom_stable_pin;
  check "journey working spinner frames"
    Codex_unit_test_expansion_checks.journey_spinner_frames_pin;
  check "journey option3 session decision"
    Codex_unit_test_expansion_checks.journey_option3_session_pin;
  check "unit test verdicts expansion registry"
    Codex_unit_test_verdicts.expansion_registry_pin;
  List.iter
    (fun (name, ok) -> check ("unit consent version " ^ name) ok)
    Codex_unit_test_consent_version_surface_checks.all_pins;
  check "unit test verdicts consent version registry"
    Codex_unit_test_verdicts.consent_version_registry_pin;
  List.iter
    (fun (name, ok) -> check ("unit-test transcription " ^ name) ok)
    Codex_clock_thread_link_hint_checks.all_checks;
  check "unit-test transcription blocked registry"
    (List.length Codex_clock_thread_link_hint_checks.blocked = 3);
  check "unit bottom pane census registry"
    Codex_unit_test_bottom_pane_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit bottom pane " ^ name) ok)
    Codex_unit_test_bottom_pane_checks.all_pins;
  check "unit test verdicts bottom pane registry"
    Codex_unit_test_verdicts.bottom_pane_registry_pin;
  check "unit bottom pane tail census registry"
    Codex_unit_test_bottom_pane_tail_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit bottom pane tail " ^ name) ok)
    Codex_unit_test_bottom_pane_tail_checks.all_pins;
  check "unit test verdicts bottom pane tail registry"
    Codex_unit_test_verdicts.bottom_pane_tail_registry_pin;
  check "unit chatwidget main path census registry"
    Codex_unit_test_chatwidget_main_path_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit chatwidget main path " ^ name) ok)
    Codex_unit_test_chatwidget_main_path_checks.all_pins;
  check "unit test verdicts chatwidget main path registry"
    Codex_unit_test_verdicts.chatwidget_main_path_registry_pin;
  check "unit chatwidget slash permission census registry"
    Codex_unit_test_chatwidget_slash_permission_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget slash permission " ^ name) ok)
    Codex_unit_test_chatwidget_slash_permission_checks.all_pins;
  check "unit test verdicts chatwidget slash permission registry"
    Codex_unit_test_verdicts.chatwidget_slash_permission_registry_pin;
  check "unit chatwidget plan exec review census registry"
    Codex_unit_test_chatwidget_plan_exec_review_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget plan exec review " ^ name) ok)
    Codex_unit_test_chatwidget_plan_exec_review_checks.all_pins;
  check "unit test verdicts chatwidget plan exec review registry"
    Codex_unit_test_verdicts.chatwidget_plan_exec_review_registry_pin;
  check "unit chatwidget question guardian mcp census registry"
    Codex_unit_test_chatwidget_question_guardian_mcp_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget question guardian mcp " ^ name) ok)
    Codex_unit_test_chatwidget_question_guardian_mcp_checks.all_pins;
  check "unit test verdicts chatwidget question guardian mcp registry"
    Codex_unit_test_verdicts.chatwidget_question_guardian_mcp_registry_pin;
  check "unit chatwidget appserver usage startup census registry"
    Codex_unit_test_chatwidget_appserver_usage_startup_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget appserver usage startup " ^ name) ok)
    Codex_unit_test_chatwidget_appserver_usage_startup_checks.all_pins;
  check "unit test verdicts chatwidget appserver usage startup registry"
    Codex_unit_test_verdicts.chatwidget_appserver_usage_startup_registry_pin;
  check "unit chatwidget popups settings census registry"
    Codex_unit_test_chatwidget_popups_settings_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget popups settings " ^ name) ok)
    Codex_unit_test_chatwidget_popups_settings_checks.all_pins;
  check "unit test verdicts chatwidget popups settings registry"
    Codex_unit_test_verdicts.chatwidget_popups_settings_registry_pin;
  check "unit chatwidget composer side census registry"
    Codex_unit_test_chatwidget_composer_side_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget composer side " ^ name) ok)
    Codex_unit_test_chatwidget_composer_side_checks.all_pins;
  check "unit test verdicts chatwidget composer side registry"
    Codex_unit_test_verdicts.chatwidget_composer_side_registry_pin;
  check "unit chatwidget history status census registry"
    Codex_unit_test_chatwidget_history_status_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget history status " ^ name) ok)
    Codex_unit_test_chatwidget_history_status_checks.all_pins;
  check "unit test verdicts chatwidget history status registry"
    Codex_unit_test_verdicts.chatwidget_history_status_registry_pin;
  check "unit chatwidget realtime voice census registry"
    Codex_unit_test_chatwidget_realtime_voice_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget realtime voice " ^ name) ok)
    Codex_unit_test_chatwidget_realtime_voice_checks.all_pins;
  check "unit test verdicts chatwidget realtime voice registry"
    Codex_unit_test_verdicts.chatwidget_realtime_voice_registry_pin;
  check "unit app lifecycle safety census registry"
    Codex_unit_test_app_lifecycle_safety_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit app lifecycle safety " ^ name) ok)
    Codex_unit_test_app_lifecycle_safety_checks.all_pins;
  check "unit test verdicts app lifecycle safety registry"
    Codex_unit_test_verdicts.app_lifecycle_safety_registry_pin;
  check "unit app key startup routing census registry"
    Codex_unit_test_app_key_startup_routing_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app key startup routing " ^ name) ok)
    Codex_unit_test_app_key_startup_routing_checks.all_pins;
  check "unit test verdicts app key startup routing registry"
    Codex_unit_test_verdicts.app_key_startup_routing_registry_pin;
  check "unit app agents overview discovery census registry"
    Codex_unit_test_app_agents_overview_discovery_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app agents overview discovery " ^ name) ok)
    Codex_unit_test_app_agents_overview_discovery_checks.all_pins;
  check "unit test verdicts app agents overview discovery registry"
    Codex_unit_test_verdicts
    .app_agents_overview_discovery_registry_pin;
  check "unit app agent center actions census registry"
    Codex_unit_test_app_agent_center_actions_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app agent center actions " ^ name) ok)
    Codex_unit_test_app_agent_center_actions_checks.all_pins;
  check "unit test verdicts app agent center actions registry"
    Codex_unit_test_verdicts
    .app_agent_center_actions_registry_pin;
  check "unit resume picker startup draft census registry"
    Codex_unit_test_resume_picker_startup_draft_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit resume picker startup draft " ^ name) ok)
    Codex_unit_test_resume_picker_startup_draft_checks.all_pins;
  check "unit test verdicts resume picker startup draft registry"
    Codex_unit_test_verdicts
    .resume_picker_startup_draft_registry_pin;
  check "unit keymap setup chords census registry"
    Codex_unit_test_keymap_setup_chords_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit keymap setup chords " ^ name) ok)
    Codex_unit_test_keymap_setup_chords_checks.all_pins;
  check "unit test verdicts keymap setup chords registry"
    Codex_unit_test_verdicts.keymap_setup_chords_registry_pin;
  check "unit onboarding config census registry"
    Codex_unit_test_onboarding_config_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit onboarding config " ^ name) ok)
    Codex_unit_test_onboarding_config_checks.all_pins;
  check "unit test verdicts onboarding config registry"
    Codex_unit_test_verdicts.onboarding_config_registry_pin;
  check "unit app server session launch census registry"
    Codex_unit_test_app_server_session_launch_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app server session launch " ^ name) ok)
    Codex_unit_test_app_server_session_launch_checks.all_pins;
  check "unit test verdicts app server session launch registry"
    Codex_unit_test_verdicts
    .app_server_session_launch_registry_pin;
  check "unit approval elicitation link census registry"
    Codex_unit_test_approval_elicitation_link_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit approval elicitation link " ^ name) ok)
    Codex_unit_test_approval_elicitation_link_checks.all_pins;
  check "unit test verdicts approval elicitation link registry"
    Codex_unit_test_verdicts
    .approval_elicitation_link_registry_pin;
  check "unit app backend reconnect exit census registry"
    Codex_unit_test_app_backend_reconnect_exit_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app backend reconnect exit " ^ name) ok)
    Codex_unit_test_app_backend_reconnect_exit_checks.all_pins;
  check "unit test verdicts app backend reconnect exit registry"
    Codex_unit_test_verdicts
    .app_backend_reconnect_exit_registry_pin;
  check "unit list picker selection census registry"
    Codex_unit_test_list_picker_selection_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit list picker selection " ^ name) ok)
    Codex_unit_test_list_picker_selection_checks.all_pins;
  check "unit test verdicts list picker selection registry"
    Codex_unit_test_verdicts.list_picker_selection_registry_pin;
  check "unit chatwidget goal model usage census registry"
    Codex_unit_test_chatwidget_goal_model_usage_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget goal model usage " ^ name) ok)
    Codex_unit_test_chatwidget_goal_model_usage_checks
    .all_pins;
  check "unit test verdicts chatwidget goal model usage registry"
    Codex_unit_test_verdicts
    .chatwidget_goal_model_usage_registry_pin;
  check "unit top level text census registry"
    Codex_unit_test_top_level_text_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit top level text " ^ name) ok)
    Codex_unit_test_top_level_text_checks.all_pins;
  check "unit test verdicts top level text registry"
    Codex_unit_test_verdicts.top_level_text_registry_pin;
  check "unit history transcript aux census registry"
    Codex_unit_test_history_transcript_aux_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit history transcript aux " ^ name) ok)
    Codex_unit_test_history_transcript_aux_checks.all_pins;
  check "unit test verdicts history transcript aux registry"
    Codex_unit_test_verdicts.history_transcript_aux_registry_pin;
  check "unit analytics sidebar dots census registry"
    Codex_unit_test_analytics_sidebar_dots_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit analytics sidebar dots " ^ name) ok)
    Codex_unit_test_analytics_sidebar_dots_checks.all_pins;
  check "unit test verdicts analytics sidebar dots registry"
    Codex_unit_test_verdicts
    .analytics_sidebar_dots_registry_pin;
  check "unit test verdicts support integration registry"
    Codex_unit_test_verdicts.support_integration_registry_pin;
  check "unit app recap title tips census registry"
    Codex_unit_test_app_recap_title_tips_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app recap title tips " ^ name) ok)
    Codex_unit_test_app_recap_title_tips_checks.all_pins;
  check "unit test verdicts app recap title tips registry"
    Codex_unit_test_verdicts.app_recap_title_tips_registry_pin;
  check "unit composer edit completion census registry"
    Codex_unit_test_composer_edit_completion_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit composer edit completion " ^ name) ok)
    Codex_unit_test_composer_edit_completion_checks.all_pins;
  check "unit test verdicts composer edit completion registry"
    Codex_unit_test_verdicts
    .composer_edit_completion_registry_pin;
  check "unit chatwidget activity rendering aux census registry"
    Codex_unit_test_chatwidget_activity_rendering_aux_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget activity rendering aux " ^ name) ok)
    Codex_unit_test_chatwidget_activity_rendering_aux_checks.all_pins;
  check "unit test verdicts chatwidget activity rendering aux registry"
    Codex_unit_test_verdicts
    .chatwidget_activity_rendering_aux_registry_pin;
  check "unit diff exec render census registry"
    Codex_unit_test_diff_exec_render_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit diff exec render " ^ name) ok)
    Codex_unit_test_diff_exec_render_checks.all_pins;
  check "unit test verdicts diff exec render registry"
    Codex_unit_test_verdicts.diff_exec_render_registry_pin;
  check "unit top level misc census registry"
    Codex_unit_test_top_level_misc_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit top level misc " ^ name) ok)
    Codex_unit_test_top_level_misc_checks.all_pins;
  check "unit test verdicts top level misc registry"
    Codex_unit_test_verdicts.top_level_misc_registry_pin;
  check "unit terminal theme statusline census registry"
    Codex_unit_test_terminal_theme_statusline_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit terminal theme statusline " ^ name) ok)
    Codex_unit_test_terminal_theme_statusline_checks.all_pins;
  check "unit test verdicts terminal theme statusline registry"
    Codex_unit_test_verdicts
    .terminal_theme_statusline_registry_pin;
  check "unit test verdicts support round two integration registry"
    Codex_unit_test_verdicts
    .support_round_two_integration_registry_pin;
  check "unit bottom pane popup preview status census registry"
    Codex_unit_test_bottom_pane_popup_preview_status_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit bottom pane popup preview status " ^ name) ok)
    Codex_unit_test_bottom_pane_popup_preview_status_checks.all_pins;
  check "unit test verdicts bottom pane popup preview status registry"
    Codex_unit_test_verdicts
    .bottom_pane_popup_preview_status_registry_pin;
  check "unit history cell main render census registry"
    Codex_unit_test_history_cell_main_render_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit history cell main render " ^ name) ok)
    Codex_unit_test_history_cell_main_render_checks.all_pins;
  check "unit test verdicts history cell main render registry"
    Codex_unit_test_verdicts
    .history_cell_main_render_registry_pin;
  check "unit app thread session routing census registry"
    Codex_unit_test_app_thread_session_routing_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app thread session routing " ^ name) ok)
    Codex_unit_test_app_thread_session_routing_checks.all_pins;
  check "unit test verdicts app thread session routing registry"
    Codex_unit_test_verdicts
    .app_thread_session_routing_registry_pin;
  check "unit keymap config resolution census registry"
    Codex_unit_test_keymap_config_resolution_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit keymap config resolution " ^ name) ok)
    Codex_unit_test_keymap_config_resolution_checks.all_pins;
  check "unit test verdicts keymap config resolution registry"
    Codex_unit_test_verdicts
    .keymap_config_resolution_registry_pin;
  check "unit widgets markdown text census registry"
    Codex_unit_test_widgets_markdown_text_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit widgets markdown text " ^ name) ok)
    Codex_unit_test_widgets_markdown_text_checks.all_pins;
  check "unit test verdicts widgets markdown text registry"
    Codex_unit_test_verdicts
    .widgets_markdown_text_registry_pin;
  check "unit chatwidget turn session census registry"
    Codex_unit_test_chatwidget_turn_session_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget turn session " ^ name) ok)
    Codex_unit_test_chatwidget_turn_session_checks.all_pins;
  check "unit test verdicts chatwidget turn session registry"
    Codex_unit_test_verdicts
    .chatwidget_turn_session_registry_pin;
  check "unit app thread event lifecycle census registry"
    Codex_unit_test_app_thread_event_lifecycle_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app thread event lifecycle " ^ name) ok)
    Codex_unit_test_app_thread_event_lifecycle_checks.all_pins;
  check "unit test verdicts app thread event lifecycle registry"
    Codex_unit_test_verdicts
    .app_thread_event_lifecycle_registry_pin;
  check "unit composer history search census registry"
    Codex_unit_test_composer_history_search_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit composer history search " ^ name) ok)
    Codex_unit_test_composer_history_search_checks.all_pins;
  check "unit test verdicts composer history search registry"
    Codex_unit_test_verdicts
    .composer_history_search_registry_pin;
  check "unit chatwidget status rate hook census registry"
    Codex_unit_test_chatwidget_status_rate_hook_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget status rate hook " ^ name) ok)
    Codex_unit_test_chatwidget_status_rate_hook_checks.all_pins;
  check "unit test verdicts chatwidget status rate hook registry"
    Codex_unit_test_verdicts
    .chatwidget_status_rate_hook_registry_pin;
  check "unit history transcript adjacent census registry"
    Codex_unit_test_history_transcript_adjacent_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit history transcript adjacent " ^ name) ok)
    Codex_unit_test_history_transcript_adjacent_checks.all_pins;
  check "unit test verdicts history transcript adjacent registry"
    Codex_unit_test_verdicts
    .history_transcript_adjacent_registry_pin;
  check "unit app tail replay census registry"
    Codex_unit_test_app_tail_replay_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit app tail replay " ^ name) ok)
    Codex_unit_test_app_tail_replay_checks.all_pins;
  check "unit test verdicts app tail replay registry"
    Codex_unit_test_verdicts.app_tail_replay_registry_pin;
  check "unit bottom pane vim wrap census registry"
    Codex_unit_test_bottom_pane_vim_wrap_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit bottom pane vim wrap " ^ name) ok)
    Codex_unit_test_bottom_pane_vim_wrap_checks.all_pins;
  check "unit test verdicts bottom pane vim wrap registry"
    Codex_unit_test_verdicts
    .bottom_pane_vim_wrap_registry_pin;
  check "unit chatwidget remainder census registry"
    Codex_unit_test_chatwidget_remainder_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget remainder " ^ name) ok)
    Codex_unit_test_chatwidget_remainder_checks.all_pins;
  check "unit test verdicts chatwidget remainder registry"
    Codex_unit_test_verdicts.chatwidget_remainder_registry_pin;
  check "unit markdown text render adjacent census registry"
    Codex_unit_test_markdown_text_render_adjacent_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit markdown text render adjacent " ^ name) ok)
    Codex_unit_test_markdown_text_render_adjacent_checks
    .all_pins;
  check "unit test verdicts markdown text render adjacent registry"
    Codex_unit_test_verdicts
    .markdown_text_render_adjacent_registry_pin;
  check "unit keymap terminal theme statusline census registry"
    Codex_unit_test_keymap_terminal_theme_statusline_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit keymap terminal theme statusline " ^ name) ok)
    Codex_unit_test_keymap_terminal_theme_statusline_checks.all_pins;
  check "unit test verdicts keymap terminal theme statusline registry"
    Codex_unit_test_verdicts
    .keymap_terminal_theme_statusline_registry_pin;
  check "unit test verdicts support round five integration registry"
    Codex_unit_test_verdicts
    .support_round_five_integration_registry_pin;
  check "unit chatwidget tail adjacent census registry"
    Codex_unit_test_chatwidget_tail_adjacent_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget tail adjacent " ^ name) ok)
    Codex_unit_test_chatwidget_tail_adjacent_checks.all_pins;
  check "unit test verdicts chatwidget tail adjacent registry"
    Codex_unit_test_verdicts
    .chatwidget_tail_adjacent_registry_pin;
  check "unit streaming text adjacent census registry"
    Codex_unit_test_streaming_text_adjacent_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit streaming text adjacent " ^ name) ok)
    Codex_unit_test_streaming_text_adjacent_checks.all_pins;
  check "unit test verdicts streaming text adjacent registry"
    Codex_unit_test_verdicts
    .streaming_text_adjacent_registry_pin;
  check "unit app session catalog census registry"
    Codex_unit_test_app_session_catalog_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app session catalog " ^ name) ok)
    Codex_unit_test_app_session_catalog_checks.all_pins;
  check "unit test verdicts app session catalog registry"
    Codex_unit_test_verdicts.app_session_catalog_registry_pin;
  check "unit terminal event frame census registry"
    Codex_unit_test_terminal_event_frame_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit terminal event frame " ^ name) ok)
    Codex_unit_test_terminal_event_frame_checks.all_pins;
  check "unit test verdicts terminal event frame registry"
    Codex_unit_test_verdicts.terminal_event_frame_registry_pin;
  check "unit transcript input selection copy census registry"
    Codex_unit_test_transcript_input_selection_copy_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit transcript input selection copy " ^ name) ok)
    Codex_unit_test_transcript_input_selection_copy_checks
    .all_pins;
  check "unit test verdicts transcript input selection copy registry"
    Codex_unit_test_verdicts
    .transcript_input_selection_copy_registry_pin;
  check "unit app history owned census registry"
    Codex_unit_test_app_history_owned_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app history owned " ^ name) ok)
    Codex_unit_test_app_history_owned_checks.all_pins;
  check "unit test verdicts app history owned registry"
    Codex_unit_test_verdicts.app_history_owned_registry_pin;
  check "unit test verdicts support round six integration registry"
    Codex_unit_test_verdicts
    .support_round_six_integration_registry_pin;
  check "unit test verdicts support round seven integration registry"
    Codex_unit_test_verdicts
    .support_round_seven_integration_registry_pin;
  check "unit test verdicts support round eight integration registry"
    Codex_unit_test_verdicts
    .support_round_eight_integration_registry_pin;
  check "unit test verdicts support round nine integration registry"
    Codex_unit_test_verdicts
    .support_round_nine_integration_registry_pin;
  check "unit bottom pane request input census registry"
    Codex_unit_test_bottom_pane_request_input_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit bottom pane request input " ^ name) ok)
    Codex_unit_test_bottom_pane_request_input_checks.all_pins;
  check "unit test verdicts bottom pane request input registry"
    Codex_unit_test_verdicts
    .bottom_pane_request_input_registry_pin;
  check "unit markdown highlight live wrap census registry"
    Codex_unit_test_markdown_highlight_live_wrap_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit markdown highlight live wrap " ^ name) ok)
    Codex_unit_test_markdown_highlight_live_wrap_checks.all_pins;
  check "unit test verdicts markdown highlight live wrap registry"
    Codex_unit_test_verdicts
    .markdown_highlight_live_wrap_registry_pin;
  check "unit transcript search copy census registry"
    Codex_unit_test_transcript_search_copy_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit transcript search copy " ^ name) ok)
    Codex_unit_test_transcript_search_copy_checks.all_pins;
  check "unit test verdicts transcript search copy registry"
    Codex_unit_test_verdicts.transcript_search_copy_registry_pin;
  check "unit chatwidget status surface census registry"
    Codex_unit_test_chatwidget_status_surface_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget status surface " ^ name) ok)
    Codex_unit_test_chatwidget_status_surface_checks.all_pins;
  check "unit test verdicts chatwidget status surface registry"
    Codex_unit_test_verdicts
    .chatwidget_status_surface_registry_pin;
  check "unit top misc terminal theme census registry"
    Codex_unit_test_top_misc_terminal_theme_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit top misc terminal theme " ^ name) ok)
    Codex_unit_test_top_misc_terminal_theme_checks.all_pins;
  check "unit test verdicts top misc terminal theme registry"
    Codex_unit_test_verdicts.top_misc_terminal_theme_registry_pin;
  check "unit app dots provider defaults census registry"
    Codex_unit_test_app_dots_provider_defaults_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app dots provider defaults " ^ name) ok)
    Codex_unit_test_app_dots_provider_defaults_checks
    .all_pins;
  check "unit test verdicts app dots provider defaults registry"
    Codex_unit_test_verdicts
    .app_dots_provider_defaults_registry_pin;
  check "unit transcript select reflow census registry"
    Codex_unit_test_transcript_select_reflow_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit transcript select reflow " ^ name) ok)
    Codex_unit_test_transcript_select_reflow_checks.all_pins;
  check "unit test verdicts transcript select reflow registry"
    Codex_unit_test_verdicts
    .transcript_select_reflow_registry_pin;
  check "unit bottom pane shell status census registry"
    Codex_unit_test_bottom_pane_shell_status_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit bottom pane shell status " ^ name) ok)
    Codex_unit_test_bottom_pane_shell_status_checks
    .all_pins;
  check "unit test verdicts bottom pane shell status registry"
    Codex_unit_test_verdicts
    .bottom_pane_shell_status_registry_pin;
  check "unit markdown render text census registry"
    Codex_unit_test_markdown_render_text_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit markdown render text " ^ name) ok)
    Codex_unit_test_markdown_render_text_checks.all_pins;
  check "unit test verdicts markdown render text registry"
    Codex_unit_test_verdicts.markdown_render_text_registry_pin;
  check "unit terminal theme statusline remainder census registry"
    Codex_unit_test_terminal_theme_statusline_remainder_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit terminal theme statusline remainder " ^ name) ok)
    Codex_unit_test_terminal_theme_statusline_remainder_checks
    .all_pins;
  check "unit test verdicts terminal theme statusline remainder registry"
    Codex_unit_test_verdicts
    .terminal_theme_statusline_remainder_registry_pin;
  check "unit app startup frame transcript census registry"
    Codex_unit_test_app_startup_frame_transcript_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app startup frame transcript " ^ name) ok)
    Codex_unit_test_app_startup_frame_transcript_checks
    .all_pins;
  check "unit test verdicts app startup frame transcript registry"
    Codex_unit_test_verdicts
    .app_startup_frame_transcript_registry_pin;
  check "unit top startup session misc census registry"
    Codex_unit_test_top_startup_session_misc_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit top startup session misc " ^ name) ok)
    Codex_unit_test_top_startup_session_misc_checks.all_pins;
  check "unit test verdicts top startup session misc registry"
    Codex_unit_test_verdicts
    .top_startup_session_misc_registry_pin;
  check "unit resume startup agents remainder census registry"
    Codex_unit_test_resume_startup_agents_remainder_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit resume startup agents remainder " ^ name) ok)
    Codex_unit_test_resume_startup_agents_remainder_checks
    .all_pins;
  check "unit test verdicts resume startup agents remainder registry"
    Codex_unit_test_verdicts
    .resume_startup_agents_remainder_registry_pin;
  check "unit widgets clipboard analytics sidebar census registry"
    Codex_unit_test_widgets_clipboard_analytics_sidebar_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit widgets clipboard analytics sidebar " ^ name) ok)
    Codex_unit_test_widgets_clipboard_analytics_sidebar_checks
    .all_pins;
  check "unit test verdicts widgets clipboard analytics sidebar registry"
    Codex_unit_test_verdicts
    .widgets_clipboard_analytics_sidebar_registry_pin;
  check "unit picker popup backtrack pets census registry"
    Codex_unit_test_picker_popup_backtrack_pets_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit picker popup backtrack pets " ^ name) ok)
    Codex_unit_test_picker_popup_backtrack_pets_checks
    .all_pins;
  check "unit test verdicts picker popup backtrack pets registry"
    Codex_unit_test_verdicts
    .picker_popup_backtrack_pets_registry_pin;
  check "unit chatwidget status usage census registry"
    Codex_unit_test_chatwidget_status_usage_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget status usage " ^ name) ok)
    Codex_unit_test_chatwidget_status_usage_checks.all_pins;
  check "unit test verdicts chatwidget status usage registry"
    Codex_unit_test_verdicts
    .chatwidget_status_usage_registry_pin;
  check "unit app thread session lifecycle census registry"
    Codex_unit_test_app_thread_session_lifecycle_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit app thread session lifecycle " ^ name) ok)
    Codex_unit_test_app_thread_session_lifecycle_checks
    .all_pins;
  check "unit test verdicts app thread session lifecycle registry"
    Codex_unit_test_verdicts
    .app_thread_session_lifecycle_registry_pin;
  check "unit history markdown transcript render census registry"
    Codex_unit_test_history_markdown_transcript_render_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit history markdown transcript render " ^ name) ok)
    Codex_unit_test_history_markdown_transcript_render_checks
    .all_pins;
  check "unit test verdicts history markdown transcript render registry"
    Codex_unit_test_verdicts
    .history_markdown_transcript_render_registry_pin;
  check "unit app remainder census registry"
    Codex_unit_test_app_remainder_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit app remainder " ^ name) ok)
    Codex_unit_test_app_remainder_checks.all_pins;
  check "unit test verdicts app remainder registry"
    Codex_unit_test_verdicts.app_remainder_registry_pin;
  check "unit transcript render tree streaming census registry"
    Codex_unit_test_transcript_render_tree_streaming_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit transcript render tree streaming " ^ name) ok)
    Codex_unit_test_transcript_render_tree_streaming_checks
    .all_pins;
  check
    "unit test verdicts transcript render tree streaming registry"
    Codex_unit_test_verdicts
    .transcript_render_tree_streaming_registry_pin;
  List.iter
    (fun (name, ok) ->
      check ("history transcript live wiring " ^ name) ok)
    (Codex_history_transcript_live_wiring_checks.checks
     @ Codex_history_transcript_live_wiring_checks
       .bucket1_checks);
  check "history transcript live wiring counts"
    (Codex_history_transcript_live_wiring_checks.all_pins
     && Codex_history_transcript_live_wiring_checks.pin_count = 504
     && Codex_history_transcript_live_wiring_checks
        .live_transition_count
        = 6
     && Codex_history_transcript_live_wiring_checks
        .wiring_debt_remaining
        = 498);
  check "unit keymap terminal startup remainder census registry"
    Codex_unit_test_keymap_terminal_startup_remainder_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit keymap terminal startup remainder " ^ name) ok)
    Codex_unit_test_keymap_terminal_startup_remainder_checks
    .all_pins;
  check "unit test verdicts keymap terminal startup remainder registry"
    Codex_unit_test_verdicts
    .keymap_terminal_startup_remainder_registry_pin;
  check "unit widgets analytics ui tree misc census registry"
    Codex_unit_test_widgets_analytics_ui_tree_misc_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit widgets analytics ui tree misc " ^ name) ok)
    Codex_unit_test_widgets_analytics_ui_tree_misc_checks.all_pins;
  check "unit test verdicts widgets analytics ui tree misc registry"
    Codex_unit_test_verdicts
    .widgets_analytics_ui_tree_misc_registry_pin;
  check "unit overlay menu mention popup census registry"
    Codex_unit_test_overlay_menu_mention_popup_census
    .census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit overlay menu mention popup " ^ name) ok)
    Codex_unit_test_overlay_menu_mention_popup_checks
    .all_pins;
  check "unit test verdicts overlay menu mention popup registry"
    Codex_unit_test_verdicts
    .overlay_menu_mention_popup_registry_pin;
  check "unit chatwidget dot ide streaming census registry"
    Codex_unit_test_chatwidget_dot_ide_streaming_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit chatwidget dot ide streaming " ^ name) ok)
    Codex_unit_test_chatwidget_dot_ide_streaming_checks.all_pins;
  check "unit test verdicts chatwidget dot ide streaming registry"
    Codex_unit_test_verdicts
    .chatwidget_dot_ide_streaming_registry_pin;
  check "support round ten integration registry"
    Codex_unit_test_verdicts
    .support_round_ten_integration_registry_pin;
  check "unit app agents onboarding exhaustion census registry"
    Codex_unit_test_app_agents_onboarding_exhaustion_census
    .census_pin;
  check "unit test verdicts support round eleven a registry"
    Codex_unit_test_verdicts
    .support_round_eleven_a_registry_pin;
  check "unit chatwidget exhaustion census registry"
    Codex_unit_test_chatwidget_exhaustion_census.census_pin;
  check "unit test verdicts support round eleven c registry"
    Codex_unit_test_verdicts
    .support_round_eleven_c_registry_pin;
  check "unit keymap terminal theme statusline exhaustion census"
    Codex_unit_test_keymap_terminal_theme_statusline_exhaustion_census
    .census_pin;
  check "support round eleven f exhaustion registry"
    Codex_unit_test_verdicts
    .support_round_eleven_f_exhaustion_registry_pin;
  check "unit bottom pane gap census registry"
    Codex_unit_test_bottom_pane_gap_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit bottom pane gap " ^ name) ok)
    Codex_unit_test_bottom_pane_gap_checks.all_pins;
  check "unit test verdicts bottom pane gap registry"
    Codex_unit_test_verdicts.bottom_pane_gap_registry_pin;
  check "unit ui tree layout badge census registry"
    Codex_unit_test_ui_tree_layout_badge_census.census_pin;
  List.iter
    (fun (name, ok) -> check ("unit ui tree layout badge " ^ name) ok)
    Codex_unit_test_ui_tree_layout_badge_checks.all_pins;
  check "unit test verdicts ui tree layout badge registry"
    Codex_unit_test_verdicts.ui_tree_layout_badge_registry_pin;
  check "unit markdown render widgets text census registry"
    Codex_unit_test_markdown_render_widgets_text_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit markdown render widgets text " ^ name) ok)
    Codex_unit_test_markdown_render_widgets_text_checks.all_pins;
  check "unit test verdicts markdown render widgets text registry"
    Codex_unit_test_verdicts
    .markdown_render_widgets_text_registry_pin;
  check "unit top misc pets ui tree census registry"
    Codex_unit_test_top_misc_pets_ui_tree_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit top misc pets ui tree " ^ name) ok)
    Codex_unit_test_top_misc_pets_ui_tree_checks.all_pins;
  check "unit test verdicts top misc pets ui tree registry"
    Codex_unit_test_verdicts.top_misc_pets_ui_tree_registry_pin;
  check "support round eleven integration registry"
    Codex_unit_test_verdicts
    .support_round_eleven_integration_registry_pin;
  List.iter
    (fun (name, ok) -> check ("live wiring " ^ name) ok)
    Codex_approval_composer_live_wiring_checks.all_pins;
  List.iter
    (fun (name, ok) ->
      check ("bottom pane live dispatch " ^ name) ok)
    Codex_bottom_pane_live_dispatch_checks.all_pins;
  (* close round E live wiring: status/streaming/activity
     representative transitions through the real dispatch
     (handle_input_result / on_agent_delta / activity API)
     and paint (bottom_block_lines / frame_of_app) entries *)
  let close_e_contains hay needle =
    let n = String.length hay and m = String.length needle in
    let rec go i =
      i + m <= n && (String.sub hay i m = needle || go (i + 1))
    in
    m = 0 || go 0
  in
  let close_e_app chat =
    { (Codex_app.create ~width:80 ~height:24) with chat }
  in
  let close_e_bottom chat =
    let lines, _, _ =
      Codex_render.bottom_block_lines ~width:80
        ~model_label:"gpt-mock default" ~cwd_display:"~/work"
        (close_e_app chat)
    in
    lines
  in
  let statusline_cmd =
    Option.get (Codex_slash.of_string "statusline")
  in
  let w = Codex_chatwidget.create () in
  let w, eff =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Command_with_args
         (statusline_cmd, "model run-state --no-colors"))
  in
  check "close-e statusline inline dispatch redraws"
    (eff = [ Codex_chatwidget.Redraw ]
     && w.status_surface.status_line = Some [ "model"; "run-state" ]
     && not w.status_surface.use_colors
     && w.status_line_items = [ "model"; "run-state" ]);
  check "close-e statusline override paints ready"
    (List.mem "  gpt-mock default \xc2\xb7 Ready"
       (close_e_bottom w));
  let w, eff =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Command_with_args
         (statusline_cmd, "--colors --no-colors"))
  in
  check "close-e statusline conflict fail-closed notice"
    (eff = [ Codex_chatwidget.Redraw ]
     && w.status_surface.status_line = Some [ "model"; "run-state" ]
     && List.exists
          (function
            | Codex_history_cell.Notice { text } ->
                close_e_contains text "only one of --colors"
            | _ -> false)
          w.transcript.committed);
  let title_cmd = Option.get (Codex_slash.of_string "title") in
  let w, _ =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Command_with_args (title_cmd, "project-name"))
  in
  check "close-e title inline dispatch"
    (w.status_surface.title = Some [ "project-name" ]);
  let w, eff =
    Codex_chatwidget.handle_input_result w
      (Codex_composer.Submitted "do it")
  in
  check "close-e submit arms status turn"
    (eff = [ Codex_chatwidget.Start_turn "do it" ]
     && w.status_turn.running && w.status_turn.sleep_inhibited);
  check "close-e statusline override paints working"
    (List.mem "  gpt-mock default \xc2\xb7 Working"
       (close_e_bottom w));
  let w = Codex_chatwidget.on_agent_delta w "```rust\nlet x = 1;\n" in
  check "close-e streaming fence held"
    (w.streaming_fence = Some ('`', 3, "rust"));
  check "close-e streaming tail paints while fence held"
    (List.exists
       (fun line -> close_e_contains line "let x = 1;")
       (Codex_render.frame_of_app ~width:80 (close_e_app w))
         .streaming_lines);
  check "close-e stream repaint due only running+elapsed"
    (Codex_chatwidget.stream_repaint_due w ~elapsed:0.2
       ~interval:0.1
     && not
          (Codex_chatwidget.stream_repaint_due w ~elapsed:0.05
             ~interval:0.1));
  let w = Codex_chatwidget.on_agent_delta w "```\n" in
  check "close-e streaming fence released on close"
    (w.streaming_fence = None);
  let w =
    Codex_chatwidget.on_activity_started w ~id:"call-1"
      ~turn:"" ~label:"Ran tests"
  in
  let w =
    Codex_chatwidget.on_activity_progress w ~id:"call-1"
      ~message:"compiling"
  in
  let w =
    Codex_chatwidget.on_activity_progress w ~id:"missing"
      ~message:"bogus"
  in
  check "close-e activity pending paints progress"
    (Codex_chatwidget.pending_activity_ids w = [ "call-1" ]
     && List.mem "  Ran tests: compiling" (close_e_bottom w));
  let w =
    Codex_chatwidget.on_activity_completed w ~id:"call-1"
      ~result:"ok"
  in
  check "close-e activity completion clears pending paint"
    (Codex_chatwidget.pending_activity_ids w = []
     && not (List.mem "  Ran tests: compiling" (close_e_bottom w)));
  let w =
    Codex_chatwidget.on_activity_started w ~id:"call-2"
      ~turn:"" ~label:"Long tool"
  in
  let w, _ = Codex_chatwidget.request_interrupt w in
  let w, _ = Codex_chatwidget.on_turn_interrupted w in
  check "close-e interrupt finishes status+activity+fence"
    (not w.status_turn.running && w.streaming_fence = None
     && Codex_chatwidget.pending_activity_ids w = []
     && List.exists
          (fun r ->
            r.Codex_chatwidget_activity_rendering_aux_state.result
            = "Interrupted before this tool returned a result.")
          w.activity_rows
     && not
          (Codex_chatwidget.stream_repaint_due w ~elapsed:1.0
             ~interval:0.1));

  List.iter
    (fun (name, ok) ->
      check ("close f wiring " ^ name) ok)
    Codex_keymap_terminal_theme_statusline_wiring_checks
    .all_pins;
  List.iter
    (fun (name, ok) ->
      check ("live paint wiring " ^ name) ok)
    Codex_live_paint_wiring_ledger.all_pins;
  check "unit ui tree list icon table census registry"
    Codex_unit_test_ui_tree_list_icon_table_census.census_pin;
  List.iter
    (fun (name, ok) ->
      check ("unit ui tree list icon table " ^ name) ok)
    Codex_unit_test_ui_tree_list_icon_table_checks.all_pins;
  check "close-out line a name-level bridge registry"
    Codex_unit_test_verdicts
    .close_out_line_a_bridge_registry_pin;
  List.iter
    (fun (name, ok) ->
      check ("keymap statusline config wiring " ^ name) ok)
    Codex_keymap_statusline_config_wiring_checks.all_pins;
  Printf.printf "codex_tui selftest: %d checks ok\n" !checks)
