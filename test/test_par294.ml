(* par294: composer/home rescan vs upstream v2.6.6 (text only:
   packages/tui TS component/prompt + prompt/* + routes/home).

   Gaps fixed:
   - prompt/index.tsx submit("queue"): only argument slash
     commands (argumentSlash: cd/rename/btw + plugin
     slash.arguments, head at offset 0 of the untrimmed text,
     /\s/ separator) cannot be queued; a non-argument slash
     (/new, /models, /quit) queues as a literal prompt. The
     server-command head parse likewise reads the untrimmed
     text with a JS-whitespace separator.
   - autocomplete.tsx row: display is Locale.truncateMiddle
     to contentWidth (width - 4 - label - 2), so a long @file
     path keeps its tail.
   - QueuedPromptDock: no " · " suffix for an empty next text.
   - prompt/history.tsx parsePromptInfo: float/exponent chip
     offsets in prompt-history.jsonl do not crash the load.
   - metadata.tsx text(): provider/variant count toward the
     layout fit width even with no model; the visible row still
     gates them on the model.
   - placeholderText .trimEnd() is JS whitespace.

   Checked with no gap: mention/slash triggers, history move/
   draft/duplicate/cap, paste folding, shell mode entry/exit,
   clearPrompt retention, home placeholders/padding/maxWidth,
   logo forms, update notification text, home footer gates,
   session-list rows (par291), queued dock count/next text,
   blank-Enter steer of the first queued prompt. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par294: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let make_state ?(width = 120) ?candidates () =
  let session = Session.create_new ~title:"par294" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height:36 ?candidates tui

let render state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let queue_text ?candidates text =
  let state = make_state ?candidates () in
  let state, _ = Tui_app.submit_prompt state "busy" in
  let state =
    { state with
      input =
        { state.input with
          text;
          cursor = String.length text;
          autocomplete = None;
        };
    }
  in
  Tui_app.dispatch_command state "prompt.queue"

let queued_texts state =
  List.map
    (fun (e : Tui_app.pending_prompt) -> e.pending_text)
    state.Tui_app.queued

let () =
  (* --- slash_head_js (prompt/parse.ts parseSlashHead /\s/) --- *)
  check "head tab separator"
    (Tui_input.slash_head_js "/cd\t/tmp" = Some ("cd", "/tmp"));
  check "head NBSP separator"
    (Tui_input.slash_head_js "/cd\u{00a0}/tmp" = Some ("cd", "/tmp"));
  check "head leading space is no command"
    (Tui_input.slash_head_js " /cd /tmp" = None);
  check "bare slash empty name"
    (Tui_input.slash_head_js "/" = Some ("", ""));
  check "arguments verbatim after one separator"
    (Tui_input.slash_head_js "/review  a b" = Some ("review", " a b"));

  (* --- queue: argument slash only --- *)
  let state, _ = queue_text "/new" in
  check "non-argument slash queues literally"
    (queued_texts state = [ "/new" ]);
  let state, _ = queue_text "/models" in
  check "/models queues literally" (queued_texts state = [ "/models" ]);
  let state, _ = queue_text "/quit" in
  check "/quit queues literally (exit word is bare quit)"
    (queued_texts state = [ "/quit" ]);
  let state, _ = queue_text " /cd /tmp" in
  check "leading-space /cd queues literally"
    (queued_texts state = [ " /cd /tmp" ]);
  let state, _ = queue_text "/cd\t/tmp" in
  check "/cd tab-separated cannot queue"
    (state.queued = []
     && contains (render state) "This prompt cannot be queued");
  let state, _ = queue_text "/rename new title" in
  check "/rename cannot queue in session" (state.queued = []);
  let state, _ = queue_text "/btw why" in
  check "/btw cannot queue" (state.queued = []);
  let state, _ = queue_text "exit" in
  check "exit word cannot queue" (state.queued = []);
  (* plugin argument command via candidates *)
  let plugin =
    Tui_input.completion_option ~kind:Tui_input.OCommand
      ~display:"/deploy" ~takes_arguments:true ~command_id:"deploy.run"
      "deploy"
  in
  let candidates =
    { Tui_input.no_candidates with commands = [ plugin ] }
  in
  let state, _ = queue_text ~candidates "/deploy prod" in
  check "plugin argument slash cannot queue" (state.queued = []);
  (* server command with a tab separator expands through the hook *)
  Tui_app.server_command_hook :=
    (fun ~session_id:_ ~name ~args ->
      if name = "review" then Some (Ok (Some ("review:" ^ args)))
      else None);
  let state, _ = queue_text "/review\tmain" in
  check "server command tab separator expands"
    (queued_texts state = [ "review:main" ]);
  let state, _ = queue_text " /review main" in
  check "leading-space server command queues literally"
    (queued_texts state = [ " /review main" ]);
  Tui_app.server_command_hook :=
    (fun ~session_id:_ ~name:_ ~args:_ -> None);

  (* --- autocomplete row truncateMiddle --- *)
  let long_path =
    "src/very/long/nested/directory/structure/with/many/segments/tail-file.ml"
  in
  let file_opt =
    Tui_input.completion_option ~kind:Tui_input.OFile
      ~display:long_path long_path
  in
  let candidates =
    { Tui_input.no_candidates with files = [ file_opt ] }
  in
  let state = make_state ~width:60 ~candidates () in
  let input =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@tail") candidates
  in
  let state = { state with input } in
  let screen = render state in
  check "autocomplete row keeps path tail"
    (contains screen "tail-file.ml");
  check "autocomplete row middle ellipsis" (contains screen "\u{2026}");

  (* --- history float offsets --- *)
  let entries =
    Prompt_attach.parse_history
      "{\"text\":\"hi\",\"pasted\":[{\"text\":\"x\",\"source\":{\"start\":1.5,\"end\":2e1,\"text\":\"[Pasted ~3 lines]\"}}],\"agents\":[{\"name\":\"build\",\"mention\":{\"start\":0,\"end\":6.9,\"text\":\"@build\"}}]}\n"
  in
  (match entries with
   | [ entry ] ->
       check "float pasted offsets truncated"
         (match entry.Tui_input.pasted with
          | [ p ] -> p.start = 1 && p.stop = 20
          | _ -> false);
       check "float mention offset truncated"
         (match entry.mentions with
          | [ m ] -> m.start = 0 && m.stop = 6
          | _ -> false)
   | _ -> failwith "par294: history entry parsed");

  (* --- metadata fit measure --- *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"" ~provider:"providerx"
      ~variant:"high" ~directory:"/tmp/proj" ~color_enabled:false
      session
  in
  let layout = Tui.metadata_layout ~width:20 ~terminal_width:80 tui in
  check "provider shed by fit measure without model"
    (layout.m_provider = "" && layout.m_auto = false);
  check "visible metadata gates provider/variant on model"
    (Tui.metadata_layout_text layout = "Build");

  (* --- placeholder trimEnd JS whitespace --- *)
  check "trim_end NBSP/U+3000"
    (Tui_input.trim_end_unicode "ask\u{00a0}\u{3000}" = "ask");

  print_endline "test_par294 ok"
