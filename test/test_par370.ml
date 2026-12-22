(* par370: composer/home rescan vs upstream v2.6.6 (text only).

   Gaps fixed:
   - feature-plugins/prompt/footer.tsx live pill onMouseUp /
     prompt_footer.rs pill Click: clicking the footer pill
     dispatches session.child.first WITH the pill's tab
     (subagents/jobs/shell), opening that tab even over an
     open picker; ococ rendered the pill with no click at all.
   - component/prompt/autocomplete.tsx row + autocomplete/
     mod.rs: rail, paddingLeft 1, content width - 4,
     paddingRight 1, right border; row background
     background.raised.high; display text.base (selected
     text.action.primary.focused), description/label
     text.muted (selected primary focused), rail border.base
     (selected text.formfield.focused); empty message
     truncates to width - 4. ococ let content run one cell
     into the right padding, used raised.base and one
     text.base bold row.
   - prompt/attachment.ts deduplicatePromptImages: identity
     is JSON [name ?? null, description ?? null, mention]
     plus payload; ococ's draft dedup dropped description
     and conflated a missing name with an empty one.
   - prompt/directory-completion.ts toLowerCase /
     autocomplete/reference.rs to_lowercase: Final_Sigma
     (word-final Σ -> ς) plus fullwidth/Kelvin/Angstrom/Ohm
     and Greek tonos capitals; ococ mapped Σ to σ always,
     so "ΟΣ" never matched a typed "ος". *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par370: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let make_state ?(width = 120) ?(height = 40) () =
  let session = Session.create_new ~title:"par370" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width ~height tui)

let render state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let find_label lines label =
  let rec go y = function
    | [] -> failwith ("par370: label not rendered: " ^ label)
    | line :: rest ->
        if contains line label then
          let rec byte i =
            if String.sub line i (String.length label) = label then i
            else byte (i + 1)
          in
          (Tui.text_width (String.sub line 0 (byte 0)), y)
        else go (y + 1) rest
  in
  go 0 lines

let click state (x, y) =
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (x, y), []))
  in
  fst (Tui_app.step_term_event state (`Mouse (`Release, (x, y), [])))

let () =
  (* ---- footer pill click opens its tab ---- *)
  Background_jobs.clear ();
  let session, state = make_state () in
  let _job =
    Background_jobs.register ~session_id:session.Session.id
      ~kind:Background_jobs.Shell ~command:"sleep 5" ()
  in
  check "pill is the shell label"
    (Tui_app.footer_pill state = Some ("1 shell", Tui_sidebar.Shell));
  let x, y = find_label (render state) "1 shell" in
  let state = click state (x, y) in
  check "pill click opens picker" state.composer.open_;
  check "pill click opens shell tab"
    (state.composer.active_tab = Tui_sidebar.Shell);
  (* with the tab argument, dispatch over an open picker
     switches tab instead of toggling closed
     (session.child.first run(tab)) *)
  let state, _ =
    Tui_app.open_subagents_composer ~tab:Tui_sidebar.Subagents state
  in
  check "tab dispatch over open picker keeps it open"
    state.composer.open_;
  check "tab dispatch over open picker switches tab"
    (state.composer.active_tab = Tui_sidebar.Subagents);
  Background_jobs.clear ();

  (* ---- autocomplete row geometry ---- *)
  let _session, state = make_state ~width:60 () in
  let option =
    Tui_input.completion_option ~kind:Tui_input.OAgent
      ~display:"@build"
      ~description:
        "a very long description that must shrink inside the \
         content room and never eat the right padding"
      "build"
  in
  let input =
    {
      (Tui_input.of_text "@b") with
      autocomplete =
        Some
          {
            Tui_input.mode = Tui_input.Reference;
            index = 0;
            query = "b";
            options = [ option ];
            selected = 0;
            failed = false;
            confirming = None;
          };
    }
  in
  let state = { state with input } in
  (match Tui_app.autocomplete_lines ~width:40 state with
   | [ row ] ->
       check "row width is the anchor width" (Tui.text_width row = 40);
       check "kind label keeps right padding before border"
         (contains row "agent ┃");
       check "description does not reach the border"
         (not (contains row "padding┃"))
   | _ -> check "one autocomplete row" false);
  (* empty message truncates to width - 4 *)
  let input =
    {
      (Tui_input.of_text "@zzz") with
      autocomplete =
        Some
          {
            Tui_input.mode = Tui_input.Reference;
            index = 0;
            query = "zzz";
            options = [];
            selected = 0;
            failed = true;
            confirming = None;
          };
    }
  in
  let state = { state with input } in
  (match Tui_app.autocomplete_lines ~width:30 state with
   | [ row ] ->
       check "empty row width" (Tui.text_width row = 30);
       (* width - 4 = 26 cells of message, then padding+border;
          Locale.truncate puts the ellipsis inside the budget
          (par374) *)
       check "empty message truncated to width - 4"
         (contains row "Could not search files. K… ┃")
   | _ -> check "one empty row" false);

  (* ---- draft image dedup identity ---- *)
  let chip ?name ?description label uri : Tui_input.file_chip =
    {
      uri;
      name;
      description;
      path = None;
      server = None;
      label;
      start = 0;
      stop = String.length label;
    }
  in
  let uri = "data:image/png;base64,AAAA" in
  let a = chip ~name:"a.png" ~description:"one" "[Image 1]" uri in
  let b = chip ~name:"a.png" ~description:"two" "[Image 1]" uri in
  check "different description is not a duplicate"
    (List.length (Tui_app.dedup_draft_files [ a; b ]) = 2);
  check "identical identity dedups"
    (List.length (Tui_app.dedup_draft_files [ a; a ]) = 1);
  let unnamed = chip "[Image 1]" uri in
  let empty_named = chip ~name:"" "[Image 1]" uri in
  check "missing name differs from empty name"
    (List.length (Tui_app.dedup_draft_files [ unnamed; empty_named ])
     = 2);
  let no_desc = chip ~name:"a.png" "[Image 1]" uri in
  let empty_desc =
    chip ~name:"a.png" ~description:"" "[Image 1]" uri
  in
  check "missing description differs from empty description"
    (List.length (Tui_app.dedup_draft_files [ no_desc; empty_desc ])
     = 2);

  (* ---- Final_Sigma lowercase ---- *)
  check "word-final sigma" (Tui_input.lowercase_unicode "ΟΣ" = "ος");
  check "medial sigma" (Tui_input.lowercase_unicode "ΟΣΑ" = "οσα");
  check "lone sigma is medial"
    (Tui_input.lowercase_unicode "Σ" = "σ");
  check "sigma before punctuation after cased is final"
    (Tui_input.lowercase_unicode "ΟΣ." = "ος.");
  check "directory match final sigma"
    (Tui_input.directory_matches "ΟΣ" "ος");
  check "directory no false medial match"
    (not (Tui_input.directory_matches "οσx" "ΟΣ"));
  check "fullwidth lowercase"
    (Tui_input.lowercase_unicode "ＡＢＣ" = "ａｂｃ");
  check "kelvin sign" (Tui_input.lowercase_unicode "K" = "k");
  check "angstrom sign" (Tui_input.lowercase_unicode "Å" = "å");
  check "ohm sign" (Tui_input.lowercase_unicode "Ω" = "ω");
  check "greek tonos capital"
    (Tui_input.lowercase_unicode "ΆΈΉΊΌΎΏ" = "άέήίόύώ");
  print_endline "test_par370 ok"
