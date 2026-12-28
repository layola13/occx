(* par466: composer/home rescan vs opencode v2.6.6
   (component/prompt/index.tsx restoreExtmarksFromPrompt +
   syncExtmarksWithPromptParts, prompt/attachment.ts
   preserveMentionlessPromptAttachments; cli-rs
   prompt/autocomplete/parts.rs restore/sync).

   Gap fixed: par310 kept every mentionless part through
   composer edits. In the original only files get that
   treatment. restoreExtmarksFromPrompt marks a part only when
   its mention text is non-empty, and onContentChange
   syncExtmarksWithPromptParts rebuilds the agents, skills and
   pasted lists from extmarks alone (files alone go through
   preserveMentionlessPromptAttachments). So a mentionless or
   empty-text agent/skill -- and an empty-label pasted part --
   restored from history, the stash or a projected prompt is
   sent as-is on an unedited submit, but drops on the first
   content edit wherever it lands, and undoing that edit does
   not bring it back (undo fires onContentChange too). ococ
   kept all of them through edits and undo, resubmitting an
   agent/skill the user had edited away from. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par466: " ^ name)

let mention kind name text start stop : Tui_input.mention =
  { kind; name; start; stop; text; path = None }

let loaded () =
  let input = Tui_input.of_text "@planner [Pasted ~3 lines] hello" in
  {
    input with
    Tui_input.mentions =
      [
        mention Agent "reviewer" "" 0 0;
        mention Skill "deploy" "" 0 0;
        mention Agent "planner" "@planner" 0 8;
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
    pasted =
      [
        { Tui_input.text = "folded"; label = ""; start = 0; stop = 0 };
        {
          Tui_input.text = "kept\ntext\nhere";
          label = "[Pasted ~3 lines]";
          start = 9;
          stop = 26;
        };
      ];
  }

let names input =
  List.map (fun (m : Tui_input.mention) -> m.name) input.Tui_input.mentions

let () =
  (* unedited: everything restored is still there to submit *)
  let input = loaded () in
  check "mentionless agent/skill present before any edit"
    (names input = [ "reviewer"; "deploy"; "planner" ]);
  (* a cursor move is not a content change: no sync runs *)
  let input, _ = Tui_input.step input Tui_input.Left in
  check "cursor move keeps mentionless parts"
    (names input = [ "reviewer"; "deploy"; "planner" ]
    && List.length input.pasted = 2);
  (* a no-op delete changes no content either *)
  let input = Tui_input.delete_range input 3 3 in
  check "empty delete keeps mentionless parts"
    (names input = [ "reviewer"; "deploy"; "planner" ]);

  (* the first content edit, far from every placeholder range,
     drops the mentionless agent/skill and the empty-label
     pasted part; the mentioned agent and the mentionless file
     stay (the file by preserveMentionlessPromptAttachments) *)
  let edited = Tui_input.insert_text (loaded ()) "!" in
  check "edit drops mentionless agent and skill"
    (names edited = [ "planner" ]);
  check "edit keeps mentionless file" (List.length edited.files = 1);
  check "edit drops empty-label pasted, keeps labelled"
    (match edited.pasted with
     | [ p ] -> p.label = "[Pasted ~3 lines]"
     | _ -> false);

  (* deleting everything is the same sync *)
  let edited = Tui_input.delete_range (loaded ()) 0 32 in
  check "delete-all drops mentionless agent and skill"
    (edited.mentions = []);
  check "delete-all keeps mentionless file"
    (List.length edited.files = 1);

  (* undoing the edit restores the text, not the dropped parts:
     undo fires onContentChange and the sync rebuilds from
     extmarks again *)
  let edited = Tui_input.insert_text (loaded ()) "!" in
  let undone, _ = Tui_input.step edited Tui_input.Undo in
  check "undo restores text"
    (undone.text = "@planner [Pasted ~3 lines] hello");
  check "undo does not resurrect mentionless agent/skill"
    (names undone = [ "planner" ]);
  check "undo keeps mentionless file" (List.length undone.files = 1);
  let redone, _ = Tui_input.step undone Tui_input.Redo in
  check "redo keeps them dropped" (names redone = [ "planner" ]);

  (* history load still keeps them (parsePromptInfo as written);
     only the edit drops them, so an unedited recall resubmits
     the agent/skill mentionless *)
  let line =
    "{\"text\":\"hi\",\"files\":[],\"agents\":[{\"name\":\"reviewer\"}],\
     \"skills\":[{\"id\":\"deploy\",\"mention\":{\"start\":0,\"end\":0,\
     \"text\":\"\"}}],\"pasted\":[],\"mode\":\"normal\"}\n"
  in
  (match Prompt_attach.parse_history line with
   | [ entry ] ->
       check "history load keeps mentionless agent/skill"
         (List.length entry.mentions = 2);
       let input =
         {
           (Tui_input.of_text entry.text) with
           Tui_input.mentions = entry.mentions;
         }
       in
       let edited = Tui_input.insert_text input "!" in
       check "first edit after recall drops them"
         (edited.mentions = [])
   | _ -> check "history line parses" false);

  print_endline "par466 ok"
