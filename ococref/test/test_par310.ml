(* par310: composer/input scan vs opencode v2.6.6
   (component/prompt/index.tsx submitInner/prompt.queue/
   onEmptySubmit, prompt/attachment.ts
   preserveMentionlessPromptAttachments,
   component/prompt/local-attachment.ts decodeFileURL):
   - the slash head parses on the untrimmed inputText, so a
     leading space makes "/cd /tmp" an ordinary prompt
   - an argument slash runs locally in shell mode too, keeps
     the mode, and clearPrompt retains it in history only as a
     long/attached draft
   - the agent/model checks run before the snapshot clear and
     history.append: no model restores the draft (normal,
     shell, queue, blank-Enter promotion) and records nothing
   - /secret never lands in prompt history
   - mentionless file parts survive composer edits (agent/skill
     do not: par466, syncExtmarksWithPromptParts rebuilds those
     lists from extmarks alone)
   - decodeFileURL follows WHATWG URL: LOCALHOST is local,
     backslashes separate, dot segments fold, tabs/newlines go *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par310: " ^ name)

let make_state ?(model = "m0") () =
  let session = Session.create_new ~title:"Par310" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let with_input state text mode =
  {
    state with
    Tui_app.input =
      {
        state.Tui_app.input with
        Tui_input.text;
        cursor = String.length text;
        mode;
        history = [];
      };
  }

let queued_entry sid : Tui_app.pending_prompt =
  {
    pending_session_id = sid;
    pending_id = "msg_q1";
    pending_text = "later task";
    pending_files = [];
    pending_mentions = [];
    pending_delivery = Tui_app.Queue;
    pending_admitted_at = Message.now_ms ();
  }

let () =
  (* --- leading whitespace: ordinary prompt, not a command --- *)
  let _session, state = make_state () in
  let _state, action = Tui_app.submit_prompt state " /cd /tmp" in
  check "leading space slash is a prompt"
    (action = Tui_app.Submit " /cd /tmp");
  let _session, state = make_state () in
  let _state, action = Tui_app.submit_prompt state "/cd /tmp" in
  check "slash head at offset 0 is a command"
    (action = Tui_app.Cd_directory "/tmp");
  let _session, state = make_state () in
  let _state, action = Tui_app.submit_prompt state "\n/cd /tmp" in
  check "leading newline slash is a prompt"
    (action = Tui_app.Submit "\n/cd /tmp");

  (* --- argument slash in shell mode, clearPrompt retention --- *)
  let _session, state = make_state () in
  let state = with_input state "/cd /tmp" Tui_input.Shell in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "shell argument slash runs the command"
    (action = Tui_app.Cd_directory "/tmp");
  check "shell mode survives clearPrompt"
    (state.input.mode = Tui_input.Shell);
  check "short argument slash not retained in history"
    (state.input.history = []);
  let _session, state = make_state () in
  let state =
    with_input state "/cd /tmp/aaaaaaaaaaaaaaaaaaaa" Tui_input.Normal
  in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "long argument slash runs"
    (action = Tui_app.Cd_directory "/tmp/aaaaaaaaaaaaaaaaaaaa");
  check "long argument slash retained in history"
    (List.length state.input.history = 1);

  (* --- no model: draft restored, nothing recorded --- *)
  let _session, state = make_state ~model:"" () in
  let state = with_input state "hello there" Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "no model warns" (action = Tui_app.Connect_prompt_warning);
  check "no model keeps the draft" (state.input.text = "hello there");
  check "no model keeps cursor at end"
    (state.input.cursor = String.length "hello there");
  check "no model records no history" (state.input.history = []);
  let _session, state = make_state ~model:"" () in
  let state = with_input state "ls -la" Tui_input.Shell in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "shell no model warns"
    (action = Tui_app.Connect_prompt_warning);
  check "shell no model keeps draft and mode"
    (state.input.text = "ls -la" && state.input.mode = Tui_input.Shell);
  check "shell no model records no history" (state.input.history = []);

  (* --- no model: queue and blank-Enter promotion blocked --- *)
  let _session, state = make_state ~model:"" () in
  let state = with_input state "later" Tui_input.Normal in
  let state, action = Tui_app.dispatch_command state "prompt.queue" in
  check "queue no model warns"
    (action = Tui_app.Connect_prompt_warning);
  check "queue no model admits nothing" (state.queued = []);
  check "queue no model keeps the draft" (state.input.text = "later");
  let session, state = make_state ~model:"" () in
  let state =
    { state with queued = [ queued_entry (Session.id session) ] }
  in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "blank enter no model does not steer"
    (List.for_all
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_delivery = Tui_app.Queue)
       state.queued);
  let session, state = make_state ~model:"" () in
  let state =
    {
      (with_input state "" Tui_input.Shell) with
      queued = [ queued_entry (Session.id session) ];
    }
  in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "blank shell enter steers without a model"
    (List.for_all
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_delivery = Tui_app.Steer)
       state.queued);

  (* --- /secret never lands in history --- *)
  let _session, state = make_state () in
  let state =
    with_input state "/secret MY_KEY typed-value" Tui_input.Normal
  in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "secret not in history" (state.input.history = []);

  (* --- mentionless file survives edits; agent does not --- *)
  let input = Tui_input.of_text "hello world" in
  let input =
    {
      input with
      Tui_input.mentions =
        [
          {
            Tui_input.kind = Tui_input.Agent;
            name = "reviewer";
            start = 0;
            stop = 0;
            text = "";
            path = None;
          };
        ];
      files =
        [
          {
            Tui_input.uri = "data:image/png;base64,AAA";
            name = Some "a.png";
            description = None;
            path = None;
            server = None;
            label = "";
            start = 5;
            stop = 5;
          };
        ];
    }
  in
  let input = Tui_input.delete_range input 0 11 in
  check "mentionless agent drops on delete-all (par466)"
    (input.mentions = []);
  check "mentionless file survives delete-all"
    (List.length input.files = 1);

  (* --- decodeFileURL WHATWG semantics --- *)
  let decode = Prompt_attach.decode_file_url in
  check "LOCALHOST is local"
    (decode "file://LOCALHOST/p/a.png" = Some "/p/a.png");
  check "foreign host rejected"
    (decode "file://example.com/p/a.png" = None);
  check "backslash separates"
    (decode "file:///p\\a.png" = Some "/p/a.png");
  check "dot segments fold"
    (decode "file:///p/q/../a.png" = Some "/p/a.png");
  check "%2e%2e folds"
    (decode "file:///p/q/%2e%2e/a.png" = Some "/p/a.png");
  check "trailing dot keeps slash"
    (decode "file:///p/q/." = Some "/p/q/");
  check "tab removed"
    (decode "file://\t/p/a.png" = Some "/p/a.png");
  check "encoded separator rejected"
    (decode "file:///p%2fa.png" = None);
  check "query not part of path"
    (decode "file:///p/a.png?start=1" = Some "/p/a.png");
  check "localhost bare is root" (decode "file://localhost" = Some "/");
  print_endline "par310 ok"
