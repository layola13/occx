(* par342: composer/home/session visibility parity vs opencode
   v2.6.6 (routes/session/index.tsx composerVisible + Switch,
   session.child.first, Composer onClose; component/prompt
   footer dock gate; read as text only).

   composerVisible = no prompted permission &&
     (composer.open || (parentID && no forms)).
   While it holds, the picker replaces the prompt (and its
   footer): a child session therefore opens on the subagents
   picker with no editable prompt, esc/ctrl+c/up-at-top close
   back to the parent, and session.child.first in a child (or
   while open) only clears the open flag. The queued dock shows
   only while !composer.open && !disabled, so it stays above a
   child picker but hides under a root picker. A form in a
   child hides the picker; a form under an open root picker
   stays behind it. Switching sessions clears the open flag
   (route effect) and lands the picker selection on the
   current session's row. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par342: " ^ name)

let contains text needle =
  let n = String.length needle and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let render state =
  String.concat "\n"
    (Tui_app.render_lines ~color:false ~width:120 ~height:36 state)

let entry id parent_id title =
  Tui_dialog.make_session_entry ~id ?parent_id ~title ()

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

let pending session_id id text : Tui_app.pending_prompt =
  {
    pending_session_id = session_id;
    pending_id = id;
    pending_text = text;
    pending_files = [];
    pending_mentions = [];
    pending_delivery = Tui_app.Queue;
    pending_admitted_at = 0L;
  }

let make_family () =
  let parent = Session.create ~title:"Parent" "ses_parent" in
  Session.add_user parent "parent prompt";
  let child = Session.create ~parentID:"ses_parent" ~title:"Child" "ses_child" in
  Session.add_user child "child prompt";
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false parent
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state =
    Tui_app.set_sessions state
      [
        entry "ses_parent" None "Parent";
        entry "ses_child" (Some "ses_parent") "Child task";
      ]
  in
  (parent, child, state)

let () =
  (* --- child session: picker by default, prompt replaced --- *)
  let _parent, child, state = make_family () in
  let state = Tui_app.switch_session state child in
  check "child open flag stays clear" (not state.composer.open_);
  let state = with_draft state "DRAFTZZ" in
  let text = render state in
  check "child shows subagents picker" (contains text "Subagents");
  check "child hides the prompt draft" (not (contains text "DRAFTZZ"));
  check "child hides prompt metadata" (not (contains text "zzmodel"));
  check "child cursor hidden" (Tui_app.cursor_of_state state = None);
  (* typing is swallowed by the picker, not the prompt *)
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'x', []))
  in
  check "child typing does not edit"
    (state.Tui_app.input.Tui_input.text = "DRAFTZZ"
    && action = Tui_app.Continue);
  (* session.child.first in a child only clears the flag: the
     picker stays (it is the child's prompt replacement) *)
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "child.first in child keeps picker"
    (contains (render state) "Subagents");
  (* esc closes back to the parent *)
  let _state, action =
    Tui_app.step_term_event state (`Key (`Escape, []))
  in
  check "child esc goes to parent"
    (action = Tui_app.Activate_session "ses_parent");

  (* --- child + global form: the form replaces the picker
     (forms() lists global only on a child route; the child's
     own form is answered from the root, see par346) --- *)
  let _parent, child, state = make_family () in
  let state = Tui_app.switch_session state child in
  let state =
    {
      state with
      Tui_app.form_owner = Some "global";
      form_prompt =
        Some
          (Form_present.create_view ~title:"FORMZZ" ~fields:[]);
    }
  in
  let text = render state in
  check "child form shows" (contains text "FORMZZ");
  check "child form hides picker" (not (contains text "Subagents"));

  (* --- child queued dock stays above the picker --- *)
  let _parent, child, state = make_family () in
  let state = Tui_app.switch_session state child in
  let state =
    { state with Tui_app.queued = [ pending "ses_child" "q1" "laterzz" ] }
  in
  let text = render state in
  check "child dock shows" (contains text "1 queued");
  check "child dock above picker" (contains text "Subagents");

  (* --- root picker replaces prompt + footer + dock --- *)
  let _parent, _child, state = make_family () in
  let state =
    { state with Tui_app.queued = [ pending "ses_parent" "q1" "laterzz" ] }
  in
  let state = with_draft state "DRAFTZZ" in
  check "root prompt visible before picker"
    (contains (render state) "DRAFTZZ");
  check "root dock visible before picker"
    (contains (render state) "1 queued");
  let state = with_draft state "" in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "root picker opens" state.composer.open_;
  let state = with_draft state "DRAFTZZ" in
  let text = render state in
  check "root picker shows" (contains text "Subagents");
  check "root picker hides prompt" (not (contains text "DRAFTZZ"));
  check "root picker hides metadata" (not (contains text "zzmodel"));
  check "root picker hides dock" (not (contains text "1 queued"));
  check "root picker cursor hidden"
    (Tui_app.cursor_of_state state = None);
  (* esc closes the root picker and the prompt returns *)
  let state, action =
    Tui_app.step_term_event state (`Key (`Escape, []))
  in
  check "root esc closes picker"
    ((not state.composer.open_) && action = Tui_app.Continue);
  check "root prompt returns" (contains (render state) "DRAFTZZ");

  (* --- form under an open root picker stays behind it --- *)
  let _parent, _child, state = make_family () in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  let state =
    {
      state with
      Tui_app.form_owner = Some "ses_parent";
      form_prompt =
        Some (Form_present.create_view ~title:"FORMZZ" ~fields:[]);
    }
  in
  let text = render state in
  check "root picker over form" (contains text "Subagents");
  check "form behind root picker" (not (contains text "FORMZZ"));

  (* --- switching sessions clears the open flag --- *)
  let parent, child, state = make_family () in
  let state, _ = Tui_app.dispatch_command state "session.child.first" in
  check "picker open before switch" state.composer.open_;
  let state = Tui_app.switch_session state child in
  check "switch clears open flag" (not state.composer.open_);
  let state = Tui_app.switch_session state parent in
  check "switch back keeps flag clear" (not state.composer.open_);
  check "root prompt back after switch"
    (contains (render (with_draft state "DRAFTZZ")) "DRAFTZZ");

  print_endline "test_par342 ok"
