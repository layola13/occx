(* par282: composer / autocomplete / @mention / attachments /
   paste rescan vs upstream v2.6.6 (text only: packages/tui TS
   component/prompt + prompt/*, packages/cli-rs tui prompt).

   Gaps fixed:
   - prompt/index.tsx onPaste: an empty bracketed paste (Windows
     Terminal image-only clipboard) dispatches prompt.paste
     instead of being dropped.
   - prompt.skills DialogSkill onSelect inserts an "@skill "
     mention chip (deduped); Skill_selected was a no-op.
   - pasteAttachment/pasteText insertText fires onContentChange,
     so an open autocomplete rechecks and hides; attachment and
     clipboard-image chips left a stale popup open.
   - prompt/frecency.tsx: insertPart counts file/reference
     mentions in state/frecency.jsonl (latest per path, lastOpen
     order, 1000 cap, load-time rewrite); nothing was recorded.
   - reference-completion.ts listReferenceEntries: ".." segments
     list nothing, empty/"." segments are skipped, an absolute
     subdir lists nothing; nested rows carry no "reference"
     kind label (visibleFileOptions).
   - directory-completion.ts: the search directory is
     path.resolve'd, so exact/subdirectory absolutes dedup
     against recents; directoryRecentValue resolves both sides.
   - local-attachment.ts: text.trim() and the /\s/ path split
     are JS whitespace (NBSP/U+3000/U+FEFF), not ASCII.

   Checked with no gap: mention/slash triggers, insertPart
   dedup (file move, skill early-return, agent re-push),
   expandDirectory, destructive recents, paste folding and
   re-paste expand, SVG fold, label numbering/reuse, oversized
   video warning, clearPrompt retention, editor realign,
   submit mention offsets (upstream also leaves them in
   composer coordinates; only the editor path shifts). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par282: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let temp_dir () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par282-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  dir

let mkdir path = try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()

let write_file path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let data = really_input_string ic (in_channel_length ic) in
  close_in ic;
  data

let () =
  let tmp = temp_dir () in
  (* isolate prompt persistence (history/frecency) in the temp tree *)
  let state_home = Filename.concat tmp "state-home" in
  mkdir state_home;
  mkdir (Filename.concat state_home "opencode");
  Unix.putenv "XDG_STATE_HOME" state_home;

  (* --- JS whitespace in pasted attachment paths --- *)
  check "parse_filepaths NBSP separator"
    (Prompt_attach.parse_filepaths "a.png\xc2\xa0b.png"
     = [ "a.png"; "b.png" ]);
  check "parse_filepaths U+3000 separator"
    (Prompt_attach.parse_filepaths "a.png\xe3\x80\x80b.png"
     = [ "a.png"; "b.png" ]);
  check "file list comment after U+3000"
    (Prompt_attach.parse_filepaths
       "\xe3\x80\x80# comment\nfile:///tmp/a.png"
     = [ "/tmp/a.png" ]);
  let png = Filename.concat tmp "pic.png" in
  write_file png "\x89PNG\r\n\x1a\n";
  check "resolve_pasted trims NBSP/U+3000"
    (match
       Prompt_attach.resolve_pasted ("\xc2\xa0" ^ png ^ "\xe3\x80\x80")
     with
     | Some [ Prompt_attach.File_data _ ] -> true
     | _ -> false);
  check "may_attach trims FEFF"
    (Prompt_attach.may_attach ("\xef\xbb\xbf" ^ png));

  (* --- nested reference listing --- *)
  let reference =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:"@alias" ~is_directory:true
      ~server_path:"/refs/alias" "alias"
  in
  let nested_file value =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:value ~server_path:("/refs/" ^ value) value
  in
  let candidates =
    {
      Tui_input.no_candidates with
      references = [ reference ];
      files =
        [
          nested_file "alias/top.ml";
          nested_file "alias/src/a.ml";
          nested_file "alias/src/b.ml";
          nested_file "alias/src/deep/c.ml";
        ];
    }
  in
  let options_of text =
    let state =
      Tui_input.refresh_autocomplete (Tui_input.of_text text) candidates
    in
    match state.Tui_input.autocomplete with
    | Some ac -> ac.Tui_input.options
    | None -> []
  in
  let values text =
    List.map (fun (o : Tui_input.completion_option) -> o.value) (options_of text)
  in
  check "nested ./ lists root" (values "@alias/./" = [ "alias/top.ml" ]);
  check "nested ./src/ lists src"
    (values "@alias/./src/" = [ "alias/src/a.ml"; "alias/src/b.ml" ]);
  check "nested src// lists src"
    (values "@alias/src//" = [ "alias/src/a.ml"; "alias/src/b.ml" ]);
  check "nested .. lists nothing" (values "@alias/../" = []);
  check "nested src/../ lists nothing" (values "@alias/src/../" = []);
  check "nested absolute subdir lists nothing"
    (values "@alias//src/" = []);
  check "nested rows have no reference kind"
    (List.for_all
       (fun (o : Tui_input.completion_option) -> o.kind = Tui_input.OFile)
       (options_of "@alias/src/"));
  check "exact alias row keeps reference kind"
    (match options_of "@alias" with
     | [ o ] -> o.kind = Tui_input.OReference
     | _ -> false);

  (* --- directory completion absolutes resolve --- *)
  check "recent value resolves ./"
    (Tui_input.directory_recent_value ~home:"/home/u" "/home/u/./src"
     = "~/src");
  check "recent value .. stays stored"
    (Tui_input.directory_recent_value ~home:"/home/u" "/home/u/../x"
     = "/home/u/../x");
  check "recent value home root"
    (Tui_input.directory_recent_value ~home:"/" "/src" = "~/src");
  let proj = Filename.concat tmp "proj" in
  mkdir proj;
  mkdir (Filename.concat proj "child");
  let dir_candidates =
    {
      Tui_input.no_candidates with
      directory_root = tmp ^ "/./proj";
      directory_recents = [ Filename.concat proj "child" ];
    }
  in
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd ") dir_candidates
  in
  (match state.Tui_input.autocomplete with
   | Some ac ->
       let absolutes =
         List.filter_map
           (fun (o : Tui_input.completion_option) -> o.server_path)
           ac.Tui_input.options
       in
       check "searched child deduped against recent"
         (List.length
            (List.filter
               (fun path -> path = Filename.concat proj "child")
               absolutes)
          = 1)
   | None -> check "directory popup opens" false);

  (* --- frecency parse / load / record / score --- *)
  let frecency_dir = Filename.concat tmp "frecency-state" in
  mkdir frecency_dir;
  write_file
    (Filename.concat frecency_dir "frecency.jsonl")
    ("{\"path\":\"/a\",\"frequency\":1,\"lastOpen\":100}\n"
     ^ "not json\n"
     ^ "{\"path\":\"/b\",\"frequency\":3,\"lastOpen\":300}\n"
     ^ "{\"path\":\"/a\",\"frequency\":2,\"lastOpen\":200}\n");
  let entries = Prompt_attach.load_frecency frecency_dir in
  check "frecency latest per path, lastOpen order"
    (List.map
       (fun (e : Prompt_attach.frecency_entry) -> e.frecency_path)
       entries
     = [ "/b"; "/a" ]);
  check "frecency load rewrites retained lines"
    (read_file (Filename.concat frecency_dir "frecency.jsonl")
     = "{\"path\":\"/b\",\"frequency\":3,\"lastOpen\":300}\n"
       ^ "{\"path\":\"/a\",\"frequency\":2,\"lastOpen\":200}\n");
  let entry =
    Prompt_attach.record_frecency ~now_ms:86400200. frecency_dir
      ~cwd:"/proj" "src/../a"
  in
  check "frecency record resolves against cwd"
    (entry.Prompt_attach.frecency_path = "/proj/a"
     && entry.Prompt_attach.frequency = 1.);
  let entry =
    Prompt_attach.record_frecency ~now_ms:86400200. frecency_dir
      ~cwd:"/proj" "a"
  in
  check "frecency record bumps frequency"
    (entry.Prompt_attach.frequency = 2.);
  check "frecency score decays by day"
    (Prompt_attach.frecency_score [ entry ] ~now_ms:(86400200. +. 86400000.)
       "/proj/a"
     = 1.);

  (* --- TUI state: skills insert, empty paste, chip refresh,
         frecency on @file pick --- *)
  let session = Session.create_new ~title:"par282" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test" ~directory:tmp
      ~color_enabled:false session
  in
  let app_candidates =
    {
      Tui_input.no_candidates with
      files =
        [
          Tui_input.completion_option ~kind:Tui_input.OFile
            ~display:"src/main.ml" "src/main.ml";
        ];
    }
  in
  let state =
    Tui_app.create ~width:100 ~height:30 ~candidates:app_candidates tui
  in
  let state, _ = Tui_app.select_dialog state Tui_app.Skills "my-skill" in
  check "skills select inserts @skill chip"
    (state.Tui_app.input.Tui_input.text = "@my-skill "
     && List.exists
          (fun (m : Tui_input.mention) ->
            m.kind = Tui_input.Skill && m.name = "my-skill"
            && m.start = 0 && m.stop = 9)
          state.Tui_app.input.Tui_input.mentions);
  let state, _ = Tui_app.select_dialog state Tui_app.Skills "my-skill" in
  check "skills select dedups attached skill"
    (state.Tui_app.input.Tui_input.text = "@my-skill ");

  (* empty bracketed paste reads the clipboard *)
  let state, _ = Tui_app.step_term_event state (`Paste `Start) in
  let state, action = Tui_app.step_term_event state (`Paste `End) in
  check "empty paste dispatches prompt.paste"
    (action = Tui_app.Paste_clipboard);

  (* attachment chip insertion hides an open autocomplete *)
  let type_text state text =
    String.fold_left
      (fun state c ->
        fst (Tui_app.step_term_event state (`Key (`ASCII c, []))))
      state text
  in
  let state = type_text state "@sr" in
  check "autocomplete open before attachment paste"
    (state.Tui_app.input.Tui_input.autocomplete <> None);
  let state, _ = Tui_app.apply_paste_text state png in
  check "attachment chip inserted"
    (contains state.Tui_app.input.Tui_input.text "[Image 1]");
  check "attachment paste hides autocomplete"
    (state.Tui_app.input.Tui_input.autocomplete = None);

  (* picking an @file records frecency *)
  let state =
    Tui_app.create ~width:100 ~height:30 ~candidates:app_candidates tui
  in
  let state = type_text state "@src" in
  check "file autocomplete open"
    (state.Tui_app.input.Tui_input.autocomplete <> None);
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  check "file mention inserted"
    (state.Tui_app.input.Tui_input.text = "@src/main.ml ");
  let frecency_file =
    Filename.concat (Filename.concat state_home "opencode")
      "frecency.jsonl"
  in
  check "frecency recorded on @file pick"
    (Sys.file_exists frecency_file
     && contains (read_file frecency_file) "/src/main.ml\"");

  print_endline "par282 ok"
