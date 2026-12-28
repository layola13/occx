(* par302: composer/input/autocomplete/history/queue/steer/
   attachments/mention vs upstream v2.6.6
   (packages/tui/src/component/prompt/{index,autocomplete}.tsx,
   prompt/{history,attachment,display,parse,part,mention}.ts,
   routes/session/index.tsx undoPending).
   Fixes covered:
   - config prompt.paste="full" never reached the composer:
     large pastes folded exactly like "compact" (initial state,
     set_settings_stored and app.toggle.paste_summary now sync
     input.paste_full).
   - Fresh-composer replacements (fork restore, redo clear,
     stash push/restore, draft home, error investigate) dropped
     the in-memory prompt history and the paste config; the
     history provider and config live outside the composer in
     the original (Tui_input.fresh).
   - Queued-prompt undo replaced the typed draft; undoPending
     appends the restored prompt after it (appendPrompt), file
     chips shifting by the separator.
   - Escape-hidden autocomplete stayed hidden after a redo
     landing back on the same text; hide() sets no
     dismissedValue in the original, so the content change
     reopens it.
   - persistablePrompt's media regex needs a subtype:
     "data:image/;base64," is not kept as prompt-media. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par302: " ^ name)

let history_entry text =
  {
    Tui_input.text;
    mode = Tui_input.Normal;
    pasted = [];
    mentions = [];
    files = [];
  }

let stored_paste value (setting : Tui_dialogs.setting) =
  if setting.path = [ "prompt"; "paste" ] then
    Some (Tui_dialogs.SString value)
  else None

let make_state ?settings_stored () =
  let session = Session.create_new ~title:"par302" () in
  let tui =
    Tui.create ~agent:"build" ~model:"iceman-free" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:80 ~height:24 ?settings_stored tui

let big_paste = "one\ntwo\nthree\nfour"

let () =
  (* ---- prompt.paste = "full" reaches the composer ---- *)
  let state = make_state ~settings_stored:(stored_paste "full") () in
  check "initial paste_full from config" state.input.paste_full;
  let pasted = Tui_input.paste state.input big_paste in
  check "full paste stays unfolded"
    (pasted.text = big_paste && pasted.pasted = []);
  let state =
    Tui_app.set_settings_stored state (stored_paste "compact")
  in
  check "set_settings_stored compact" (not state.input.paste_full);
  let folded = Tui_input.paste state.input big_paste in
  check "compact paste folds"
    (folded.text = "[Pasted ~4 lines] " && List.length folded.pasted = 1);
  let state, _ =
    Tui_app.dispatch_command state "app.toggle.paste_summary"
  in
  check "toggle paste summary live-applies" state.input.paste_full;
  let state, _ =
    Tui_app.dispatch_command state "app.toggle.paste_summary"
  in
  check "toggle back to compact" (not state.input.paste_full);

  (* ---- fresh composer keeps history + paste config ---- *)
  let input =
    {
      (Tui_input.create ~width:42 ~paste_full:true
         ~history:[ history_entry "earlier" ] ())
      with
      text = "draft";
      cursor = 5;
      mode = Tui_input.Shell;
    }
  in
  let fresh = Tui_input.fresh input in
  check "fresh clears draft"
    (fresh.text = "" && fresh.cursor = 0 && fresh.mode = Tui_input.Normal);
  check "fresh keeps width/history/paste_full"
    (fresh.width = 42 && fresh.paste_full
    && List.length fresh.history = 1);

  (* fork restore used to drop history *)
  let state = make_state ~settings_stored:(stored_paste "full") () in
  let state =
    {
      state with
      input =
        {
          state.input with
          history = [ history_entry "earlier" ];
        };
    }
  in
  let fork = Session.create_new ~title:"fork" () in
  let state =
    Tui_app.fork_settled state fork ~restored_prompt:(Some "restored")
  in
  check "fork restore text" (state.input.text = "restored");
  check "fork restore keeps history"
    (List.length state.input.history = 1);
  check "fork restore keeps paste_full" state.input.paste_full;

  (* ---- queued undo appends after the typed draft ---- *)
  let state = make_state () in
  let session_id =
    Session.id state.live.Tui_live.app.Tui_notty.tui.Tui.session
  in
  let chip =
    {
      Tui_input.uri = "data:image/png;base64,AAAA";
      name = Some "clipboard";
      description = None;
      path = None;
      server = None;
      label = "[Image 1]";
      start = 7;
      stop = 16;
    }
  in
  let entry =
    {
      Tui_app.pending_session_id = session_id;
      pending_id = "msg_queued";
      pending_text = "queued [Image 1]";
      pending_files = [ chip ];
      pending_mentions = [];
      pending_delivery = Tui_app.Queue;
      pending_admitted_at = 0L;
    }
  in
  let state =
    {
      state with
      queued = [ entry ];
      input =
        {
          state.input with
          text = "typed draft";
          cursor = 11;
          history = [ history_entry "earlier" ];
        };
    }
  in
  let state, _ =
    Tui_app.dispatch_command state "session.queued_prompts"
  in
  check "queued dialog opens" (state.dialog <> None);
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'u', [ `Ctrl ]))
  in
  check "queued undo appends, draft kept"
    (state.input.text = "typed draft\n\nqueued [Image 1]");
  check "queued undo cursor at end"
    (state.input.cursor = String.length state.input.text);
  check "queued undo chip shifted by separator"
    (match state.input.files with
     | [ file ] -> file.start = 7 + 13 && file.stop = 16 + 13
     | _ -> false);
  check "queued undo keeps history"
    (List.length state.input.history = 1);
  check "queued entry consumed" (state.queued = []);

  (* ---- redo back onto escape-hidden text reopens autocomplete ---- *)
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [
          Tui_input.completion_option ~kind:Tui_input.OFile
            ~display:"foo.ml" "foo.ml";
        ];
    }
  in
  let step state key =
    fst (Tui_input.step_with_candidates state candidates key)
  in
  let input = Tui_input.create () in
  let input = step input (Tui_input.Char "@") in
  let input = step input (Tui_input.Char "f") in
  let input = step input (Tui_input.Char "o") in
  check "mention popup open" (input.autocomplete <> None);
  let input = step input (Tui_input.Char "x") in
  let input = step input Tui_input.Backspace in
  check "back to @fo, popup open"
    (input.text = "@fo" && input.autocomplete <> None);
  let input = step input Tui_input.Escape in
  check "escape hides" (input.autocomplete = None);
  let input = step input Tui_input.Undo in
  check "undo to @fox" (input.text = "@fox");
  let input = step input Tui_input.Redo in
  check "redo to @fo reopens popup"
    (input.text = "@fo" && input.autocomplete <> None);

  (* ---- data:image/;base64, is not a kept media uri ---- *)
  let dir = Filename.temp_file "par302" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let entry =
    {
      (history_entry "[Image 1]") with
      files =
        [
          {
            Tui_input.uri = "data:image/;base64,AAAA";
            name = Some "clipboard";
            description = None;
            path = None;
            server = None;
            label = "[Image 1]";
            start = 0;
            stop = 9;
          };
        ];
    }
  in
  let kept = Prompt_attach.persistable_entry dir entry in
  check "empty subtype uri kept as-is"
    (match kept.files with
     | [ file ] -> file.uri = "data:image/;base64,AAAA" && file.path = None
     | _ -> false);
  check "no prompt-media written for empty subtype"
    (not (Sys.file_exists (Filename.concat dir "prompt-media")));
  let entry =
    {
      entry with
      files =
        [
          {
            Tui_input.uri = "data:image/png;base64,AAAA";
            name = Some "clipboard";
            description = None;
            path = None;
            server = None;
            label = "[Image 1]";
            start = 0;
            stop = 9;
          };
        ];
    }
  in
  let kept = Prompt_attach.persistable_entry dir entry in
  check "real image uri kept as file"
    (match kept.files with
     | [ file ] ->
         String.length file.uri > 7
         && String.sub file.uri 0 7 = "file://"
         && file.path <> None
     | _ -> false);
  print_endline "par302 ok"
