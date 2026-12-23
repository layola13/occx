(* par477: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: mini/prompt.shared.ts promptSame +
   pushPromptHistory, cli-rs mini prompt/{history,parts}.rs
   History::push + RunPrompt::same/has_content, mini
   footer.prompt.tsx push(next); sidebar/{context,limit,mcp,
   todo,footer}.tsx, routes/session/{sidebar,form}.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts, util/{diff,
   form,session,todo,usage-limits}.ts, mini/{form.shared,
   footer.width,variant.shared,verbosity,permission.shared,
   session.shared,catalog.shared,scrollback.shared}.ts
   rescanned without a further provable gap).

   Gap fixed (mini prompt history push, the par465 leftover):
   pushPromptHistory dedups an adjacent repeat only under
   promptSame -- mode (shell vs normal) + text + the whole
   part list + command -- and a blank prompt with a file part
   still has content. ococ's push_history compared text only,
   so submitting "ls" normally and then in shell mode (or the
   same text once plain and once with an attachment chip or
   an agent mention) collapsed into one history entry. Each
   ring entry now keeps its promptSame key (shell flag + the
   normalized parts, the same key the session load dedups
   with) beside the text; the ring still restores text only,
   so a recalled part does not restore its chip (still open).
   A selected-command identity is not tracked: mini submit
   here carries no command field, so two picks of one text
   under different server commands still collapse. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par477: " ^ name)

let fresh id = Mini.create (Session.create id)

let submit state input =
  fst (Mini.submit { state with Mini.input = input; Mini.cursor = String.length input })

let submit_shell state input =
  fst
    (Mini.submit
       { state with Mini.input = input; Mini.cursor = String.length input; Mini.mode = Mini.Shell })

(* shell vs normal: same text, distinct entries; an exact
   adjacent repeat still collapses and only resets browsing *)
let () =
  let state = submit (fresh "ses_par477_shell") "ls" in
  check "normal pushed" (state.Mini.history = [ "ls" ]);
  let state = submit_shell state "ls" in
  check "shell twin kept" (state.Mini.history = [ "ls"; "ls" ]);
  let state = { state with Mini.history_index = Some 0; Mini.history_draft = "d" } in
  let state = submit_shell state "ls" in
  check "shell repeat collapses" (state.Mini.history = [ "ls"; "ls" ]);
  check "repeat resets browse"
    (state.Mini.history_index = None && state.Mini.history_draft = "");
  let state = submit state "ls" in
  check "normal again is new" (state.Mini.history = [ "ls"; "ls"; "ls" ]);
  let state = submit state "ls" in
  check "normal repeat collapses"
    (state.Mini.history = [ "ls"; "ls"; "ls" ])

(* attachment chip: same text plain vs with a file part *)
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

let submit_chip state =
  fst
    (Mini.submit
       {
         state with
         Mini.input = "[Image 1] look";
         Mini.cursor = 14;
         Mini.attachments = [ chip ];
       })

let () =
  let state = submit (fresh "ses_par477_chip") "[Image 1] look" in
  let state = submit_chip state in
  check "chip twin kept"
    (state.Mini.history = [ "[Image 1] look"; "[Image 1] look" ]);
  let state = submit_chip state in
  check "chip repeat collapses" (List.length state.Mini.history = 2);
  let state = submit state "[Image 1] look" in
  check "plain again is new" (List.length state.Mini.history = 3)

(* agent mention part rides in the key *)
let () =
  let mention : Tui_input.mention =
    {
      kind = Tui_input.Agent;
      name = "plan";
      start = 0;
      stop = 5;
      text = "@plan";
      path = None;
    }
  in
  let state = submit (fresh "ses_par477_agent") "@plan go" in
  let state =
    fst
      (Mini.submit ~mentions:[ mention ]
         { state with Mini.input = "@plan go"; Mini.cursor = 8 })
  in
  check "agent twin kept" (state.Mini.history = [ "@plan go"; "@plan go" ]);
  let state =
    fst
      (Mini.submit ~mentions:[ mention ]
         { state with Mini.input = "@plan go"; Mini.cursor = 8 })
  in
  check "agent repeat collapses" (List.length state.Mini.history = 2)

(* loaded ring: resubmitting the last loaded prompt verbatim
   dedups against its loaded key; the same text with a chip
   the loaded prompt did not carry does not *)
let () =
  let session = Session.create "ses_par477_loaded" in
  Session.add_user session "[Image 1] look";
  let state = Mini.create session in
  check "loaded once" (state.Mini.history = [ "[Image 1] look" ]);
  let state = submit state "[Image 1] look" in
  check "loaded repeat collapses" (List.length state.Mini.history = 1);
  let state = submit_chip state in
  check "loaded chip twin kept" (List.length state.Mini.history = 2)

(* push_history content gate: blank text with a file part has
   content; blank without leaves index and draft untouched *)
let () =
  let state = fresh "ses_par477_blank" in
  let state = { state with Mini.history_index = Some 0; Mini.history_draft = "d" } in
  let pushed = Mini.push_history state "  " in
  check "blank no file untouched"
    (pushed.Mini.history = []
    && pushed.Mini.history_index = Some 0
    && pushed.Mini.history_draft = "d");
  let pushed = Mini.push_history ~has_file:true state "" in
  check "blank with file pushed" (pushed.Mini.history = [ "" ])

(* rescanned invariants (sidebar/diff/form): MCP collapsed
   suffix shows at <=2 servers while rows stay, todo suffix
   needs >2; diff tree move clamps and an unknown current
   starts at the first file; form rows/selected/custom. *)
let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~mcp_open:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
        ]
      ()
  in
  let lines = Tui_sidebar.mcp_section ~width:42 sidebar in
  check "mcp suffix at two" (List.length lines = 3);
  check "mcp suffix text"
    (let header = List.hd lines in
     let rec find i =
       i + 16 <= String.length header
       && (String.sub header i 16 = "(1 active, 1 err" || find (i + 1))
     in
     find 0);
  check "diff move unknown current"
    (Tui_feature.move_patch_file_index [ 3; 5; 9 ] (Some 7) 1 = Some 3);
  check "diff move clamps"
    (Tui_feature.move_patch_file_index [ 3; 5; 9 ] (Some 9) 1 = Some 9
    && Tui_feature.move_patch_file_index [ 3; 5; 9 ] (Some 3) (-1) = Some 3);
  let field =
    Mini_service.form_field ~key:"pick" ~custom:true
      ~options:
        [ { Mini_service.value = "a"; label = "A"; description = None } ]
      Mini_service.F_string
  in
  check "form selected custom row"
    (Mini_service.form_selected (Some field) (Some (Mini_service.Str "zzz"))
    = 1);
  check "form selected known row"
    (Mini_service.form_selected (Some field) (Some (Mini_service.Str "a"))
    = 0)
