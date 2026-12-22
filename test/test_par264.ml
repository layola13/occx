open Ocaml_opencode_lib
module L = Mini_live

(* par264: mini frontend slash retention + single conversation.
   Original v2.6.6: footer.prompt.tsx parseSlashCommand maps a
   typed catalog name to session.command (stream-v2.transport.ts
   admitPrompt), unknown names stay ordinary prompts, builtins
   (new/compact/exit/settings/editor) stay local; runtime.ts
   /new appends "new session <id>" to the append-only scrollback
   and resets only the prompt history ring. *)

let options =
  {
    Mini.default_options with
    model = Some "anthropic/claude";
    directory = "/work";
    version = "2.6.6";
  }

let finish_event =
  Turn.Finish
    {
      finish = { Turn.reason = Turn.Stop; detail = None; raw = None };
      usage = None;
      native = None;
    }

let calls = ref []

let install_hook () =
  calls := [];
  L.set_server_command_hook (fun ~session ~name ~args ->
      calls := (name, args) :: !calls;
      match name with
      | "init" -> Some (Ok (Some ("expanded init:" ^ args)))
      | "review" ->
          session.Session.agent <- Some "plan";
          session.Session.model <-
            Some
              {
                Message.providerID = "openai";
                id = "gpt-x";
                variant = Some "high";
              };
          Some (Ok (Some "expanded review"))
      | "sub" -> Some (Ok None)
      | "boom" -> Some (Error "command exploded")
      | _ -> None)

let reset_hook () =
  L.set_server_command_hook (fun ~session:_ ~name:_ ~args:_ -> None)

let () =
  (* parseSlashHead: no trim, verbatim arguments *)
  assert (L.parse_slash_head "/init  a b" = Some ("init", " a b"));
  assert (L.parse_slash_head "/init" = Some ("init", ""));
  assert (L.parse_slash_head " /init" = None);
  assert (L.parse_slash_head "/" = None);
  assert (L.parse_slash_head "/ init" = None);
  assert (L.parse_slash_head "hello" = None);
  install_hook ();
  (* catalog command expands before admission: the admitted user
     message and the turn prompt are the expanded text, never
     the literal slash line *)
  let session = Session.create "ses_par264" in
  let seen_prompt = ref "" in
  let transport request emit _ask =
    seen_prompt := request.L.prompt;
    emit finish_event;
    Ok ()
  in
  let state, action =
    L.run (L.create ~options session) transport "/init focus tests"
  in
  assert (action = L.Submit "expanded init:focus tests");
  assert (!seen_prompt = "expanded init:focus tests");
  assert (!calls = [ ("init", "focus tests") ]);
  assert (not (L.is_running state));
  assert (
    Session.history session
    |> List.exists (fun message ->
           Message.text_of message = "expanded init:focus tests"));
  (* unknown slash stays an ordinary prompt *)
  let session = Session.create "ses_par264_unknown" in
  let _state, action =
    L.submit_text (L.create ~options session) "/nosuch thing"
  in
  assert (action = L.Submit "/nosuch thing");
  (* builtins never reach the catalog hook *)
  calls := [];
  let session = Session.create "ses_par264_builtin" in
  let state, action = L.submit_text (L.create ~options session) "/compact" in
  assert (action = L.Compact);
  let _state, action = L.submit_text state "/new" in
  assert (action = L.New_session);
  assert (!calls = []);
  (* shell mode never expands *)
  let session = Session.create "ses_par264_shell" in
  let _state, action =
    L.submit_text (L.create ~options session) ~shell:true "/init x"
  in
  assert (action = L.Shell_submit "/init x");
  assert (!calls = []);
  (* command agent/model override syncs the footer selection *)
  let session = Session.create "ses_par264_override" in
  let state, action = L.submit_text (L.create ~options session) "/review" in
  assert (action = L.Submit "expanded review");
  assert (state.L.mini.Mini.agent = "plan");
  assert (state.L.mini.Mini.provider = "openai");
  assert (state.L.mini.Mini.model = "gpt-x");
  assert (state.L.mini.Mini.variant = Some "high");
  (* subagent command admits elsewhere: no turn, no user row *)
  let session = Session.create "ses_par264_sub" in
  let state, action = L.submit_text (L.create ~options session) "/sub task" in
  assert (action = L.Continue);
  assert (not (L.is_running state));
  assert (Session.count session = 0);
  (* command failure: error row + draft restored, no prompt *)
  let session = Session.create "ses_par264_boom" in
  let state, action = L.submit_text (L.create ~options session) "/boom now" in
  assert (action = L.Status "command exploded");
  assert (not (L.is_running state));
  assert (Session.count session = 0);
  assert (state.L.mini.Mini.input = "/boom now");
  assert (
    List.exists
      (fun (entry : Mini.entry) ->
        entry.kind = Mini.Error_entry && entry.text = "command exploded")
      state.L.mini.Mini.entries);
  (* mid-turn command admits the expanded text to the pending
     inbox, so a steer promotes the expansion, not "/init ..." *)
  let session = Session.create "ses_par264_mid" in
  let admitted = ref [] in
  L.set_pending_hooks
    ~admit:(fun _session_id queued -> admitted := queued :: !admitted)
    ~update:(fun _ _ _ -> ());
  let state, _ = L.submit_text (L.create ~options session) "first" in
  assert (L.is_running state);
  let state, action = L.submit_text state "/init later" in
  assert (action = L.Queued Mini_service.Steer);
  assert (L.pending_count state = 1);
  assert (
    match !admitted with
    | [ queued ] -> queued.Mini_service.text = "expanded init:later"
    | _ -> false);
  L.set_pending_hooks ~admit:(fun _ _ -> ()) ~update:(fun _ _ _ -> ());
  reset_hook ();
  (* /new: one conversation switches in place, scrollback keeps
     the old rows plus the system marker, history ring resets,
     agent/model selection carries over *)
  let session = Session.create "ses_par264_new" in
  let state, _ = L.submit_text (L.create ~options session) "hello old" in
  let state =
    L.on_turn_event state
      (Turn.Text_delta { id = "t1"; text = "answer"; native = None })
  in
  let state = L.on_turn_event state finish_event in
  let state, _next, _error = L.finish_turn state in
  let old_id = Session.id state.L.mini.Mini.session in
  let state, action = L.submit_text state "/new" in
  assert (action = L.New_session);
  let mini = state.L.mini in
  assert (Session.id mini.Mini.session <> old_id);
  assert (mini.Mini.first && mini.Mini.history = []);
  assert (Session.count mini.Mini.session = 0);
  assert (
    List.exists
      (fun (entry : Mini.entry) -> entry.text = "hello old")
      mini.Mini.entries);
  assert (
    match List.rev mini.Mini.entries with
    | last :: _ ->
        last.kind = Mini.System
        && last.text = "new session " ^ Session.id mini.Mini.session
    | [] -> false);
  print_endline "test_par264 ok"
