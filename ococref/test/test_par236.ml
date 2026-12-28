open Ocaml_opencode_lib

(* par236 composer/prompt scan vs original 2.6.6:
   - /cd argument directory completion (directory-completion.ts,
     autocomplete.tsx directory mode)
   - prompt.queue: expanded pasted text, history append,
     autocomplete swallows the key except queueable commands
   - promptAttachmentLabel image label reuse
   - metadata.tsx layout shedding, placeholderText truncation,
     footer showDetails while interrupt armed *)

let assert_ cond msg = if not cond then failwith msg

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let render state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let make_state ?(width = 120) ?candidates () =
  let session = Session.create_new ~title:"Par236" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height:36 ?candidates tui

let mkdir path =
  try Unix.mkdir path 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()

let () =
  (* --- /cd directory completion --- *)
  let root =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par236-%d" (Unix.getpid ()))
  in
  mkdir root;
  mkdir (Filename.concat root "src");
  mkdir (Filename.concat root "src/core");
  mkdir (Filename.concat root "docs");
  mkdir (Filename.concat root ".hidden");
  let oc = open_out (Filename.concat root "readme.txt") in
  close_out oc;
  let candidates =
    { Tui_input.no_candidates with directory_root = root }
  in
  let options_of text =
    let state =
      Tui_input.refresh_autocomplete (Tui_input.of_text text) candidates
    in
    match state.Tui_input.autocomplete with
    | Some ac ->
        ( ac.Tui_input.mode,
          List.map
            (fun (o : Tui_input.completion_option) -> o.value)
            ac.Tui_input.options )
    | None -> failwith ("no autocomplete for " ^ text)
  in
  let mode, values = options_of "/cd " in
  assert_ (mode = Tui_input.Directory) "cd opens directory mode";
  assert_ (values = [ "docs/"; "src/" ])
    "empty query lists subdirectories, dot-dirs and files hidden";
  let _, values = options_of "/cd s" in
  assert_ (values = [ "src/" ]) "leaf prefix match";
  let _, values = options_of "/cd SRC" in
  assert_ (values = [ "src/" ]) "leaf match is case-insensitive";
  let _, values = options_of "/cd src/" in
  assert_ (values = [ "src/"; "src/core/" ])
    "exact typed directory first, then children";
  let _, values = options_of "/cd .h" in
  assert_ (values = [ ".hidden/" ]) "dot-dir shows once query non-empty";
  let _, values = options_of "/cd zzz" in
  assert_ (values = []) "no matching directories";
  assert_ (Tui_input.autocomplete_empty_message Tui_input.Directory
           = "No matching directories")
    "directory empty message";
  (* only /cd takes a directory argument *)
  let state =
    Tui_input.refresh_autocomplete
      (Tui_input.of_text "/rename foo") candidates
  in
  assert_
    (match state.Tui_input.autocomplete with
     | Some ac -> ac.Tui_input.mode <> Tui_input.Directory
     | None -> true)
    "rename argument is not directory completion";
  (* directory_search resolution (directoryAutocompleteSearch) *)
  assert_
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "~"
     = ("/home/u", "~/", ""))
    "search ~";
  assert_
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "~/do"
     = ("/home/u", "~/", "do"))
    "search ~/do";
  assert_
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" ".."
     = ("/proj/..", "../", ""))
    "search ..";
  assert_
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "/et"
     = ("/", "/", "et"))
    "search /et";
  assert_
    (Tui_input.directory_search ~root:"/proj" ~home:"/home/u" "src/co"
     = ("/proj/src/", "src/", "co"))
    "search src/co";
  (* select inserts and dismisses until the text changes *)
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd s") candidates
  in
  let state, _ =
    Tui_input.step_with_candidates state candidates Tui_input.Enter
  in
  assert_ (state.Tui_input.text = "/cd src/") "select inserts directory";
  assert_ (state.Tui_input.autocomplete = None) "select closes popup";
  let state = Tui_input.refresh_autocomplete state candidates in
  assert_ (state.Tui_input.autocomplete = None)
    "dismissed value stays closed";
  let state, _ =
    Tui_input.step_with_candidates state candidates (Tui_input.Char "c")
  in
  (match state.Tui_input.autocomplete with
   | Some ac ->
       assert_ (ac.Tui_input.mode = Tui_input.Directory) "typing reopens";
       assert_
         (List.map
            (fun (o : Tui_input.completion_option) -> o.value)
            ac.Tui_input.options
          = [ "src/core/" ])
         "reopened listing for src/c"
   | None -> failwith "typing after select reopens directory completion");
  (* tab expands in place and lists children *)
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd s") candidates
  in
  let state, _ =
    Tui_input.step_with_candidates state candidates Tui_input.Tab
  in
  assert_ (state.Tui_input.text = "/cd src/") "tab expands directory";
  (match state.Tui_input.autocomplete with
   | Some ac ->
       assert_
         (List.map
            (fun (o : Tui_input.completion_option) -> o.value)
            ac.Tui_input.options
          = [ "src/"; "src/core/" ])
         "tab listing shows exact + children"
   | None -> failwith "tab keeps directory completion open");
  (* escape hides without removing the argument *)
  let state =
    Tui_input.refresh_autocomplete (Tui_input.of_text "/cd s") candidates
  in
  let state, _ =
    Tui_input.step_with_candidates state candidates Tui_input.Escape
  in
  assert_ (state.Tui_input.text = "/cd s") "escape keeps argument text";
  assert_ (state.Tui_input.autocomplete = None) "escape hides popup";

  (* --- queue: expanded pasted text + history --- *)
  let state = make_state () in
  let state, _ = Tui_app.submit_prompt state "busy" in
  let pasted = "line one\nline two\nline three" in
  let input = Tui_input.paste (Tui_input.create ()) pasted in
  assert_ (contains input.Tui_input.text "[Pasted ~3 lines]")
    "paste folds to a chip";
  let state = { state with input } in
  let state, _ = Tui_app.dispatch_command state "prompt.queue" in
  (match state.Tui_app.queued with
   | [ entry ] ->
       assert_ (String.trim entry.Tui_app.pending_text = pasted)
         "queued text is the expanded paste, not the chip label"
   | _ -> failwith "one queued prompt");
  assert_ (state.Tui_app.input.Tui_input.text = "") "queue clears composer";
  assert_
    (List.exists
       (fun (e : Tui_input.history_entry) ->
         contains e.text "[Pasted ~3 lines]")
       state.Tui_app.input.Tui_input.history)
    "queued prompt appended to history";
  let input, _ =
    Tui_input.step_with_candidates state.Tui_app.input
      Tui_input.no_candidates Tui_input.Up
  in
  assert_ (contains input.Tui_input.text "[Pasted ~3 lines]")
    "up recalls the queued prompt";
  (* queue key swallowed while a non-queueable popup is open *)
  let state = make_state () in
  let state, _ = Tui_app.submit_prompt state "busy" in
  let input =
    Tui_input.refresh_autocomplete (Tui_input.of_text "@foo")
      Tui_input.no_candidates
  in
  let state = { state with input } in
  let state, _ = Tui_app.dispatch_command state "prompt.queue" in
  assert_ (state.Tui_app.queued = []) "open @ popup swallows queue";
  assert_ (state.Tui_app.input.Tui_input.text = "@foo")
    "swallowed queue keeps the draft";
  (* queueable server command completes first, then queues *)
  let review =
    Tui_input.completion_option ~queueable:true ~kind:Tui_input.OCommand
      ~display:"/review" "review"
  in
  let candidates =
    { Tui_input.no_candidates with commands = [ review ] }
  in
  let state = make_state ~candidates () in
  let state, _ = Tui_app.submit_prompt state "busy" in
  let input = Tui_input.refresh_autocomplete (Tui_input.of_text "/rev") candidates in
  let state = { state with input } in
  let state, _ = Tui_app.dispatch_command state "prompt.queue" in
  (match state.Tui_app.queued with
   | [ entry ] ->
       assert_ (entry.Tui_app.pending_text = "/review ")
         "queueable command completed then queued"
   | _ -> failwith "queueable command queued");

  (* --- attachment label reuse --- *)
  let chip : Tui_input.file_chip =
    {
      uri = "data:image/png;base64,AAA";
      name = Some "clipboard";
      description = None;
      path = None;
      server = None;
      label = "[Image 1]";
      start = 0;
      stop = 9;
    }
  in
  assert_
    (Prompt_attach.label_for ~name:"clipboard" [ chip ] chip.uri
     = Some "[Image 1]")
    "identical image reuses its label";
  assert_
    (Prompt_attach.label_for ~name:"other.png" [ chip ] chip.uri
     = Some "[Image 2]")
    "different name takes the next number";
  let pdf_chip =
    {
      chip with
      uri = "data:application/pdf;base64,AAA";
      name = Some "a.pdf";
      label = "[PDF 1]";
    }
  in
  assert_
    (Prompt_attach.label_for ~name:"a.pdf" [ pdf_chip ] pdf_chip.uri
     = Some "[PDF 2]")
    "pdf labels do not reuse";

  (* --- metadata layout --- *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"Very Long Model Name Here"
      ~provider:"OpenCode" ~variant:"high" ~auto:true
      ~color_enabled:false session
  in
  let full =
    Tui.metadata_visible ~width:100 ~terminal_width:80 tui
  in
  assert_
    (full = "Build auto \u{00b7} Very Long Model Name Here OpenCode \u{00b7} high")
    ("metadata full row: " ^ full);
  let shed_auto =
    Tui.metadata_visible
      ~width:(Tui.text_width full - 5) ~terminal_width:80 tui
  in
  assert_
    (shed_auto
     = "Build \u{00b7} Very Long Model Name Here OpenCode \u{00b7} high")
    ("metadata sheds auto first: " ^ shed_auto);
  let shed_provider =
    Tui.metadata_visible
      ~width:(Tui.text_width shed_auto - 9) ~terminal_width:80 tui
  in
  assert_
    (shed_provider = "Build \u{00b7} Very Long Model Name Here \u{00b7} high")
    ("metadata sheds provider next: " ^ shed_provider);
  let narrow =
    Tui.metadata_visible ~width:100 ~terminal_width:40 tui
  in
  assert_
    (not (contains narrow "Build") && not (contains narrow "OpenCode"))
    ("terminal < 44 drops agent and provider: " ^ narrow);
  let truncated =
    Tui.metadata_visible ~width:20 ~terminal_width:80 tui
  in
  assert_
    (contains truncated "\u{2026}" && contains truncated "high")
    ("model truncates keeping variant: " ^ truncated);

  (* --- placeholder truncation --- *)
  let tui = { tui with Tui.mode = Tui.Normal; placeholder_index = 0 } in
  assert_
    (Tui.placeholder_visible ~terminal_width:80 tui
     = Tui.placeholder_text tui)
    "wide placeholder untruncated";
  let shown = Tui.placeholder_visible ~terminal_width:30 tui in
  assert_ (Tui.text_width shown <= 25)
    ("placeholder width 30 caps at 25: " ^ shown);
  let shown = Tui.placeholder_visible ~terminal_width:44 tui in
  assert_ (Tui.text_width shown <= 35)
    ("placeholder width 44 caps at 35: " ^ shown);

  (* --- footer showDetails while interrupt armed --- *)
  let state = make_state ~width:60 () in
  let state, _ = Tui_app.submit_prompt state "busy" in
  assert_ (contains (render state) "shift+tab")
    "running footer shows hints unarmed";
  let state =
    {
      state with
      live =
        {
          state.Tui_app.live with
          Tui_live.interrupt_armed_at = Some (Unix.gettimeofday ());
        };
    }
  in
  let frame = render state in
  assert_ (contains frame "esc again to interrupt") "armed hint shows";
  assert_ (not (contains frame "shift+tab"))
    "armed under width 80 hides shortcut hints";

  (* --- shell entry re-rolls placeholder; clear retains history --- *)
  let state = make_state () in
  let before = (Tui_app.tui state).Tui.placeholder_index in
  let state, _ = Tui_app.step_input state (Tui_input.Char "!") in
  assert_ (state.Tui_app.input.Tui_input.mode = Tui_input.Shell)
    "! enters shell mode";
  assert_ ((Tui_app.tui state).Tui.placeholder_index = before + 1)
    "shell entry re-rolls placeholder";
  let state = make_state () in
  let state =
    {
      state with
      input = Tui_input.of_text "a long draft that must be retained";
    }
  in
  let state, _ = Tui_app.step_input state Tui_input.Ctrl_c in
  assert_ (state.Tui_app.input.Tui_input.text = "") "ctrl+c clears";
  assert_
    (List.exists
       (fun (e : Tui_input.history_entry) ->
         e.text = "a long draft that must be retained")
       state.Tui_app.input.Tui_input.history)
    "clear retains long draft in history";

  (* --- autocomplete kind label right-aligned --- *)
  let general =
    Tui_input.completion_option ~kind:Tui_input.OAgent ~display:"@general"
      "general"
  in
  let candidates = { Tui_input.no_candidates with agents = [ general ] } in
  let state = make_state ~candidates () in
  let state, _ = Tui_app.step_input state (Tui_input.Char "@") in
  let frame = render state in
  assert_ (contains frame "@general") "agent option shows";
  let line =
    String.split_on_char '\n' frame
    |> List.find (fun line -> contains line "@general")
  in
  assert_ (contains line "agent") "kind label shows";
  assert_
    (let trimmed =
       let rec go i =
         if i > 0 && (line.[i - 1] = ' ' || line.[i - 1] = '\t') then
           go (i - 1)
         else i
       in
       String.sub line 0 (go (String.length line))
     in
     String.ends_with ~suffix:"agent┃" trimmed
     || String.ends_with ~suffix:"agent" trimmed)
    ("kind label right-aligned: " ^ line);
  print_endline "test_par236 ok"
