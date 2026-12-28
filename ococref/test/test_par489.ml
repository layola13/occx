(* par489: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: mini/footer.prompt.tsx move/restore/
   restoreParts + prompt.shared.ts movePromptHistory/
   pushPromptHistory + session.shared.ts messagePrompt/
   sessionHistory; sidebar/diff/form rescanned, no further
   provable gap taken this round).

   Gap fixed (the par465/par477 leftover, known mini history
   recall gap): recall restored text only. The original
   move() restores the whole RunPrompt -- restore(value) sets
   shell mode from value.mode and restoreParts reinstalls the
   file/agent/skill parts -- and stepping past the newest
   entry restores the stashed live draft whole (stash =
   promptCopy(draft) on the first Up). ococ cleared chips on
   Up, left stale chips on Down, never restored shell mode or
   agent/skill mentions, and dropped the draft's parts, so a
   recalled prompt resubmitted without its attachments/agent.
   Each ring entry now carries its restorable parts (shell +
   chips + mentions) beside the promptSame key, loaded
   entries rebuild them from messagePrompt's file/agent/skill
   parts, and the draft stash carries them too. A mentionless
   agent/skill part (no source range) also survives resubmit,
   as syncParts retains parts with no extmark. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par489: " ^ name)

let fresh id = Mini.create (Session.create id)

let chip : Tui_input.file_chip =
  {
    uri = "data:image/png;base64,AAAA";
    name = Some "clipboard";
    description = None;
    path = None;
    server = None;
    label = "[Image 1]";
    start = 0;
    stop = 9;
  }

let agent_mention : Tui_input.mention =
  {
    kind = Tui_input.Agent;
    name = "plan";
    start = 10;
    stop = 15;
    text = "@plan";
    path = None;
  }

let up state = fst (Mini.step { state with Mini.cursor = 0 } Mini.Up)

let down state =
  fst
    (Mini.step
       { state with Mini.cursor = List.length (Mini.codepoints state.Mini.input) }
       Mini.Down)

(* pushed entry: chip + agent mention restore on recall, and a
   verbatim resubmit dedups against the entry (parts roundtrip) *)
let () =
  let state = fresh "ses_par489_push" in
  let state =
    fst
      (Mini.submit ~mentions:[ agent_mention ]
         {
           state with
           Mini.input = "[Image 1] @plan go";
           Mini.cursor = 19;
           Mini.attachments = [ chip ];
         })
  in
  check "pushed" (state.Mini.history = [ "[Image 1] @plan go" ]);
  check "draft cleared"
    (state.Mini.attachments = [] && state.Mini.draft_mentions = []);
  let recalled = up state in
  check "recall text" (recalled.Mini.input = "[Image 1] @plan go");
  check "recall chip" (recalled.Mini.attachments = [ chip ]);
  check "recall agent" (recalled.Mini.draft_mentions = [ agent_mention ]);
  check "recall normal mode" (recalled.Mini.mode = Mini.Normal);
  let resubmitted = fst (Mini.step recalled Mini.Enter) in
  check "resubmit dedups" (List.length resubmitted.Mini.history = 1)

