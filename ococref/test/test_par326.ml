(* par326: composer/home/prompt scan vs opencode v2.6.6
   (component/prompt/autocomplete.tsx select/insertPart/
   expandDirectory, component/prompt/index.tsx submitInner):
   - selecting an already-attached skill hides the popup first
     and insertPart returns without a text change, so it stays
     closed until the text changes (not reopened, selection kept)
   - Tab expanding a directory to the text already typed resets
     the selection (expandDirectory setStore selected 0), the
     pre-select selection is not restored by the recheck
   - insertPart dedups file parts by URI across the files list:
     a mentionless attachment for the same file stays the only
     part and stays mentionless; a mentioned chip moves; a
     same-named file under another reference root is its own part
   - submitInner reads kept attachments before the delivery
     branch, so the unreadable warning fires for queue and
     shell submissions too, but not for an argument slash or an
     exit word, which return earlier *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par326: " ^ name)

let opt ?(is_directory = false) ?server_path ~kind ~display value =
  Tui_input.completion_option ?server_path ~is_directory ~kind ~display
    value

let chip ?name ?path ?(label = "") uri : Tui_input.file_chip =
  {
    uri;
    name;
    description = None;
    path;
    server = None;
    label;
    start = 0;
    stop = String.length label;
  }

let make_state () =
  let session = Session.create_new ~title:"Par326" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:36 tui

let with_input state text mode files =
  {
    state with
    Tui_app.input =
      {
        state.Tui_app.input with
        Tui_input.text;
        cursor = String.length text;
        mode;
        files;
        history = [];
      };
  }

let unreadable =
  chip ~name:"gone.png" ~path:"/nonexistent-par326/gone.png"
    ~label:"[Image 1]" "file:///nonexistent-par326/gone.png"

let warning =
  Some "Could not read gone.png again, so the prompt was sent without it"

let () =
  (* --- already-attached skill select closes the popup --- *)
  let candidates =
    {
      Tui_input.no_candidates with
      skills =
        [
          opt ~kind:Tui_input.OSkill ~display:"@alpha" "alpha";
          opt ~kind:Tui_input.OSkill ~display:"@beta" "beta";
        ];
    }
  in
  let s = Tui_input.of_text "@" in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s = Tui_input.autocomplete_move s 1 in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "skill attached" (List.length s.mentions = 1);
  let s = { s with Tui_input.text = "@"; cursor = 1 } in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s = Tui_input.autocomplete_move s 1 in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "attached skill select inserts nothing"
    (s.text = "@" && List.length s.mentions = 1);
  check "attached skill select closes popup" (s.autocomplete = None);
  (* typing changes the text, so completion reopens *)
  let s, _ =
    Tui_input.step_with_candidates s candidates (Tui_input.Char "a")
  in
  check "typing after skill close reopens" (s.autocomplete <> None);

  (* --- Tab expand to the same text resets selection --- *)
  let dir_opt =
    opt ~kind:Tui_input.OFile ~is_directory:true ~display:"src/" "src/"
  in
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [ dir_opt; opt ~kind:Tui_input.OFile ~display:"src/a.ml" "src/a.ml" ];
    }
  in
  let s = Tui_input.of_text "@src/" in
  let s =
    {
      s with
      Tui_input.autocomplete =
        Some
          {
            Tui_input.mode = Tui_input.Reference;
            index = 0;
            query = "src/";
            options =
              [
                opt ~kind:Tui_input.OFile ~display:"src/a.ml" "src/a.ml";
                dir_opt;
              ];
            selected = 1;
            failed = false;
            confirming = None;
          };
    }
  in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Tab in
  check "expand same directory keeps text" (s.text = "@src/");
  check "expand same directory resets selection"
    (match s.autocomplete with
     | Some ac -> ac.selected = 0
     | None -> false);

  (* --- mentionless file attachment dedups the mention --- *)
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [ opt ~kind:Tui_input.OFile ~display:"lib/a.ml" "lib/a.ml" ];
    }
  in
  let s = Tui_input.of_text "@lib/a" in
  let s =
    {
      s with
      Tui_input.files =
        [ chip ~name:"lib/a.ml" "file:///proj/lib/a.ml" ];
    }
  in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "mentionless dedup inserts text" (s.text = "@lib/a.ml ");
  check "mentionless dedup adds no mention" (s.mentions = []);
  check "mentionless dedup keeps one file part"
    (List.length s.files = 1 && (List.hd s.files).label = "");

  (* a mentioned chip for the same file moves, no second part *)
  let s = Tui_input.of_text "@lib/a.ml y @lib/a" in
  let s =
    {
      s with
      Tui_input.files =
        [
          chip ~name:"lib/a.ml" ~label:"@lib/a.ml"
            "file:///proj/lib/a.ml";
        ];
    }
  in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "mentioned chip dedup adds no mention" (s.mentions = []);
  check "mentioned chip moves to the new range"
    (List.length s.files = 1
     && (List.hd s.files).start = 12
     && (List.hd s.files).stop = 21);

  (* reference alias: same root dedups, another root does not *)
  let candidates =
    {
      Tui_input.no_candidates with
      references =
        [
          opt ~kind:Tui_input.OReference ~is_directory:true
            ~server_path:"/refs/docs" ~display:"@docs" "docs";
        ];
    }
  in
  let s = Tui_input.of_text "@do" in
  let s =
    {
      s with
      Tui_input.files = [ chip ~name:"docs" "file:///refs/docs" ];
    }
  in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "reference mentionless dedup"
    (s.mentions = [] && List.length s.files = 1);
  let s = Tui_input.of_text "@do" in
  let s =
    {
      s with
      Tui_input.files = [ chip ~name:"docs" "file:///other/docs" ];
    }
  in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "same name under another root is its own part"
    (List.length s.mentions = 1 && List.length s.files = 1);

  (* --- unreadable kept attachment warns on every delivery --- *)
  let state = make_state () in
  let state = with_input state "later" Tui_input.Normal [ unreadable ] in
  let state, _action = Tui_app.dispatch_command state "prompt.queue" in
  check "queue unreadable warns" (state.Tui_app.toast = warning);
  let state = make_state () in
  let state = with_input state "ls -la" Tui_input.Shell [ unreadable ] in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "shell still runs" (action = Tui_app.Shell_command "ls -la");
  check "shell unreadable warns" (state.Tui_app.toast = warning);
  let state = make_state () in
  let state = with_input state "hello" Tui_input.Normal [ unreadable ] in
  let state, _action = Tui_app.step_input state Tui_input.Enter in
  check "steer unreadable warns" (state.Tui_app.toast = warning);
  (* argument slash and exit word return before the kept read *)
  let state = make_state () in
  let state = with_input state "/cd /tmp" Tui_input.Normal [ unreadable ] in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "argument slash runs" (action = Tui_app.Cd_directory "/tmp");
  check "argument slash does not warn" (state.Tui_app.toast = None);
  let state = make_state () in
  let state = with_input state "exit" Tui_input.Normal [ unreadable ] in
  let state, action = Tui_app.step_input state Tui_input.Enter in
  check "exit word exits" (action = Tui_app.Exit);
  check "exit word does not warn" (state.Tui_app.toast = None);
  print_endline "par326 ok"
