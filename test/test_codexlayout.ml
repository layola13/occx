open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  go 0

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if text.[!i] = '\027' && !i + 1 < String.length text && text.[!i + 1] = '['
    then begin
      i := !i + 2;
      while !i < String.length text
            && not (text.[!i] >= '@' && text.[!i] <= '~') do incr i done;
      if !i < String.length text then incr i
    end else begin Buffer.add_char buf text.[!i]; incr i end
  done;
  Buffer.contents buf

let () =
  Unix.putenv "COLORTERM" "truecolor";
  let root = Filename.temp_file "codexlayout" "" in
  Sys.remove root; Unix.mkdir root 0o755;
  let repo =
    let rec go dir depth =
      if Sys.file_exists (Filename.concat dir "lib/plugin_sdk.ml")
         && Sys.file_exists (Filename.concat dir "dune-project") then dir
      else if depth = 0 then failwith "repo root not found"
      else go (Filename.dirname dir) (depth - 1)
    in go (Sys.getcwd ()) 8
  in
  let shared = [ "ocmini_cmd.ml"; "ocmini_tools.ml"; "ocmini_error.ml";
                 "muse_common.ml"; "waterfall_actions.ml" ] in
  let shared_path file =
    let a = Filename.concat repo ("plugins/ocmini/" ^ file) in
    if Sys.file_exists a then a
    else Filename.concat repo ("plugins/muse-mode/" ^ file)
  in
  let dir = Filename.concat root "codex-skin" in
  Unix.mkdir dir 0o755;
  let command =
    Printf.sprintf
      "cp %s %s %s %s %s %s && cd %s && ocamlopt -thread -o frontend unix.cmxa threads.cmxa json.ml plugin_sdk.ml codex_skin_common.ml %s frontend.ml"
      (Filename.quote (Filename.concat repo "lib/json.ml"))
      (Filename.quote (Filename.concat repo "lib/plugin_sdk.ml"))
      (String.concat " " (List.map (fun f -> Filename.quote (shared_path f)) shared))
      (Filename.quote (Filename.concat repo "plugins/codex-skin/codex_skin_common.ml"))
      (Filename.quote (Filename.concat repo "plugins/codex-skin/frontend.ml"))
      (Filename.quote dir) (Filename.quote dir)
      (String.concat " " shared)
  in
  check "compile frontend" (Sys.command command = 0);
  (* skin-only: frontend source must not reference prompt rewriting *)
  let src =
    let ic = open_in_bin (Filename.concat repo "plugins/codex-skin/frontend.ml") in
    let s = really_input_string ic (in_channel_length ic) in close_in ic; s
  in
  check "no prompt rewrite" (not (contains src "systemPrompt")
                             && not (contains src "toolDescription"));
  match Frontend_plugin.spawn (Filename.concat dir "frontend") with
  | None -> failwith "frontend spawn"
  | Some renderer ->
      let state =
        [ ("input", Json.String ""); ("cursor", Json.Number "0");
          ("model", Json.String "iceman-free");
          ("provider", Json.String "opencode");
          ("agent", Json.String "build");
          ("directory", Json.String "/tmp/proj");
          ("version", Json.String "2.6.6");
          ("tokens", Json.String ""); ("running", Json.Bool false);
          ("notice", Json.String ""); ("pending", Json.Number "0");
          ("shell", Json.Bool false); ("exitArmed", Json.Bool false);
          ("now", Json.Number "1000.0") ]
      in
      let settled_entries =
        [ ("user", "run it", "");
          ( "tool",
            "shell\nout1\nout2\nout3\nneedle-hidden-line",
            "{\"command\":\"cat <<'EOF'\\nheredoc body $HOME\\nEOF\\necho after\",\"_status\":\"completed\"}" ) ]
      in
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:settled_entries ~live:[] ~state_fields:state with
       | None -> failwith "frame"
       | Some frame ->
           let raw = String.concat "\n" frame.Frontend_plugin.settled in
           let settled = strip_ansi raw in
           check "settled caps output" (contains settled "+1 line (⌃t");
           check "settled hides needle" (not (contains settled "needle-hidden-line"));
           (* heredoc body lexed as string: hl_string 152;195;121 *)
           check "heredoc body string color"
             (contains raw "152;195;121" && contains settled "heredoc body"));
      (* transcript pager: full output, searchable *)
      check "pager opens"
        (Frontend_plugin.key renderer "ctrl+t" = Some "modal");
      ignore (Frontend_plugin.key renderer "home");
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:settled_entries ~live:[] ~state_fields:state with
       | None -> failwith "pager frame"
       | Some frame ->
           let footer = strip_ansi (String.concat "\n" frame.Frontend_plugin.footer) in
           check "pager shows hidden output" (contains footer "needle-hidden-line");
           check "pager no cap hint" (not (contains footer "⌃t to view transcript")));
      (* search finds the previously collapsed line *)
      ignore (Frontend_plugin.key renderer "/");
      String.iter
        (fun c -> ignore (Frontend_plugin.key renderer (String.make 1 c)))
        "needle-hidden";
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:settled_entries ~live:[] ~state_fields:state with
       | None -> failwith "search frame"
       | Some frame ->
           let footer = strip_ansi (String.concat "\n" frame.Frontend_plugin.footer) in
           check "search matches collapsed output"
             (contains footer "needle-hidden-line"
              && not (contains footer "0 matches")));
      ignore (Frontend_plugin.key renderer "esc");
      ignore (Frontend_plugin.key renderer "q");
      (* assistant markdown + approval/question blockers *)
      let md_entries =
        [ ("assistant",
           "# Title\n\n- **bold** item\n- `code` item\n\n```ocaml\nlet x = 1\n```\n\n| a | b |\n|---|---|\n| 1 | 2 |",
           "") ]
      in
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:md_entries ~live:[] ~state_fields:state with
       | None -> failwith "md frame"
       | Some frame ->
           let settled = strip_ansi (String.concat "\n" frame.Frontend_plugin.settled) in
           check "md heading" (contains settled "Title" && not (contains settled "# Title"));
           check "md bold stripped" (contains settled "bold item" && not (contains settled "**"));
           check "md fence code" (contains settled "let x = 1" && not (contains settled "```"));
           check "md table" (contains settled "a" && contains settled "1"));
      let approval_state =
        ("approval",
         Json.Object
           [ ("action", Json.String "bash");
             ("resources", Json.Array [ Json.String "rm -rf build" ]);
             ("message", Json.String "");
             ("stage", Json.String "permission");
             ("options", Json.Array [ Json.String "Allow once"; Json.String "Always allow"; Json.String "Reject" ]);
             ("selected", Json.Number "0");
             ("alwaysLines", Json.Array []);
             ("rejectMessage", Json.String "") ])
        :: state
      in
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:[] ~live:[] ~state_fields:approval_state with
       | None -> failwith "approval frame"
       | Some frame ->
           let footer = strip_ansi (String.concat "\n" frame.Frontend_plugin.footer) in
           check "approval title" (contains footer "Would you like to run");
           check "approval command" (contains footer "$ rm -rf build");
           check "approval options" (contains footer "Yes, proceed"
                                     && contains footer "don't ask again");
           check "approval hint" (contains footer "enter to confirm"));
      let question_state =
        ("question",
         Json.Object
           [ ("title", Json.String "Pick one");
             ("fields", Json.Array [ Json.Object
                [ ("key", Json.String "q1"); ("label", Json.String "Which?");
                  ("description", Json.String ""); ("type", Json.String "string");
                  ("required", Json.Bool true); ("custom", Json.Bool true);
                  ("options", Json.Array [ Json.Object
                      [ ("label", Json.String "Alpha"); ("description", Json.String "first");
                        ("checked", Json.Bool false) ] ]);
                  ("answer", Json.String "") ] ]);
             ("tab", Json.Number "0"); ("selected", Json.Number "0");
             ("editing", Json.Bool false); ("text", Json.String "");
             ("error", Json.String ""); ("review", Json.Bool false);
             ("single", Json.Bool true) ])
        :: state
      in
      (match Frontend_plugin.frame renderer ~width:80 ~height:24
               ~settled:[] ~live:[] ~state_fields:question_state with
       | None -> failwith "question frame"
       | Some frame ->
           let footer = strip_ansi (String.concat "\n" frame.Frontend_plugin.footer) in
           check "question progress" (contains footer "Question 1/1");
           check "question option" (contains footer "Alpha");
           check "question none-of-above" (contains footer "None of the above"));
      (* network approval wording (approval_overlay.rs) *)
      let network_state =
        ( "approval",
          Json.Object
            [ ("action", Json.String "webfetch");
              ("resources", Json.Array [ Json.String "example.com" ]);
              ("message", Json.String "");
              ("stage", Json.String "permission");
              ( "options",
                Json.Array
                  [ Json.String "Allow once"; Json.String "Always allow";
                    Json.String "Reject" ] );
              ("selected", Json.Number "0");
              ("alwaysLines", Json.Array []);
              ("rejectMessage", Json.String "") ] )
        :: state
      in
      (match
         Frontend_plugin.frame renderer ~width:80 ~height:24 ~settled:[]
           ~live:[] ~state_fields:network_state
       with
       | None -> failwith "network approval frame"
       | Some frame ->
           let footer =
             strip_ansi (String.concat "\n" frame.Frontend_plugin.footer)
           in
           check "network title"
             (contains footer
                "Do you want to approve network access to \"example.com\"?");
           check "network once label"
             (contains footer "Yes, just this once");
           check "network always label"
             (contains footer "allow this host for this conversation"));
      (* narrow footer: statusline truncates, never overflows *)
      let narrow_state =
        List.map
          (fun (key, value) ->
            if key = "directory" then
              (key, Json.String "/very/long/path/that/keeps/going/onwards")
            else (key, value))
          state
      in
      (match
         Frontend_plugin.frame renderer ~width:40 ~height:24 ~settled:[]
           ~live:[] ~state_fields:narrow_state
       with
       | None -> failwith "narrow frame"
       | Some frame ->
           let footer =
             strip_ansi (String.concat "\n" frame.Frontend_plugin.footer)
           in
           check "footer truncates directory"
             (not (contains footer "keeps/going/onwards")));
      print_endline "test_codexlayout ok"
