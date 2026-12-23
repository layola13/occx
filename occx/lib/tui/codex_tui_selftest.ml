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

let () =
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
  let w, _ = Codex_chatwidget.handle_ctrl_c w in
  check "ctrl-c arms quit" w.quit_armed;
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

  Printf.printf "codex_tui selftest: %d checks ok\n" !checks
