(* par378: composer/home rescan vs opencode v2.6.6
   (packages/tui/src/component/prompt/index.tsx submitInner /
   session.cd / placeholder, cli-rs prompt/submit.rs,
   prompt/autocomplete/cd.rs, prompt/shell.rs):
   - submitInner refuses a selection the location catalog does
     not carry ("Model unavailable" warning, draft kept, nothing
     recorded) on steer, queue and blank-Enter promotion; a
     shell command in a session does not use the model, one on
     home does; an identity provider is exempt
   - session.cd sends the raw, untrimmed input to session.move,
     while home's pendingDirectory is path.resolve of the
     trimmed, ~-expanded value ("~/" alone is home, dot
     segments fold)
   - the placeholder is a fresh randomIndex pick at mount, on
     session change and on entering shell mode, never a
     deterministic +1 rotation *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par378: " ^ name)

let entry : Tui_dialog.model_entry =
  {
    provider_id = "acme";
    provider_name = "Acme AI";
    model_id = "acme-1";
    name = "Acme One";
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

let make_state ?(model = "acme-9") ?(models = [ entry ]) ?(integrations = [])
    ?(home = false) () =
  let session =
    if home then Session.create_new ()
    else Session.create_new ~title:"Par378" ()
  in
  if not home then Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model ~provider:"acme"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  ( session,
    Tui_app.create ~width:120 ~height:36 ~models ~integrations tui )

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

let unavailable_message =
  "acme/acme-9 is not available in this session's location"

let () =
  (* --- unavailable selection: steer refused, draft kept --- *)
  let _session, state = make_state () in
  let state = with_input state "hello there" Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "unavailable steer does not submit" (action = Tui_app.Continue);
  check "unavailable steer keeps draft" (state.input.text = "hello there");
  check "unavailable steer keeps cursor at end"
    (state.input.cursor = String.length "hello there");
  check "unavailable steer records no history" (state.input.history = []);
  check "unavailable toast message"
    (state.Tui_app.toast = Some unavailable_message);
  check "unavailable toast title"
    (match state.Tui_app.toast_queue.Tui_screens.current with
     | Some toast -> toast.Tui_screens.toast_title = Some "Model unavailable"
     | None -> false);

  (* --- available selection and empty catalog still submit --- *)
  let _session, state = make_state ~model:"acme-1" () in
  let state = with_input state "hello there" Tui_input.Normal in
  let _state, action = Tui_app.step_input state Tui_input.Enter in
  check "available model submits" (action = Tui_app.Submit "hello there");
  let _session, state = make_state ~models:[] () in
  let state = with_input state "hello there" Tui_input.Normal in
  let _state, action = Tui_app.step_input state Tui_input.Enter in
  check "empty catalog is not unavailability"
    (action = Tui_app.Submit "hello there");

  (* --- identity provider exempt --- *)
  let integrations =
    [
      Connect.integration ~id:"acme" ~name:"Acme AI" ~methods:[]
        ~connections:
          [
            Auth_models.Credential_connection
              {
                id = "cred-1";
                label = "Acme";
                method_name = "oauth";
                status = None;
                identity = Some "acme-identity";
              };
          ]
        ();
    ]
  in
  let _session, state = make_state ~integrations () in
  let state = with_input state "hello there" Tui_input.Normal in
  let _state, action = Tui_app.step_input state Tui_input.Enter in
  check "identity provider submits" (action = Tui_app.Submit "hello there");

  (* --- queue refused, draft kept --- *)
  let _session, state = make_state () in
  let state = with_input state "later" Tui_input.Normal in
  let state, action = Tui_app.dispatch_command state "prompt.queue" in
  check "unavailable queue does not admit"
    (action = Tui_app.Continue && state.queued = []);
  check "unavailable queue keeps draft" (state.input.text = "later");
  check "unavailable queue toast"
    (state.Tui_app.toast = Some unavailable_message);

  (* --- blank Enter: normal promotion refused, shell promotes --- *)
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
  in
  let session, state = make_state () in
  let state = { state with queued = [ queued_entry (Session.id session) ] } in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "blank enter unavailable does not steer"
    (List.for_all
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_delivery = Tui_app.Queue)
       state.queued);
  check "blank enter unavailable toast"
    (state.Tui_app.toast = Some unavailable_message);
  let session, state = make_state () in
  let state =
    {
      (with_input state "" Tui_input.Shell) with
      queued = [ queued_entry (Session.id session) ];
    }
  in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "blank shell enter steers despite unavailable model"
    (List.for_all
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_delivery = Tui_app.Steer)
       state.queued);

  (* --- shell: session exempt, home uses the model --- *)
  let _session, state = make_state () in
  let state = with_input state "ls -la" Tui_input.Shell in
  let _state, action = Tui_app.step_input state Tui_input.Enter in
  check "session shell runs despite unavailable model"
    (action = Tui_app.Shell_command "ls -la");
  let _session, state = make_state ~home:true () in
  let state = with_input state "ls -la" Tui_input.Shell in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "home shell refused with unavailable model"
    (action = Tui_app.Continue);
  check "home shell keeps draft and mode"
    (state.input.text = "ls -la" && state.input.mode = Tui_input.Shell);
  check "home shell toast" (state.Tui_app.toast = Some unavailable_message);

  (* --- /cd: raw input to the move, resolved pending on home --- *)
  let _session, state = make_state ~model:"acme-1" () in
  let _state, action = Tui_app.submit_prompt state "/cd  /tmp " in
  check "session cd sends raw input" (action = Tui_app.Cd_directory " /tmp ");
  Unix.putenv "HOME" "/home/tester";
  let _session, state = make_state ~model:"acme-1" ~home:true () in
  let state, action = Tui_app.submit_prompt state "/cd ../other" in
  check "home cd action" (action = Tui_app.Cd_directory "../other");
  check "home cd pending folds dot segments"
    (state.Tui_app.pending_directory = Some "/tmp/other");
  let _session, state = make_state ~model:"acme-1" ~home:true () in
  let state, _action = Tui_app.submit_prompt state "/cd ~/" in
  check "home cd pending tilde slash is home"
    (state.Tui_app.pending_directory = Some "/home/tester");
  let _session, state = make_state ~model:"acme-1" ~home:true () in
  let state, _action = Tui_app.submit_prompt state "/cd ./a//b/../c/" in
  check "home cd pending resolves relative"
    (state.Tui_app.pending_directory = Some "/tmp/proj/a/c");
  let _session, state = make_state ~model:"acme-1" ~home:true () in
  let state, _action = Tui_app.submit_prompt state "/cd /" in
  check "home cd pending root" (state.Tui_app.pending_directory = Some "/");

  (* --- placeholder: randomIndex re-rolls, in range --- *)
  Random.init 42;
  let expected = Random.int 3 in
  Random.init 42;
  check "placeholder reroll is randomIndex"
    (Tui.random_placeholder_index () = expected);
  check "placeholder reroll in range"
    (List.init 200 (fun _ -> Tui.random_placeholder_index ())
    |> List.for_all (fun i -> i >= 0 && i < 3));
  let session = Session.create_new ~title:"Par378 placeholder" () in
  let tui =
    Tui.create ~agent:"build" ~model:"acme-1" ~provider:"acme"
      ~color_enabled:false session
  in
  check "placeholder starts in range"
    (tui.Tui.placeholder_index >= 0 && tui.Tui.placeholder_index < 3);
  Random.init 7;
  let expected = Random.int 3 in
  Random.init 7;
  let tui, _action = Tui.step tui (Tui.Char "!") in
  check "shell entry re-rolls placeholder"
    (tui.Tui.mode = Tui.Shell && tui.Tui.placeholder_index = expected);
  let tui = { tui with Tui.mode = Tui.Normal; input = "hi" } in
  Random.init 9;
  let expected = Random.int 3 in
  Random.init 9;
  let tui, action = Tui.step tui Tui.Enter in
  check "submit re-rolls placeholder"
    (action = Tui.Submit "hi" && tui.Tui.placeholder_index = expected);
  print_endline "par378 ok"