(* shell entry recalls into shell mode; stepping past the
   newest restores the stashed draft whole (text, chip,
   mention, shell), and Down onto an entry replaces stale
   parts instead of keeping the previous entry's *)
let () =
  let state = fresh "ses_par489_shell" in
  let state =
    fst
      (Mini.submit
         {
           state with
           Mini.input = "ls -la";
           Mini.cursor = 6;
           Mini.mode = Mini.Shell;
         })
  in
  let state =
    fst
      (Mini.submit ~mentions:[ agent_mention ]
         {
           state with
           Mini.input = "[Image 1] @plan go";
           Mini.cursor = 19;
           Mini.attachments = [ chip ];
         })
  in
  (* live draft with its own parts, in shell mode *)
  let draft_chip = { chip with label = "[Image 2]"; stop = 9 } in
  let state =
    {
      state with
      Mini.input = "[Image 2] draft";
      Mini.cursor = 0;
      Mini.mode = Mini.Shell;
      Mini.attachments = [ draft_chip ];
      Mini.draft_mentions = [ agent_mention ];
    }
  in
  let recalled = up state in
  check "newest parts" (recalled.Mini.attachments = [ chip ]);
  let older = up recalled in
  check "shell recall text" (older.Mini.input = "ls -la");
  check "shell recall mode" (older.Mini.mode = Mini.Shell);
  check "shell recall no stale chip" (older.Mini.attachments = []);
  check "shell recall no stale mention" (older.Mini.draft_mentions = []);
  let newer = down older in
  check "down restores parts"
    (newer.Mini.input = "[Image 1] @plan go"
    && newer.Mini.attachments = [ chip ]
    && newer.Mini.draft_mentions = [ agent_mention ]
    && newer.Mini.mode = Mini.Normal);
  let stashed = down newer in
  check "stash text" (stashed.Mini.input = "[Image 2] draft");
  check "stash chip" (stashed.Mini.attachments = [ draft_chip ]);
  check "stash mention" (stashed.Mini.draft_mentions = [ agent_mention ]);
  check "stash shell" (stashed.Mini.mode = Mini.Shell);
  check "stash index cleared" (stashed.Mini.history_index = None)

(* loaded entry: messagePrompt file/agent/skill parts restore;
   an @file part rides as a chip with its mention label so the
   uri survives verbatim, a mentionless skill keeps empty text
   and survives a verbatim resubmit (dedup proves the key) *)
let () =
  let session = Session.create "ses_par489_loaded" in
  let mention start stop text =
    Message.Object
      [
        ("start", Message.Int start);
        ("end", Message.Int stop);
        ("text", Message.String text);
      ]
  in
  ignore
    (Session.add_message session
       (Message.user
          ~files:
            [
              Message.Object
                [
                  ("uri", Message.String "data:image/png;base64,AAAA");
                  ("name", Message.String "clipboard");
                  ("mention", mention 0 9 "[Image 1]");
                ];
              Message.Object
                [
                  ("uri", Message.String "file:///proj/src/a.ml");
                  ("name", Message.String "src/a.ml");
                  ("mention", mention 19 28 "@src/a.ml");
                ];
            ]
          ~agents:
            [
              Message.Object
                [
                  ("name", Message.String "plan");
                  ("mention", mention 10 15 "@plan");
                ];
            ]
          ~skills:[ Message.Object [ ("id", Message.String "review") ] ]
          "[Image 1] @plan go @src/a.ml"));
  let state = Mini.create session in
  check "loaded history"
    (state.Mini.history = [ "[Image 1] @plan go @src/a.ml" ]);
  let recalled = up state in
  check "loaded chips"
    (List.map
       (fun (c : Tui_input.file_chip) -> (c.label, c.uri))
       recalled.Mini.attachments
    = [
        ("[Image 1]", "data:image/png;base64,AAAA");
        ("@src/a.ml", "file:///proj/src/a.ml");
      ]);
  check "loaded mentions"
    (List.map
       (fun (m : Tui_input.mention) -> (m.kind, m.name, m.text))
       recalled.Mini.draft_mentions
    = [
        (Tui_input.Agent, "plan", "@plan");
        (Tui_input.Skill, "review", "");
      ]);
  let resubmitted = fst (Mini.step recalled Mini.Enter) in
  check "loaded resubmit dedups" (List.length resubmitted.Mini.history = 1)

(* live layer: mentions sync in before the step and are
   adopted after, so the footer draft parts follow recall *)
let () =
  let session = Session.create "ses_par489_live" in
  let live = Mini_live.create session in
  let mini =
    fst
      (Mini.submit ~mentions:[ agent_mention ]
         {
           live.Mini_live.mini with
           Mini.input = "[Image 1] @plan go";
           Mini.cursor = 19;
           Mini.attachments = [ chip ];
         })
  in
  let live =
    {
      live with
      Mini_live.mini =
        { mini with Mini.input = "draft"; Mini.cursor = 0 };
      mentions = [];
    }
  in
  let live, _ = Mini_live.step_key live Mini.Up in
  check "live recall mentions" (live.Mini_live.mentions = [ agent_mention ]);
  check "live recall chip" (live.Mini_live.mini.Mini.attachments = [ chip ]);
  let live, _ = Mini_live.step_key live Mini.End in
  let live, _ = Mini_live.step_key live Mini.Down in
  check "live stash mentions" (live.Mini_live.mentions = []);
  check "live stash text" (live.Mini_live.mini.Mini.input = "draft")

let () = print_endline "test_par489 ok"
