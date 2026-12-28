(* par458: composer/home rescan vs opencode v2.6.6
   (component/prompt/index.tsx submitInner, routes/home.tsx,
   routes/session/index.tsx onEmptySubmit).

   Gap fixed: submitInner returns through onEmptySubmit before
   the agent/model checks only on home, in shell mode, or for
   queue delivery. A blank normal Enter in a session therefore
   runs the agent check, the no-selection warning and the
   model-unavailable refusal, then commitSelection, and only
   then hands off to onEmptySubmit (steer the next queued
   prompt) -- even when no queued prompt is waiting. ococ only
   ran that path when a queued prompt existed, so a blank Enter
   with nothing queued silently did nothing: no warning with no
   model selected, no unavailable toast, and the composer's
   model selection never committed. The whitespace draft stays
   in the composer in every case (the snapshot clear needs a
   non-empty trimmed text).

   Rescanned without new gaps: home footer/update row, prompt
   metadata/footer, autocomplete options/select/complete/hide/
   destructive, mention/reference/directory completion,
   history/stash/frecency, paste folding and attachment labels,
   shell-mode keys, clearPrompt retention, composer tabs,
   /cd, external editor, placeholders. Leftovers: the
   editor-context subsystem and the composer draft media strip
   (known gaps, too large for this line); is_home is a
   heuristic, so an empty-history session still reads as home
   for the blank-Enter checks. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par458: " ^ name)

let entry : Tui_dialog.model_entry =
  {
    provider_id = "p0";
    provider_name = "P0";
    model_id = "m1";
    name = "M1";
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

let make_state ?(agent = "build") ?(model = "m1") ?(models = [ entry ])
    ?(home = false) () =
  let session =
    if home then Session.create_new ()
    else Session.create_new ~title:"Par458" ()
  in
  if not home then Session.add_user session "first question";
  let tui =
    Tui.create ~agent ~model ~provider:"p0" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 ~models tui)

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
  (* --- blank session Enter, nothing queued, no model --- *)
  let _session, state = make_state ~model:"" ~models:[] () in
  let state = with_input state "   " Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank session enter no model warns"
    (action = Tui_app.Connect_prompt_warning);
  check "blank session enter keeps whitespace draft"
    (state.input.text = "   ");
  check "blank session enter records no history"
    (state.input.history = []);

  (* --- blank session Enter, unavailable model --- *)
  let _session, state = make_state ~model:"m9" () in
  let state = with_input state "" Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank session enter unavailable continues"
    (action = Tui_app.Continue);
  check "blank session enter unavailable toast"
    (state.Tui_app.toast
    = Some "p0/m9 is not available in this session's location");

  (* --- blank session Enter, no agent: silent, no commit --- *)
  let session, state = make_state ~agent:"" () in
  ignore
    (Session.switch_model session
       { Message.id = "m0"; providerID = "p0"; variant = None });
  let state = with_input state "" Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank session enter no agent silent"
    (action = Tui_app.Continue && state.Tui_app.toast = None);
  check "blank session enter no agent does not commit"
    (match session.Session.model with
     | Some model -> model.Message.id = "m0"
     | None -> false);

  (* --- blank session Enter commits the selection --- *)
  let session, state = make_state () in
  ignore
    (Session.switch_model session
       { Message.id = "m0"; providerID = "p0"; variant = None });
  let state = with_input state "  " Tui_input.Normal in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank session enter commits continues"
    (action = Tui_app.Continue);
  check "blank session enter commits model"
    (match session.Session.model with
     | Some model -> model.Message.id = "m1"
     | None -> false);
  check "blank session enter appends model-switched row"
    (match List.rev (Session.history session) with
     | Message.ModelSelected _ :: _ -> true
     | _ -> false);
  check "blank session enter commit keeps draft"
    (state.input.text = "  " && state.input.history = []);

  (* --- blank session Enter commits, then steers queued --- *)
  let session, state = make_state () in
  ignore
    (Session.switch_model session
       { Message.id = "m0"; providerID = "p0"; variant = None });
  let state =
    { state with queued = [ queued_entry (Session.id session) ] }
  in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "blank session enter steers queued"
    (List.for_all
       (fun (e : Tui_app.pending_prompt) ->
         e.pending_delivery = Tui_app.Steer)
       state.queued);
  check "blank session enter promotion commits first"
    (match session.Session.model with
     | Some model -> model.Message.id = "m1"
     | None -> false);

  (* --- home and shell blank Enter stay silent --- *)
  let _session, state = make_state ~model:"" ~models:[] ~home:true () in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank home enter no model silent"
    (action = Tui_app.Continue && state.Tui_app.toast = None);
  let _session, state = make_state ~model:"" ~models:[] () in
  let state = with_input state "" Tui_input.Shell in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "blank shell enter no model silent"
    (action = Tui_app.Continue && state.Tui_app.toast = None);

  (* --- blank queue delivery returns before the checks --- *)
  let _session, state = make_state ~model:"" ~models:[] () in
  let state, action =
    Tui_app.dispatch_command state "prompt.queue"
  in
  check "blank queue no model silent"
    (action = Tui_app.Continue && state.Tui_app.toast = None
   && state.queued = [])
