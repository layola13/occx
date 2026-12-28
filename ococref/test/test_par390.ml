(* par390: composer/home scan vs opencode v2.6.6 (text only:
   packages/cli-rs tui prompt/autocomplete/mod.rs refresh/scroll,
   packages/tui routes/session/composer/tabs.ts
   createComposerTabs).

   - autocomplete refresh(): a search change resets selected AND
     offset together. The stored wheel offset went stale when
     the query changed (selection back at 0, window shown from
     the top), and the next wheel-down scrolled from the stale
     offset, skipping a windowful of options. The wheel now
     scrolls from the effective window start the render and the
     mouse rows already used.
   - composer tabs pick(): when the active tab unregisters
     (the jobs tab leaving as its last job ends) the picker
     falls back to the requested defaultTab, not always to
     Subagents, restoring that tab's own selection; a requested
     tab registering late takes over only before the user has
     chosen a tab. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par390: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let step state event = Tui_app.step_term_event ~now:1000. state event

let lines_of state =
  Tui_app.render_lines ~color:false ~width:100 ~height:30 state

let make_state ?candidates session_id =
  let session = Session.create session_id in
  Session.add_user session "first question";
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build"
          ~model:
            { Message.id = "m0"; providerID = "p0"; variant = None }
          "answer"));
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:100 ~height:30 ?candidates tui

let autocomplete_of state =
  match state.Tui_app.input.Tui_input.autocomplete with
  | Some ac -> ac
  | None -> failwith "par390: autocomplete closed"

let popup_first_row state =
  lines_of state
  |> List.mapi (fun y line -> (y, line))
  |> List.filter (fun (_, line) -> contains line "┃ alias/f")
  |> List.map fst
  |> function
  | row :: _ -> row
  | [] -> failwith "par390: autocomplete rows not rendered"

let () =
  (* --- autocomplete: query change resets the wheel window --- *)
  let reference =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:"@alias" ~is_directory:true
      ~server_path:"/refs/alias" "alias"
  in
  let files =
    List.init 20 (fun i ->
        let value = Printf.sprintf "alias/f%02d" i in
        Tui_input.completion_option ~kind:Tui_input.OReference
          ~display:value ~server_path:("/refs/" ^ value) value)
  in
  let candidates =
    {
      Tui_input.no_candidates with
      references = [ reference ];
      files;
    }
  in
  let state = make_state ~candidates "ses_par390_ac" in
  let state =
    List.fold_left
      (fun state c -> fst (step state (`Key (`ASCII c, []))))
      state [ '@'; 'a'; 'l'; 'i'; 'a'; 's'; '/' ]
  in
  let ac = autocomplete_of state in
  check "nested reference lists 20"
    (List.length ac.options = 20 && ac.selected = 0);
  let row = popup_first_row state in
  let state, _ =
    step state (`Mouse (`Press (`Scroll `Down), (10, row + 2), []))
  in
  let ac = autocomplete_of state in
  check "wheel scrolls window"
    (state.Tui_app.autocomplete_offset = 3 && ac.selected = 3);
  (* typing changes the search: selection resets to 0 and the
     window shows from the top again *)
  let state, _ = step state (`Key (`ASCII 'f', [])) in
  let ac = autocomplete_of state in
  check "query change resets selection"
    (List.length ac.options = 20 && ac.selected = 0);
  let rendered = String.concat "\n" (lines_of state) in
  check "query change window back at top"
    (contains rendered "alias/f00");
  (* the next wheel-down scrolls one step from the shown
     window (offset 3), not from the stale offset (would be 6) *)
  let row = popup_first_row state in
  let state, _ =
    step state (`Mouse (`Press (`Scroll `Down), (10, row + 2), []))
  in
  let ac = autocomplete_of state in
  check "wheel after query change does not skip"
    (state.Tui_app.autocomplete_offset = 3 && ac.selected = 3);

  (* --- composer: jobs tab leaving falls back to defaultTab --- *)
  Background_jobs.clear ();
  let state = make_state "ses_par390_jobs" in
  for i = 0 to 1 do
    ignore
      (Background_jobs.register ~session_id:"ses_par390_jobs"
         ~kind:Background_jobs.Shell
         ~id:("shell_" ^ string_of_int i)
         ~command:("cmd" ^ string_of_int i) ())
  done;
  (* opened on Shell (the requested tab), user switched to Jobs,
     then the last job ended: no live jobs remain *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:
        [
          Tui_sidebar.Subagents;
          Tui_sidebar.Shell;
          Tui_sidebar.Jobs;
          Tui_sidebar.Terminals;
        ]
      ~default_tab:Tui_sidebar.Jobs
      ~entries:[ (Tui_sidebar.Jobs, [ "job-a" ]) ]
      ()
  in
  let composer =
    {
      composer with
      Tui_sidebar.default_tab = Some Tui_sidebar.Shell;
      chosen = true;
      saved_selected = [ (Tui_sidebar.Shell, (1, 0)) ];
    }
  in
  let state = { state with Tui_app.composer } in
  let rendered = String.concat "\n" (lines_of state) in
  check "jobs leaving shows requested tab rows"
    (contains rendered "cmd0" && contains rendered "cmd1"
    && not (contains rendered "job-a")
    && not (contains rendered "No active subagents"));
  let state, _ = step state (`Key (`ASCII 'x', [])) in
  check "jobs leaving falls back to defaultTab"
    (state.Tui_app.composer.active_tab = Tui_sidebar.Shell);
  check "fallback restores tab selection"
    (state.Tui_app.composer.selected = 1);
  Background_jobs.clear ();

  (* --- composer: late requested tab vs chosen --- *)
  let with_composer session_id ~default_tab ~active_tab ~chosen =
    let state = make_state session_id in
    let composer =
      Tui_sidebar.create_composer ~open_:true ~color_enabled:false
        ~registered:
          [
            Tui_sidebar.Subagents;
            Tui_sidebar.Shell;
            Tui_sidebar.Terminals;
          ]
        ~default_tab ()
    in
    let composer =
      { composer with Tui_sidebar.active_tab; chosen }
    in
    { state with Tui_app.composer }
  in
  let state =
    with_composer "ses_par390_late" ~default_tab:Tui_sidebar.Shell
      ~active_tab:Tui_sidebar.Subagents ~chosen:false
  in
  let state, _ = step state (`Key (`ASCII 'x', [])) in
  check "late requested tab takes over before a choice"
    (state.Tui_app.composer.active_tab = Tui_sidebar.Shell);
  let state =
    with_composer "ses_par390_chosen" ~default_tab:Tui_sidebar.Shell
      ~active_tab:Tui_sidebar.Subagents ~chosen:true
  in
  let state, _ = step state (`Key (`ASCII 'x', [])) in
  check "chosen tab survives late registration"
    (state.Tui_app.composer.active_tab = Tui_sidebar.Subagents);

  (* requested tab itself gone: pick() lands on the first tab *)
  let state = make_state "ses_par390_gone" in
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:
        [
          Tui_sidebar.Subagents;
          Tui_sidebar.Shell;
          Tui_sidebar.Jobs;
          Tui_sidebar.Terminals;
        ]
      ~default_tab:Tui_sidebar.Jobs
      ~entries:[ (Tui_sidebar.Jobs, [ "job-a" ]) ]
      ()
  in
  let state = { state with Tui_app.composer } in
  let state, _ = step state (`Key (`ASCII 'x', [])) in
  check "requested tab gone falls back to first tab"
    (state.Tui_app.composer.active_tab = Tui_sidebar.Subagents);

  print_endline "test_par390 ok"
