(* par267: composer/editor input deep scan vs opencode v2.6.6
   (prompt/{editor,history,paste,shell,attach,submit,external_editor}.rs,
   prompt/autocomplete/{mod,parts,cd,reference}.rs,
   ui prompt_input/{parse,editor,paste}.rs):
   - Unicode whitespace for triggers, popup hide, /cd
     separator, submit/exit trim, paste trim, description
     collapse. (par274: the set is JS /\s/ per the TSX
     original, not Rust White_Space; clear retention is
     trimmed JS .length in UTF-16 units.)
   - C1 paste sequences strip like their ESC forms.
   - select()/complete() recheck completion on the new text
     (/cd opens directory completion, mention before a space
     reopens, attached skill select closes); undo/redo refresh;
     same-search refresh keeps the selection.
   - up/down goal columns measure grapheme widths as rendered.
   - external editor: split(" ") keeps empty args, signal names,
     child cwd, owner-only create-new temp file, mentions and
     attachment chips realign longer-first/nearest, gone drops.
   - file mention dedup is by name+server path (URI), not name. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par267: " ^ name)

let nbsp = "\194\160" (* U+00A0 *)
let ideo = "\227\128\128" (* U+3000 *)
let emoji = "\240\159\152\128" (* U+1F600 *)

let opt ?description ?(is_directory = false) ?server_path ~kind ~display value =
  Tui_input.completion_option ?description ?server_path ~is_directory ~kind
    ~display value

let () =
  (* --- Unicode whitespace triggers --- *)
  check "mention after NBSP"
    (Tui_input.mention_trigger (nbsp ^ "@fi") 5 = Some 2);
  check "mention query NBSP hides"
    (Tui_input.mention_trigger ("@fi" ^ nbsp) 5 = None);
  check "mention after ideographic space"
    (Tui_input.mention_trigger (ideo ^ "@fi") 6 = Some 3);
  check "slash after NBSP"
    (Tui_input.slash_trigger (nbsp ^ "/co") 5 = Some 2);
  check "slash query ideographic hides"
    (Tui_input.slash_trigger ("/co" ^ ideo) 6 = None);
  check "trim unicode"
    (Tui_input.trim_unicode (nbsp ^ " exit " ^ ideo) = "exit");
  check "collapse whitespace"
    (Tui_input.collapse_whitespace
       ("  a" ^ nbsp ^ nbsp ^ "b" ^ ideo ^ "c  ")
     = "a b c");
  check "lowercase unicode"
    (Tui_input.lowercase_unicode "\195\132PFEL" = "\195\164pfel");
  check "directory matches unicode case"
    (Tui_input.directory_matches "\195\164pfel" "\195\132");
  (* /cd separator is one Unicode whitespace char *)
  check "cd ideographic separator"
    (Tui_input.directory_argument_index ("/cd" ^ ideo ^ "foo") 9 = Some 6);
  check "cd tab separator"
    (Tui_input.directory_argument_index "/cd\tfoo" 7 = Some 4);
  (* visible popup hides on Unicode whitespace in the span *)
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [ opt ~kind:Tui_input.OFile ~display:"file.ml" "file.ml" ];
    }
  in
  let s = Tui_input.of_text "@fi" in
  let s = Tui_input.refresh_autocomplete s candidates in
  check "popup open" (s.autocomplete <> None);
  let s, _ =
    Tui_input.step_with_candidates s candidates (Tui_input.Char nbsp)
  in
  check "popup hides on NBSP" (s.autocomplete = None);
  (* --- submit / clear trim + retention --- *)
  let s = Tui_input.of_text (nbsp ^ "exit" ^ ideo) in
  let _, action = Tui_input.step s Tui_input.Enter in
  check "exit word unicode trim" (action = Tui_input.Exit);
  let s = Tui_input.of_text ideo in
  let _, action = Tui_input.step s Tui_input.Enter in
  check "unicode-space-only submit is empty" (action = Tui_input.Continue);
  (* 10 astral chars = 20 UTF-16 units (JS .length): retained *)
  let s =
    Tui_input.of_text (String.concat "" (List.init 10 (fun _ -> emoji)))
  in
  let s = Tui_input.clear_prompt s in
  check "clear retention counts UTF-16 units"
    (List.length s.history = 1);
  let s = Tui_input.of_text (String.make 20 'x') in
  let s = Tui_input.clear_prompt s in
  check "clear retention 20 chars" (List.length s.history = 1);
  (* --- paste: Unicode trim + C1 strip --- *)
  let s = Tui_input.create () in
  let s = Tui_input.paste s (nbsp ^ "a\nb\nc" ^ nbsp) in
  check "paste fold after unicode trim"
    (s.text = "[Pasted ~3 lines] "
     && (List.hd s.pasted).text = "a\nb\nc");
  let csi = "\194\155" (* U+009B *) in
  let osc = "\194\157" (* U+009D *) in
  let st = "\194\156" (* U+009C *) in
  let s = Tui_input.paste (Tui_input.create ()) (csi ^ "31mred" ^ csi ^ "0m") in
  check "paste C1 CSI stripped" (s.text = "red");
  let s =
    Tui_input.paste (Tui_input.create ())
      (osc ^ "8;;http://x" ^ st ^ "link" ^ osc ^ "8;;" ^ st)
  in
  check "paste C1 OSC stripped" (s.text = "link");
  (* --- select rechecks completion --- *)
  let commands =
    [
      {
        (opt ~kind:Tui_input.OCommand ~display:"/cd" "cd") with
        Tui_input.takes_arguments = true;
      };
      opt ~kind:Tui_input.OCommand ~display:"/help" "help";
    ]
  in
  let candidates =
    {
      Tui_input.no_candidates with
      commands;
      directory_root = "/tmp";
    }
  in
  let s = Tui_input.of_text "/cd" in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, action = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "cd select inserts slash" (s.text = "/cd " && action = Tui_input.Continue);
  check "cd select opens directory completion"
    (match s.autocomplete with
     | Some ac -> ac.mode = Tui_input.Directory && ac.query = ""
     | None -> false);
  (* mention picked before a following space reopens its list *)
  let candidates =
    {
      Tui_input.no_candidates with
      files = [ opt ~kind:Tui_input.OFile ~display:"file.ml" "file.ml" ];
    }
  in
  let s = Tui_input.of_text "x @fi y" in
  let s = { s with Tui_input.cursor = 5 } in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "mention select text" (s.text = "x @file.ml y");
  check "mention select reopens"
    (match s.autocomplete with
     | Some ac -> ac.mode = Tui_input.Reference && ac.query = "file.ml"
     | None -> false);
  (* already-attached skill: select() hides first and insertPart
     returns without a text change, so the popup stays closed
     (par326, v2.6.6 autocomplete.tsx select/insertPart) *)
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
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "skill attached" (List.length s.mentions = 1);
  let s = { s with Tui_input.text = "@"; cursor = 1 } in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "attached skill select closes popup"
    (s.text = "@" && s.autocomplete = None
     && List.length s.mentions = 1);
  (* same-search refresh keeps selection (delete after cursor) *)
  let s = Tui_input.of_text "@x" in
  let s = { s with Tui_input.cursor = 1 } in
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
  let s = Tui_input.refresh_autocomplete s candidates in
  let s = Tui_input.autocomplete_move s 1 in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Delete in
  check "same-search refresh keeps selection"
    (match s.autocomplete with
     | Some ac -> ac.selected = 1 && ac.query = ""
     | None -> false);
  (* undo refreshes completion *)
  let s = Tui_input.create () in
  let s, _ =
    Tui_input.step_with_candidates s candidates (Tui_input.Char "@")
  in
  let s, _ =
    Tui_input.step_with_candidates s candidates (Tui_input.Char "a")
  in
  check "popup while typing" (s.autocomplete <> None);
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Undo in
  check "undo keeps popup on restored text"
    (s.text = "@" && s.autocomplete <> None);
  (* --- grapheme goal columns --- *)
  (* combining acute: e + U+0301 is one cell, as rendered *)
  let combining = "e\204\129" in
  let s = Tui_input.of_text (combining ^ "x\nabcd") in
  let s = { s with Tui_input.cursor = 3 } in
  let s, _ = Tui_input.step s Tui_input.Down in
  check "down goal col combining" (s.cursor = 6);
  let s, _ = Tui_input.step s Tui_input.Up in
  check "up goal col combining" (s.cursor = 3);
  (* ZWJ family emoji is two cells *)
  let family =
    "\240\159\145\168\226\128\141\240\159\145\169\226\128\141\240\159\145\167"
  in
  let s = Tui_input.of_text (family ^ "x\nabcd") in
  let s = { s with Tui_input.cursor = String.length family } in
  let s, _ = Tui_input.step s Tui_input.Down in
  check "down goal col ZWJ" (s.cursor = String.length family + 4);
  (* --- mention dedup identity --- *)
  let candidates =
    {
      Tui_input.no_candidates with
      files =
        [
          opt ~kind:Tui_input.OFile ~display:"a.ml" "a.ml";
          opt ~kind:Tui_input.OReference ~display:"a.ml"
            ~server_path:"/ref/a.ml" "a.ml";
        ];
    }
  in
  let s = Tui_input.of_text "@a" in
  let s = Tui_input.refresh_autocomplete s candidates in
  let s, _ = Tui_input.step_with_candidates s candidates Tui_input.Enter in
  check "project file attached" (List.length s.mentions = 1);
  (* pick the reference copy of the same name: its own part *)
  let s = Tui_input.of_text "@a @a.ml" in
  let s =
    {
      s with
      Tui_input.cursor = 2;
      mentions =
        [
          {
            Tui_input.kind = Tui_input.File;
            name = "a.ml";
            start = 3;
            stop = 8;
            text = "@a.ml";
            path = None;
          };
        ];
      autocomplete =
        Some
          {
            Tui_input.mode = Tui_input.Reference;
            index = 0;
            query = "a";
            options =
              [
                opt ~kind:Tui_input.OReference ~display:"a.ml"
                  ~server_path:"/ref/a.ml" "a.ml";
              ];
            selected = 0;
            failed = false;
            confirming = None;
          };
    }
  in
  let s, _ = Tui_input.autocomplete_select s in
  check "same name other root is own part" (List.length s.mentions = 2);
  (* --- external editor realign --- *)
  let mention name start =
    {
      Tui_input.kind = Tui_input.File;
      name;
      start;
      stop = start + String.length name + 1;
      text = "@" ^ name;
      path = None;
    }
  in
  let s = Tui_input.of_text "@x @x.ts                @x" in
  let s =
    {
      s with
      Tui_input.mentions = [ mention "x" 0; mention "x" 20; mention "x.ts" 3 ];
    }
  in
  let s =
    Tui_input.apply_editor_result s (Some "@x @x.ts                @x")
  in
  check "realign nearest, longer first"
    (List.map (fun (m : Tui_input.mention) -> m.start) s.mentions
     = [ 0; 24; 3 ]);
  (* attachment chip follows its label, drops when gone *)
  let s = Tui_input.of_text "[Image 1] hi @a.ml" in
  let s =
    {
      s with
      Tui_input.files =
        [
          {
            Tui_input.uri = "data:image/png;base64,x";
            name = Some "clipboard";
            description = None;
            path = None;
            server = None;
            label = "[Image 1]";
            start = 0;
            stop = 9;
          };
        ];
      mentions = [ mention "a.ml" 13 ];
    }
  in
  let s2 = Tui_input.apply_editor_result s (Some "hi @a.ml [Image 1]") in
  check "chip realigns"
    (match s2.files with
     | [ f ] -> f.start = 9 && f.stop = 18
     | _ -> false);
  let s2 = Tui_input.apply_editor_result s (Some "hi there") in
  check "gone chip and mention drop" (s2.files = [] && s2.mentions = []);
  (* --- external editor process --- *)
  let dir = Filename.temp_file "par267" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let script = Filename.concat dir "editor.sh" in
  let oc = open_out script in
  output_string oc
    "#!/bin/sh\nfor last; do :; done\nprintf '%s|%s|%s|[%s]' \"$PWD\" \"$(stat -c %a \"$last\")\" \"$#\" \"$1\" > \"$last\"\n";
  close_out oc;
  Unix.chmod script 0o755;
  Unix.putenv "VISUAL" (script ^ "  arg");
  Unix.putenv "EDITOR" "";
  (match Tui_input.open_editor ~cwd:dir "draft" with
   | Ok (Some content) ->
       (* split(" ") keeps the empty arg ($#=3, $1 empty);
          cwd is the project dir; temp file is 0600 *)
       check "editor cwd/mode/empty-arg" (content = dir ^ "|600|3|[]")
   | _ -> check "editor ran" false);
  Unix.putenv "VISUAL" "kill -TERM $$";
  (* a shell builtin name is not an editor; use a script instead *)
  let killer = Filename.concat dir "killer.sh" in
  let oc = open_out killer in
  output_string oc "#!/bin/sh\nkill -TERM $$\n";
  close_out oc;
  Unix.chmod killer 0o755;
  Unix.putenv "VISUAL" killer;
  (match Tui_input.open_editor "draft" with
   | Error message ->
       check "editor signal name"
         (message = "Editor exited with signal SIGTERM")
   | _ -> check "editor signal error" false);
  print_endline "test_par267 ok"
