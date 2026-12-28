(* par550: composer/home rescan vs opencode v2.6.6 (source read
   as text only, never compiled or run: routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}.tsx/ts, prompt/{attachment,
   codec,content,display,directory-completion,
   directory-recents,frecency,history,mention,parse,part,
   reference-completion,restore,stash,traits}.ts/tsx,
   feature-plugins/{home,prompt}/footer.tsx,
   routes/session/composer/{index,tabs}.tsx/ts).

   Gap fixed: the prompt footer move progress always painted
   "..." after "Creating worktree/session". prompt/move.tsx
   creatingDots starts at 3 and cycles (dots % 3) + 1 on a
   1000ms interval while creating (reset to 3 when creating
   stops), and component/prompt/index.tsx renders
   ".".repeat(creatingDots) muted after the progress text, so
   the dots cycle 3,1,2,3 over the creation. The state now
   records when creating started and the footer derives the
   dot count from the elapsed seconds. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par550: " ^ name)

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

(* --- move progress dots (prompt/move.tsx creatingDots) --- *)

let () =
  let dots elapsed =
    Tui_app.move_progress_dots ~now:(1000. +. elapsed) (Some 1000.)
  in
  check "dots first second" (dots 0. = "...");
  check "dots still first" (dots 0.9 = "...");
  check "dots second" (dots 1. = ".");
  check "dots third" (dots 2.5 = "..");
  check "dots cycle" (dots 3. = "...");
  check "dots cycle again" (dots 4. = "." && dots 5. = ".." && dots 6. = "...");
  check "dots no start" (Tui_app.move_progress_dots ~now:1000. None = "...");
  check "dots clock skew" (dots (-5.) = "...");
  (* the pure cycle agrees with Worktree.creating_dots_next *)
  check "dots next agrees"
    (Worktree.creating_dots_next 3 = 1
    && Worktree.creating_dots_next 1 = 2
    && Worktree.creating_dots_next 2 = 3)

let () =
  let home = Session.create_new () in
  let state = state_of home in
  let now = Unix.gettimeofday () in
  let with_progress since =
    {
      state with
      Tui_app.move_progress = Some Worktree.move_progress_creating_worktree;
      move_progress_since = Some since;
    }
  in
  check "footer dots 3"
    (contains "Creating worktree..." (lines (with_progress now)));
  let one = lines (with_progress (now -. 1.5)) in
  check "footer dots 1" (contains "Creating worktree." one);
  check "footer dots 1 not 2" (not (contains "Creating worktree.." one));
  let two = lines (with_progress (now -. 2.5)) in
  check "footer dots 2" (contains "Creating worktree.." two);
  check "footer dots 2 not 3" (not (contains "Creating worktree..." two))

(* A staged home submit starts creating: progress and its start
   are recorded together, so the first painted frame shows 3. *)
let () =
  let home = Session.create_new () in
  let state = state_of home in
  let state =
    {
      state with
      Tui_app.move_destination = Some (Worktree.New "feat");
      input =
        {
          state.Tui_app.input with
          Tui_input.text = "hello";
          cursor = 5;
          autocomplete = None;
        };
    }
  in
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  check "staged submit"
    (match action with Tui_app.Workspace_staged_submit _ -> true | _ -> false);
  check "staged progress"
    (state.Tui_app.move_progress
    = Some Worktree.move_progress_creating_worktree);
  check "staged progress start" (state.Tui_app.move_progress_since <> None);
  check "staged footer dots" (contains "Creating worktree..." (lines state));
  (* failure restore clears progress and its start (finishSubmit) *)
  let staged =
    match action with
    | Tui_app.Workspace_staged_submit staged -> staged
    | _ -> failwith "par550: not staged"
  in
  let failed = Tui_app.fail_staged_submit state staged "disk full" in
  check "fail clears progress" (failed.Tui_app.move_progress = None);
  check "fail clears start" (failed.Tui_app.move_progress_since = None)

(* --- pins: placeholders only on home (routes/home.tsx passes
   placeholders; routes/session/index.tsx Prompt has none, so
   placeholderText is undefined there) --- *)

let () =
  let home = Session.create_new () in
  check "home placeholder" (contains "Ask anything" (lines (state_of home)));
  let session = Session.create_new () in
  Session.add_user session "hi";
  check "session no placeholder"
    (not (contains "Ask anything" (lines (state_of session))))

