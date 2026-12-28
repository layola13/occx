(* par338: composer/session foreign-owned turn edges vs opencode
   v2.6.6 (component/prompt/index.tsx interrupt take-back,
   routes/session/index.tsx session.undo/redo, dialog-message.tsx
   Revert, core session/session.ts revert stage/clear/commit
   BusyError; read as text only).

   The original's execution lives in one shared server, so a turn
   another terminal owns is simply "running": esc interrupt takes
   the prompt back, session.undo interrupts + waits + stages, and
   revert stage/clear reject busy. The replica drives in-process,
   so a foreign-owned turn (flock held by another process) must
   behave the same. Gaps fixed:
   - foreign esc interrupt never armed the take-back, and no
     settle ever applied it;
   - session.undo staged the revert immediately while a foreign
     turn was still running instead of interrupting + waiting;
   - session.redo cleared a staged revert (and the restored
     prompt) while a turn ran, where revert.clear BusyErrors;
   - message-actions Revert staged during a running turn, where
     revert.stage BusyErrors. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par338: " ^ name)

let make_state () =
  let session = Session.create_new ~title:"Par338" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let running state =
  { state with Tui_app.live = Tui_live.begin_turn state.Tui_app.live "go" }

let with_draft state text =
  {
    state with
    Tui_app.input =
      {
        state.Tui_app.input with
        Tui_input.text;
        cursor = String.length text;
      };
  }

(* A child process holding the session flock is the other
   terminal. foreign_active caches for 0.5s, so wait past it on
   both sides of the owner's life. *)
let spawn_owner session_id =
  match Unix.fork () with
  | 0 ->
      ignore (Session_claim.acquire session_id);
      Unix.sleep 30;
      exit 0
  | pid ->
      Unix.sleepf 0.6;
      pid

let kill_owner pid =
  Unix.kill pid Sys.sigkill;
  ignore (Unix.waitpid [] pid);
  Unix.sleepf 0.6

let esc state = Tui_app.step_term_event state (`Key (`Escape, []))

let () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      ("par338-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with _ -> ());
  Unix.putenv "HOME" dir;
  Unix.putenv "XDG_STATE_HOME" (Filename.concat dir "state");
  Unix.putenv "XDG_DATA_HOME" (Filename.concat dir "data");
  Unix.putenv "XDG_CONFIG_HOME" (Filename.concat dir "config");
  Unix.putenv "XDG_CACHE_HOME" (Filename.concat dir "cache");

  (* --- foreign esc: double-press arms the take-back, the
     settle after ownership frees returns the prompt --- *)
  let session, state = make_state () in
  Session.add_user session "reword me";
  let user = List.hd (Session.history session) in
  Tui_app.set_claim_hooks ~started:(fun _ -> ()) ~settled:(fun _ -> ())
    ~reload:(fun _ -> Some session);
  let owner = spawn_owner (Session.id session) in
  check "turn is foreign-owned"
    (Session_claim.foreign_active (Session.id session));
  let state, action = esc state in
  check "first foreign esc only arms" (action = Tui_app.Continue);
  check "first foreign esc arms no take-back"
    (state.Tui_app.interrupt_revert = None);
  let state, action = esc state in
  check "second foreign esc interrupts" (action = Tui_app.Interrupt);
  check "second foreign esc arms the take-back"
    (state.Tui_app.interrupt_revert
     = Some (Session.id session, Message.id user, true));
  let state, persist = Tui_app.settle_foreign_interrupt_revert state in
  check "no settle while the owner still runs"
    (state.Tui_app.interrupt_revert <> None && persist = None);
  kill_owner owner;
  let state, persist = Tui_app.settle_foreign_interrupt_revert state in
  check "foreign settle truncates the prompt"
    (Session.history session = []);
  check "foreign settle returns the prompt to the composer"
    (state.Tui_app.input.Tui_input.text = "reword me");
  check "foreign settle leaves no revert notice"
    (session.Session.revert = None);
  check "foreign settle disarms and asks to persist"
    (state.Tui_app.interrupt_revert = None && persist = Some session);

  (* --- foreign esc with a draft: plain interrupt sentinel,
     settle touches nothing --- *)
  let session, state = make_state () in
  Session.add_user session "keep me";
  Tui_app.set_claim_hooks ~started:(fun _ -> ()) ~settled:(fun _ -> ())
    ~reload:(fun _ -> Some session);
  let owner = spawn_owner (Session.id session) in
  let state = with_draft state "typing" in
  let state, _ = esc state in
  let state, action = esc state in
  check "foreign esc with draft interrupts"
    (action = Tui_app.Interrupt);
  check "foreign esc with draft arms only the sentinel"
    (state.Tui_app.interrupt_revert = Some (Session.id session, "", true));
  kill_owner owner;
  let state, persist = Tui_app.settle_foreign_interrupt_revert state in
  check "sentinel settle keeps history and draft"
    (List.length (Session.history session) = 1
     && state.Tui_app.input.Tui_input.text = "typing"
     && persist = None);

  (* --- foreign take-back declines when the owner had already
     answered by settle time --- *)
  let session, state = make_state () in
  Session.add_user session "answered already";
  let user = List.hd (Session.history session) in
  Tui_app.set_claim_hooks ~started:(fun _ -> ()) ~settled:(fun _ -> ())
    ~reload:(fun _ -> Some session);
  let owner = spawn_owner (Session.id session) in
  let state, _ = esc state in
  let state, _ = esc state in
  check "take-back armed before the answer lands"
    (state.Tui_app.interrupt_revert
     = Some (Session.id session, Message.id user, true));
  kill_owner owner;
  (* the owner's partial answer is in the reloaded history *)
  Session.add_assistant session "partial answer";
  let state, _ = Tui_app.settle_foreign_interrupt_revert state in
  check "answered foreign turn is not taken back"
    (List.length (Session.history session) = 2
     && session.Session.revert = None
     && state.Tui_app.input.Tui_input.text = "");

  (* --- session.undo while foreign-owned interrupts and waits,
     staging only at settle --- *)
  let session, state = make_state () in
  Session.add_user session "first";
  Session.add_assistant session "answer";
  Session.add_user session "second prompt";
  let second = List.nth (Session.history session) 2 in
  Tui_app.set_claim_hooks ~started:(fun _ -> ()) ~settled:(fun _ -> ())
    ~reload:(fun _ -> Some session);
  let owner = spawn_owner (Session.id session) in
  let state, action = Tui_app.dispatch_command state "session.undo" in
  check "foreign undo interrupts" (action = Tui_app.Interrupt);
  check "foreign undo stages nothing yet" (session.Session.revert = None);
  check "foreign undo arms the settle revert"
    (state.Tui_app.interrupt_revert
     = Some (Session.id session, Message.id second, false));
  let state, persist = Tui_app.settle_foreign_interrupt_revert state in
  check "foreign undo does not settle under the owner"
    (session.Session.revert = None && persist = None);
  kill_owner owner;
  let state, persist = Tui_app.settle_foreign_interrupt_revert state in
  check "foreign undo settle stages the revert"
    (match session.Session.revert with
     | Some revert -> revert.Session.messageID = Message.id second
     | None -> false);
  check "foreign undo settle appends the restored prompt"
    (state.Tui_app.input.Tui_input.text = "second prompt");
  check "foreign undo settle asks to persist" (persist = Some session);

  (* --- session.redo while running: revert.clear BusyErrors, the
     staged revert and restored prompt stay --- *)
  let session, state = make_state () in
  Session.add_user session "undo me";
  let user = List.hd (Session.history session) in
  session.Session.revert <-
    Some
      {
        Session.messageID = Message.id user;
        partID = None;
        snapshot = None;
        files = None;
      };
  let state = running (with_draft state "undo me") in
  let state, action = Tui_app.dispatch_command state "session.redo" in
  check "running redo is a no-op action" (action = Tui_app.Continue);
  check "running redo keeps the staged revert"
    (session.Session.revert <> None);
  check "running redo keeps the restored prompt"
    (state.Tui_app.input.Tui_input.text = "undo me");
  check "running redo toasts busy"
    (state.Tui_app.toast = Some ("Session is busy: " ^ Session.id session));

  (* --- session.redo while foreign-owned: same busy rejection --- *)
  let session, state = make_state () in
  Session.add_user session "undo me too";
  let user = List.hd (Session.history session) in
  session.Session.revert <-
    Some
      {
        Session.messageID = Message.id user;
        partID = None;
        snapshot = None;
        files = None;
      };
  let owner = spawn_owner (Session.id session) in
  let state = with_draft state "undo me too" in
  let state, _ = Tui_app.dispatch_command state "session.redo" in
  check "foreign redo keeps the staged revert"
    (session.Session.revert <> None);
  check "foreign redo keeps the restored prompt"
    (state.Tui_app.input.Tui_input.text = "undo me too");
  check "foreign redo toasts busy"
    (state.Tui_app.toast = Some ("Session is busy: " ^ Session.id session));
  kill_owner owner;
  (* once idle, redo clears as before *)
  let state, _ = Tui_app.dispatch_command state "session.redo" in
  check "idle redo clears revert and restored prompt"
    (session.Session.revert = None
     && state.Tui_app.input.Tui_input.text = "");

  (* --- message-actions Revert while running: revert.stage
     BusyErrors, no command reaches the caller --- *)
  let session, state = make_state () in
  Session.add_user session "revert me";
  let user = List.hd (Session.history session) in
  let state =
    running { state with Tui_app.message_target = Some (Message.id user) }
  in
  let state, action =
    Tui_app.select_dialog state Tui_app.Message_actions "session.revert"
  in
  check "running message revert does not dispatch"
    (action = Tui_app.Continue);
  check "running message revert toasts busy"
    (state.Tui_app.toast = Some ("Session is busy: " ^ Session.id session));
  check "running message revert stages nothing"
    (session.Session.revert = None);
  (* idle, the same selection dispatches as before *)
  let _session, state = make_state () in
  Session.add_user _session "revert me";
  let user = List.hd (Session.history _session) in
  let state =
    { state with Tui_app.message_target = Some (Message.id user) }
  in
  let _state, action =
    Tui_app.select_dialog state Tui_app.Message_actions "session.revert"
  in
  check "idle message revert dispatches"
    (action = Tui_app.Command ("session.revert:" ^ Message.id user));

  print_endline "test_par338 ok"
