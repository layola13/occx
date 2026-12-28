(* par281: subagent / todo / session navigation / palette gating
   rescan vs upstream v2.6.6 (text only: packages/tui TS +
   packages/cli-rs tui).

   Gaps fixed:
   - palette (dialogs/palette.rs + ui/palette.rs over
     keymap.commands() reachable): media.pip.toggle/expand/close
     register only while the picture-in-picture is open
     (media/pip.rs commands()) and had no palette rows at all;
     session.media.view is enabled only while the session
     gallery is non-empty (routes/session actions.rs media =
     media::has_media), not on the rich-media flag alone;
     prompt.editor/prompt.skills and the stash commands are
     enabled only while the prompt is shown (prompt/editor.rs,
     prompt/stash.rs shown()), so a permission/form replacing
     the prompt drops their rows; session.find also needs a
     mounted prompt (actions.rs find_enabled), not just the
     session-find experiment.
   - subagents-tab.tsx: the "@{agent} subagent" match is
     stripped from the row title whether or not SessionInfo.agent
     names the agent (the label still prefers SessionInfo.agent).
   - message-navigation.ts findMessageBoundary / last user:
     text.trim() is JS whitespace, so a message of only U+3000
     is not a navigation boundary (String.trim is ASCII-only).

   Todo checked with no gap: util/todo.ts parseTodos/sessionTodos,
   component/todo-item.tsx, feature-plugins/sidebar/todo.tsx and
   cli-rs sidebar_todo.rs/tools/todo.rs already match (marker,
   cancelled strike on content only, fold > 2 with remaining
   count, latest completed todowrite before the revert boundary,
   a missing "todos" key keeping the earlier list per
   sidebar_todo.rs). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par281: " ^ name)

let has options value =
  List.exists (fun (item : Tui_dialog.item) -> item.value = value) options

let item_of options value =
  List.find_opt (fun (item : Tui_dialog.item) -> item.value = value) options

let palette ?has_pip ?prompt_shown ?rich_media ?has_session_media () =
  Tui_dialog.command_palette ?has_pip ?prompt_shown ?rich_media
    ?has_session_media ()
  |> Tui_dialog.visible_options

let () =
  (* --- palette: pip rows only while the pip is open --- *)
  let closed = palette () in
  List.iter
    (fun id -> check ("pip hidden without pip: " ^ id) (not (has closed id)))
    [ "media.pip.toggle"; "media.pip.expand"; "media.pip.close" ];
  let open_ = palette ~has_pip:true () in
  List.iter
    (fun id -> check ("pip shown with pip: " ^ id) (has open_ id))
    [ "media.pip.toggle"; "media.pip.expand"; "media.pip.close" ];
  (match item_of open_ "media.pip.toggle" with
   | Some item ->
       check "pip title" (item.title = "Picture-in-picture: play or pause");
       check "pip category" (item.category = Some "Media")
   | None -> check "pip toggle row present" false);

  (* --- palette: media view needs a non-empty gallery --- *)
  check "media hidden: rich on, gallery empty"
    (not
       (has
          (palette ~rich_media:true ~has_session_media:false ())
          "session.media.view"));
  check "media shown: gallery non-empty"
    (has
       (palette ~rich_media:true ~has_session_media:true ())
       "session.media.view");

  (* --- palette: prompt-hidden drops editor/skills/stash --- *)
  let hidden = palette ~prompt_shown:false () in
  List.iter
    (fun id ->
      check ("prompt-hidden drops " ^ id) (not (has hidden id)))
    [
      "prompt.editor"; "prompt.skills"; "prompt.stash";
      "prompt.stash.pop"; "prompt.stash.list";
    ];
  (* neighbours without a shown gate stay *)
  check "queue stays while prompt hidden" (has hidden "prompt.queue");
  check "model stays while prompt hidden" (has hidden "model.list");
  let shown = palette ~prompt_shown:true () in
  List.iter
    (fun id -> check ("prompt shown keeps " ^ id) (has shown id))
    [ "prompt.editor"; "prompt.skills"; "prompt.stash" ];

  (* --- live palette: rich on but no gallery media --- *)
  let session = Session.create_new ~title:"par281" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state =
    {
      state with
      screens =
        {
          state.screens with
          experiments_flag_enabled =
            (fun name -> name = "rich_media" || name = "session-find");
        };
    }
  in
  let palette_options state =
    let state, _ = Tui_app.dispatch_command state "command.palette.show" in
    match state.dialog with
    | Some (_, dialog) -> Tui_dialog.visible_options dialog
    | None -> failwith "par281: palette did not open"
  in
  let options = palette_options state in
  check "live: media hidden (rich on, empty gallery)"
    (not (has options "session.media.view"));
  check "live: find shown (experiment + prompt mounted)"
    (has options "session.find");
  check "live: pip hidden (no pip)" (not (has options "media.pip.toggle"));
  ignore
    (Session.add_message session
       (Message.user
          ~files:
            [
              Message.Object
                [
                  ("mime", Message.String "image/png");
                  ("data", Message.String "AAAA");
                  ("name", Message.String "shot.png");
                ];
            ]
          "look"));
  let options = palette_options state in
  check "live: media shown (gallery has the image)"
    (has options "session.media.view");

  (* --- subagent row: title strip with SessionInfo.agent --- *)
  let parent = Session.create_new ~title:"Parent" () in
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false parent
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let entry id parent_id title agent =
    Tui_dialog.make_session_entry ~id ?parent_id ~title ?agent ()
  in
  let state =
    Tui_app.set_sessions state
      [
        entry parent.Session.id None "Parent" None;
        entry "ses_child" (Some parent.Session.id)
          "Fix the bug @explore subagent" (Some "explore");
        entry "ses_child2" (Some parent.Session.id)
          "Audit @general subagent" None;
      ]
  in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "composer opens" state.composer.open_;
  (* inactive filter shows both idle children *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'a', [ `Ctrl ]))
  in
  let entries =
    List.assoc Tui_sidebar.Subagents state.composer.entries
  in
  check "agent-field row strips the title match"
    (List.mem "Explore: Fix the bug" entries);
  check "title-match row still strips"
    (List.mem "General: Audit" entries);

  (* --- session navigation: JS-whitespace-only is no boundary --- *)
  let session = Session.create_new ~title:"par281 nav" () in
  Session.add_user ~id:"msg_first" session "first question";
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build"
          ~model:{ Message.id = "m"; providerID = "p"; variant = None }
          (List.init 20 (fun i -> Printf.sprintf "answer line %02d" i)
           |> String.concat "\n\n")));
  Session.add_user ~id:"msg_ideo" session "\u{3000}\u{00a0}";
  Session.add_user ~id:"msg_last" session "last question";
  let tui =
    Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let state = Tui_app.create ~width:80 ~height:30 tui in
  let state = { state with Tui_app.transcript_offset = Some 0 } in
  let state, _ = Tui_app.dispatch_command state "session.message.next" in
  check "next lands on the first user message"
    (state.Tui_app.navigation_message = Some "msg_first");
  let state, _ = Tui_app.dispatch_command state "session.message.next" in
  check "next skips the ideographic-space message"
    (state.Tui_app.navigation_message <> Some "msg_ideo"
     && state.Tui_app.navigation_message <> None);
  (* walk to the end: the last boundary is the real last user *)
  let rec walk state n =
    if n = 0 then state
    else
      let state, _ =
        Tui_app.dispatch_command state "session.message.next"
      in
      walk state (n - 1)
  in
  let state = walk state 4 in
  check "walk ends on the last user message"
    (state.Tui_app.navigation_message = Some "msg_last");
  (* last-user jump ignores a trailing whitespace-only user *)
  Session.add_user ~id:"msg_trail" session "\u{3000}";
  let state, _ =
    Tui_app.dispatch_command state "session.messages_last_user"
  in
  check "last user is the real one, not the whitespace tail"
    (state.Tui_app.navigation_message = Some "msg_last");
  print_endline "par281 ok"
