(* par454: composer/home rescan vs original v2.6.6.
   prompt/move.tsx selectWorkspace + prompt/index.tsx
   submitInner getDirectory: selecting New in the workspaces
   dialog on the home route only stages the destination (the
   footer shows "(new worktree)"); the next submit creates the
   worktree, then the session, then sends. A creation failure
   restores the entry, records no history, and toasts
   "Creating workspace failed". In a session, New still
   creates immediately. Argument slash commands run before
   getDirectory and leave the destination staged.
   Rescanned without new gaps: home footer, composer tabs,
   prompt metadata, draft stash, local attachments, mentions,
   autocomplete, history/stash, submit ordering, shell mode,
   paste folding, external editor, placeholders, /cd. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par454: " ^ name)

let contains needle lines =
  List.exists
    (fun line ->
      let n = String.length needle and m = String.length line in
      let rec go i =
        i + n <= m && (String.sub line i n = needle || go (i + 1))
      in
      go 0)
    lines

let state_of session =
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:session.Session.location.directory ~color_enabled:false
      session
  in
  Tui_app.create ~width:120 ~height:36 tui

let lines state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let key event state = Tui_app.step_term_event state event
let enter = `Key (`ASCII 'M', [ `Ctrl ])

let type_text state text =
  String.fold_left
    (fun state c -> fst (key (`Key (`ASCII c, [])) state))
    state text

(* Confirm the worktree-name panel with [name] typed. *)
let confirm_new_worktree state name =
  let state = Tui_app.open_panel state Tui_app.Worktree_name in
  let state =
    {
      state with
      Tui_app.rename_text = name;
      rename_cursor = String.length name;
    }
  in
  key enter state

let () =
  (* home: New stages, stays home, footer shows the pending row *)
  let home = Session.create_new () in
  let state = state_of home in
  let state, action = confirm_new_worktree state "feat" in
  check "home new continues" (action = Tui_app.Continue);
  check "home new staged"
    (state.Tui_app.move_destination = Some (Worktree.New "feat"));
  check "home new no progress" (state.Tui_app.move_progress = None);
  check "home new panel closed" (state.Tui_app.panel = None);
  check "footer pending new" (contains "(new worktree)" (lines state));

  (* argument slash runs before getDirectory: still staged *)
  let state_cd =
    {
      state with
      Tui_app.input =
        {
          state.Tui_app.input with
          Tui_input.text = "/cd /tmp";
          cursor = 8;
          autocomplete = None;
        };
    }
  in
  let state_cd, action = Tui_app.step_input state_cd Tui_input.Enter in
  check "argument slash cd" (action = Tui_app.Cd_directory "/tmp");
  check "argument slash keeps destination"
    (state_cd.Tui_app.move_destination = Some (Worktree.New "feat"));

  (* blank submit does not create *)
  let state_blank, action = key enter state in
  check "blank submit continues" (action = Tui_app.Continue);
  check "blank submit keeps destination"
    (state_blank.Tui_app.move_destination = Some (Worktree.New "feat"));

  (* home submit creates first: staged action, progress shown,
     history not yet recorded *)
  let state_submit = type_text state "hello" in
  let state_submit, action = key enter state_submit in
  let staged =
    match action with
    | Tui_app.Workspace_staged_submit staged -> staged
    | _ -> failwith "test_par454: home submit not staged"
  in
  check "staged selection"
    (staged.Tui_app.staged_selection = Worktree.New "feat");
  check "staged entry" (staged.Tui_app.staged_entry.text = "hello");
  check "staged delivery" (staged.Tui_app.staged_delivery = `Steer);
  check "creating progress"
    (state_submit.Tui_app.move_progress
    = Some Worktree.move_progress_creating_worktree);
  check "footer creating" (contains "Creating worktree..." (lines state_submit));
  check "history unrecorded"
    (state_submit.Tui_app.input.history
    = staged.Tui_app.staged_history_before);

  (* creation failure: entry restored, destination cleared,
     history still unrecorded, error toast *)
  let state_fail =
    Tui_app.fail_staged_submit state_submit staged "disk full"
  in
  check "fail clears destination" (state_fail.Tui_app.move_destination = None);
  check "fail clears progress" (state_fail.Tui_app.move_progress = None);
  check "fail restores entry" (state_fail.Tui_app.input.text = "hello");
  check "fail history unrecorded"
    (state_fail.Tui_app.input.history = staged.Tui_app.staged_history_before);
  check "fail toast title"
    (contains "Creating workspace failed" (lines state_fail));
  check "fail toast message" (contains "disk full" (lines state_fail));

  (* creation success: replay submits in the fresh session and
     records history once *)
  let fresh = Session.create_new () in
  let state_fresh =
    {
      (state_of fresh) with
      Tui_app.move_destination = Some (Worktree.New "feat");
      move_progress = Some Worktree.move_progress_creating_session;
    }
  in
  let state_done, action = Tui_app.complete_staged_submit state_fresh staged in
  check "complete submits" (action = Tui_app.Submit "hello");
  check "complete clears destination"
    (state_done.Tui_app.move_destination = None);
  check "complete clears progress" (state_done.Tui_app.move_progress = None);
  check "complete records history"
    (match List.rev state_done.Tui_app.input.history with
     | entry :: _ -> entry.Tui_input.text = "hello"
     | [] -> false);

  (* queue delivery also creates first, then queues *)
  let state_queue = type_text state "later" in
  let state_queue, action =
    Tui_app.dispatch_command state_queue "prompt.queue"
  in
  let staged_queue =
    match action with
    | Tui_app.Workspace_staged_submit staged -> staged
    | _ -> failwith "test_par454: queue submit not staged"
  in
  check "queue staged delivery" (staged_queue.Tui_app.staged_delivery = `Queue);
  check "queue creating progress"
    (state_queue.Tui_app.move_progress
    = Some Worktree.move_progress_creating_worktree);
  let _state_done, action =
    Tui_app.complete_staged_submit state_fresh staged_queue
  in
  check "queue complete submits" (action = Tui_app.Submit "later");

  (* in a session, New creates immediately with progress *)
  let session = Session.create_new ~title:"Alpha" () in
  Session.add_user session "first question";
  let state = state_of session in
  let state, action = confirm_new_worktree state "feat" in
  check "session new immediate"
    (action = Tui_app.Workspace_selected (Worktree.New "feat"));
  check "session new not staged" (state.Tui_app.move_destination = None);
  check "session new progress"
    (state.Tui_app.move_progress
    = Some Worktree.move_progress_creating_worktree);
  print_endline "par454 ok"