(* --- pins: paste folding (prompt/index.tsx pasteInputText:
   >= 3 lines or > 150 chars folds, label counts lines) --- *)

let () =
  let input = Tui_input.create () in
  let folded = Tui_input.paste input (String.make 151 'a') in
  check "paste 151 folds" (folded.Tui_input.text = "[Pasted ~1 lines] ");
  check "paste 151 chip" (List.length folded.Tui_input.pasted = 1);
  let inline = Tui_input.paste input (String.make 150 'a') in
  check "paste 150 inline" (inline.Tui_input.text = String.make 150 'a');
  let three = Tui_input.paste input "a\nb\nc" in
  check "paste 3 lines folds" (three.Tui_input.text = "[Pasted ~3 lines] ");
  let two = Tui_input.paste input "a\nb" in
  check "paste 2 lines inline" (two.Tui_input.text = "a\nb")

(* --- pins: clearPrompt retention (prompt/index.tsx: trimmed
   >= 20, pasted, files or agents retain; a skill-only mention
   does not) --- *)

let mention kind name =
  {
    Tui_input.kind;
    name;
    start = 0;
    stop = String.length name + 1;
    text = "@" ^ name;
    path = None;
  }

let () =
  let base = Tui_input.create () in
  let skill =
    {
      base with
      Tui_input.text = "@review";
      cursor = 7;
      mentions = [ mention Tui_input.Skill "review" ];
    }
  in
  check "clear skill-only drops"
    ((Tui_input.clear_prompt skill).Tui_input.history = []);
  let agent =
    {
      base with
      Tui_input.text = "@explore";
      cursor = 8;
      mentions = [ mention Tui_input.Agent "explore" ];
    }
  in
  check "clear agent retains"
    (List.length (Tui_input.clear_prompt agent).Tui_input.history = 1);
  let short = { base with Tui_input.text = "short"; cursor = 5 } in
  check "clear short drops"
    ((Tui_input.clear_prompt short).Tui_input.history = [])

(* --- pins: autocomplete empty messages + directory recents
   (autocomplete.tsx emptyMessage; directory-completion.ts
   directoryRecentValue) --- *)

let () =
  check "empty command"
    (Tui_input.autocomplete_empty_message Tui_input.Command
    = "No matching commands");
  check "empty reference"
    (Tui_input.autocomplete_empty_message Tui_input.Reference
    = "No matching files, agents, or references");
  check "empty reference failed"
    (Tui_input.autocomplete_empty_message ~failed:true Tui_input.Reference
    = "Could not search files. Keep typing to try again.");
  check "empty directory failed"
    (Tui_input.autocomplete_empty_message ~failed:true Tui_input.Directory
    = "Could not search directories. Keep typing to try again.");
  check "recent home"
    (Tui_input.directory_recent_value ~home:"/home/u" "/home/u" = "~");
  check "recent under home"
    (Tui_input.directory_recent_value ~home:"/home/u" "/home/u/src"
    = "~/src");
  check "recent outside"
    (Tui_input.directory_recent_value ~home:"/home/u" "/home/u2"
    = "/home/u2");
  check "recent elsewhere"
    (Tui_input.directory_recent_value ~home:"/home/u" "/tmp/x" = "/tmp/x")

(* --- pins: footer hints (feature-plugins/prompt/footer.tsx:
   shell esc hint sheds words under width 44) --- *)

let () =
  check "shell hints narrow" (Tui.shell_footer_hints 43 = "esc shell");
  check "shell hints wide"
    (Tui.shell_footer_hints 44 = "esc exit shell mode")

(* Creating worktree -> Creating session keeps creating=true in
   move.tsx (only finishSubmit clears it), so the dots keep
   cycling from the original start instead of resetting to 3. *)
let () =
  let home = Session.create_new () in
  let state = state_of home in
  let now = Unix.gettimeofday () in
  let session_stage =
    {
      state with
      Tui_app.move_progress = Some Worktree.move_progress_creating_session;
      move_progress_since = Some (now -. 1.5);
    }
  in
  let ls = lines session_stage in
  check "creating session dots continue" (contains "Creating session." ls);
  check "creating session dots not reset"
    (not (contains "Creating session.." ls))
