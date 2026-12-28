(* par518: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}, prompt/{parse,display,content,
   mention,history,stash,frecency,attachment,codec,restore,
   traits,reference-completion,directory-completion,
   directory-recents}, feature-plugins/{home,prompt}/footer.tsx,
   routes/session/composer/{index,tabs,jobs-tab,shell-tab,
   subagents-tab,terminals-tab}).

   No provable 1:1 gap found in this lane: trigger detection
   reads only the last @//, directory search shapes, file line
   ranges, attachment label kinds, tracked-paste expansion,
   metadata shell/narrow forms and the terminals tab wrap all
   match the original text.  This test pins the edge semantics
   probed in this lane so a later change cannot silently drift
   them; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par518: " ^ name)

let () =
  (* prompt/display.ts mentionTriggerIndex: lastIndexOf("@")
     only -- a glued second @ kills the trigger even when an
     earlier @ was valid, and a whitespace query never opens *)
  check "mention last glued kills"
    (Tui_input.mention_trigger "@a@b" 4 = None);
  check "mention glued after space kills"
    (Tui_input.mention_trigger "x @a@b" 6 = None);
  check "mention second after space opens"
    (Tui_input.mention_trigger "@a @b" 5 = Some 3);
  check "mention at cursor only"
    (Tui_input.mention_trigger "@ab" 1 = Some 0);
  check "mention before cursor ignored"
    (Tui_input.mention_trigger "@ab" 0 = None);
  (* slashTriggerIndex: walk slashes backwards; a glued slash
     is skipped, but a space-start slash whose query holds
     whitespace or a second slash ends the search *)
  check "slash second after space opens"
    (Tui_input.slash_trigger "/a /b" 5 = Some 3);
  check "slash inner slash ends search"
    (Tui_input.slash_trigger "x /a/b" 6 = None);
  check "slash whitespace query ends search"
    (Tui_input.slash_trigger "/a b/c" 6 = None);
  check "slash glued only"
    (Tui_input.slash_trigger "a/b" 3 = None);
  check "slash bare at start"
    (Tui_input.slash_trigger "/" 1 = Some 0);

  (* directory-completion.ts directoryAutocompleteSearch *)
  let search query =
    Tui_input.directory_search ~root:"/proj/app" ~home:"/home/u" query
  in
  check "search bare tilde" (search "~" = ("/home/u", "~/", ""));
  (* the search directory is path.resolve-normalized where it
     is consumed (directory_options), as in the original *)
  let search_norm query =
    let directory, prefix, leaf = search query in
    (Tui_input.normalize_posix_path directory, prefix, leaf)
  in
  check "search tilde nested"
    (search_norm "~/a/b" = ("/home/u/a", "~/a/", "b"));
  check "search dotdot chain"
    (search_norm "../.." = ("/", "../../", ""));
  check "search absolute nested"
    (search_norm "/a/b" = ("/a", "/a/", "b"));
  check "search dot leaf" (search "." = ("/proj/app", "", "."));
  check "search empty" (search "" = ("/proj/app", "", ""));

  (* prompt/parse.ts parseFileLineRange: #0- is the single
     line 0 (Number("")), an end before the start runs to the
     end of file, leading zeros read as numbers *)
  let range input =
    let parsed = Tui_util.parse_file_line_range input in
    (parsed.base, parsed.line_range)
  in
  check "range zero open" (range "a#0-" = ("a", Some (0., Some 0.)));
  check "range end before start open"
    (range "a#7-3" = ("a", Some (7., None)));
  check "range open end" (range "a#7-" = ("a", Some (7., None)));
  check "range leading zeros"
    (range "a#007-009" = ("a", Some (7., Some 9.)));
  check "range hash first" (range "#7" = ("#7", None));
  check "range bare hash" (range "a#" = ("a#", None));
  check "range tail junk" (range "a#7x" = ("a#7x", None));
  (* reference-completion.ts mentionSearchBase *)
  check "search base lone hash" (Tui_input.mention_search_base "#" = "#");
  check "search base trailing hash"
    (Tui_input.mention_search_base "a#" = "a");
  check "search base double hash"
    (Tui_input.mention_search_base "a##" = "a#");
  check "search base range then hash"
    (Tui_input.mention_search_base "a#1#" = "a#1");
  check "search base range stripped"
    (Tui_input.mention_search_base "ab#12" = "ab");

  (* prompt/attachment.ts attachmentKind via label_for: the
     pdf arm needs its ";", a file: video extension folds
     case, an image label reuses only on identical metadata *)
  check "label pdf needs semicolon"
    (Prompt_attach.label_for [] "data:application/pdf" = None);
  check "label pdf with params"
    (Prompt_attach.label_for [] "data:application/pdf;base64,x"
    = Some "[PDF 1]");
  check "label file video uppercase ext"
    (Prompt_attach.label_for [] "file:///p/a.MP4" = Some "[Video 1]");
  check "label file video uppercase scheme"
    (Prompt_attach.label_for [] "FILE:///p/a.mov" = Some "[Video 1]");
  check "label data video"
    (Prompt_attach.label_for [] "data:video/mp4;base64,x"
    = Some "[Video 1]");
  let chip : Tui_input.file_chip =
    {
      uri = "data:image/png;base64,x";
      name = Some "a.png";
      description = Some "first";
      path = None;
      server = None;
      label = "[Image 3]";
      start = 0;
      stop = 9;
    }
  in
  check "label image reuse same metadata"
    (Prompt_attach.label_for ~name:"a.png" ~description:"first" [ chip ]
       chip.uri
    = Some "[Image 3]");
  check "label image reuse needs description"
    (Prompt_attach.label_for ~name:"a.png" ~description:"second" [ chip ]
       chip.uri
    = Some "[Image 4]");

  (* prompt/part.ts expandTrackedPastedText: duplicate labels
     expand by tracked offset, each to its own text; a
     selection covering only part of a chip copies it as
     written (component/prompt/index.tsx getClipboardText) *)
  let pasted text start : Tui_input.pasted =
    { text; label = "[Pasted ~3 lines]"; start; stop = start + 17 }
  in
  let state =
    {
      (Tui_input.of_text "[Pasted ~3 lines] x [Pasted ~3 lines] ")
      with
      Tui_input.pasted = [ pasted "one" 0; pasted "two" 20 ];
    }
  in
  check "expanded duplicate labels by offset"
    (Tui_input.expanded_text state = "one x two ");
  let selected =
    { state with Tui_input.anchor = Some 0; cursor = 20 }
  in
  check "selected expands whole chip only"
    (Tui_input.selected_text_expanded selected = "one x ");
  let partial =
    { state with Tui_input.anchor = Some 0; cursor = 10 }
  in
  check "selected partial chip verbatim"
    (Tui_input.selected_text_expanded partial = "[Pasted ~3");

  (* component/prompt/metadata.tsx: shell mode shows the
     Shell agent with no model row; under terminal width 44
     agent and provider drop but the model stays *)
  let session = Session.create_new ~title:"par518" () in
  let tui =
    Tui.create ~agent:"build" ~model:"paid" ~provider:"opencode"
      ~model_label:"Paid" ~provider_label:"OpenCode"
      ~color_enabled:false session
  in
  let shell = { tui with Tui.mode = Tui.Shell } in
  let shell_layout =
    Tui.metadata_layout ~width:80 ~terminal_width:80 shell
  in
  check "metadata shell agent"
    (shell_layout.Tui.m_agent = "Shell" && shell_layout.m_model = "");
  check "metadata shell text"
    (Tui.metadata_layout_text shell_layout = "Shell");
  let narrow = Tui.metadata_layout ~width:80 ~terminal_width:43 tui in
  check "metadata narrow drops agent provider"
    (narrow.Tui.m_agent = "" && narrow.m_provider = ""
    && narrow.m_model = "Paid");
  check "metadata narrow text"
    (Tui.metadata_layout_text narrow = "Paid");
  let wide = Tui.metadata_layout ~width:80 ~terminal_width:44 tui in
  check "metadata width 44 keeps agent provider"
    (wide.Tui.m_agent = "Build" && wide.m_provider = "OpenCode");

  (* routes/session/composer/terminals-tab.tsx: up/down wrap
     through the "+ New terminal" row and never close; from
     no selection up lands on that row, down on the first *)
  let terminals =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:[ Tui_sidebar.Terminals ]
      ~default_tab:Tui_sidebar.Terminals
      ~entries:
        [ (Tui_sidebar.Terminals, [ "term one"; "+ New terminal" ]) ]
      ()
  in
  let step composer key = fst (Tui_sidebar.step_composer composer key) in
  let unselected = { terminals with Tui_sidebar.selected = -1 } in
  check "terminals up from none lands new"
    ((step unselected Tui_sidebar.Up).selected = 1);
  check "terminals down from none lands first"
    ((step unselected Tui_sidebar.Down).selected = 0);
  check "terminals up wraps to new"
    ((step terminals Tui_sidebar.Up).selected = 1
    && (step terminals Tui_sidebar.Up).open_);
  check "terminals down wraps to first"
    ((step (step terminals Tui_sidebar.Down) Tui_sidebar.Down).selected
    = 0)
