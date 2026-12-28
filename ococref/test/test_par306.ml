(* par306: composer/home/autocomplete/history/queue/mention/paste
   scan vs opencode v2.6.6 (component/prompt/index.tsx,
   component/prompt/autocomplete.tsx, routes/home.tsx,
   routes/session/index.tsx QueuedPromptDock/undoPending,
   prompt/history.tsx, prompt/attachment.ts, prompt/codec.ts,
   mini/footer.prompt.tsx):
   - queued undo appends the restored prompt whole: mentions
     shift by the separator offset like file chips, existing
     draft mentions stay (appendPrompt)
   - mentionless agent/skill/file survive history/stash load and
     serialize without a mention field (parsePromptInfo,
     preserveMentionlessPromptAttachments)
   - file description/server ride the chip: history round-trip,
     submit payload carries description, path/server stay in the
     TUI; label reuse metadata is [name, description]
   - persistablePrompt records a server file's origin and keeps
     a recalled one
   - paste strips ANSI + normalizes newlines before attachment
     resolution, in the main composer and mini
   - QueuedPromptDock hover deepens and onMouseUp opens the
     queued prompts dialog *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par306: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state () =
  let session = Session.create_new ~title:"Par306" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let mention kind name start stop text : Tui_input.mention =
  { Tui_input.kind; name; start; stop; text; path = None }

let chip ?(name = None) ?(description = None) ?(path = None)
    ?(server = None) ~uri ~label ~start ~stop () : Tui_input.file_chip =
  { Tui_input.uri; name; description; path; server; label; start; stop }

let () =
  (* --- queued undo restores mentions, shifted --- *)
  let session, state = make_state () in
  let sid = Session.id session in
  let draft = "draft @explore" in
  let state =
    {
      state with
      input =
        {
          state.input with
          text = draft;
          cursor = String.length draft;
          mentions = [ mention Tui_input.Agent "explore" 6 14 "@explore" ];
        };
      queued =
        [
          {
            Tui_app.pending_session_id = sid;
            pending_id = "msg_q1";
            pending_text = "fix @reviewer [Image 1]";
            pending_files =
              [
                chip ~uri:"data:image/png;base64,AAA"
                  ~name:(Some "clipboard") ~label:"[Image 1]" ~start:14
                  ~stop:23 ();
              ];
            pending_mentions =
              [ mention Tui_input.Agent "reviewer" 4 13 "@reviewer" ];
            pending_delivery = Tui_app.Queue;
            pending_admitted_at = Message.now_ms ();
          };
        ];
    }
  in
  let state, _ =
    Tui_app.dispatch_command state "session.queued_prompts"
  in
  check "queued dialog open" (state.dialog <> None);
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'u', [ `Ctrl ]))
  in
  let offset = String.length draft + 2 in
  check "undo appends text"
    (state.input.text = draft ^ "\n\nfix @reviewer [Image 1]");
  check "undo keeps existing mention"
    (match state.input.mentions with
     | first :: _ -> first.name = "explore" && first.start = 6
     | [] -> false);
  check "undo restores queued mention shifted"
    (match state.input.mentions with
     | [ _; restored ] ->
         restored.name = "reviewer"
         && restored.start = 4 + offset
         && restored.stop = 13 + offset
         && restored.text = "@reviewer"
     | _ -> false);
  check "undo restores queued file shifted"
    (match state.input.files with
     | [ restored ] ->
         restored.label = "[Image 1]" && restored.start = 14 + offset
     | _ -> false);
  check "undo drains queue" (state.queued = [] && state.dialog = None);

  (* --- mentionless agent/skill/file round-trip --- *)
  let json =
    match
      Json.parse
        {|{"text":"hi","pasted":[],"agents":[{"name":"reviewer"}],"skills":[{"id":"deploy"}],"files":[{"uri":"data:image/png;base64,AAA","name":"a.png","description":"shot"},{"uri":"file:///srv/b.png","mention":{"start":3,"end":12,"text":"[Image 1]"},"name":"b.png"}]}|}
    with
    | Ok json -> json
    | Error _ -> failwith "par306: fixture parse"
  in
  let entry =
    match Prompt_attach.entry_of_json json with
    | Some entry -> entry
    | None -> failwith "par306: entry_of_json"
  in
  check "mentionless agent kept"
    (List.exists
       (fun (m : Tui_input.mention) ->
         m.kind = Tui_input.Agent && m.name = "reviewer" && m.text = "")
       entry.mentions);
  check "mentionless skill kept"
    (List.exists
       (fun (m : Tui_input.mention) ->
         m.kind = Tui_input.Skill && m.name = "deploy" && m.text = "")
       entry.mentions);
  check "file description kept"
    (match entry.files with
     | first :: _ -> first.description = Some "shot" && first.label = ""
     | [] -> false);
  check "server file origin defaults empty"
    (match entry.files with
     | [ _; second ] -> second.server = Some ""
     | _ -> false);
  let written = Json.to_string (Prompt_attach.entry_to_json entry) in
  check "written agent has no mention"
    (contains written {|"agents":[{"name":"reviewer"}]|});
  check "written skill has no mention"
    (contains written {|"skills":[{"id":"deploy"}]|});
  check "written mentionless file has no mention"
    (contains written
       {|{"uri":"data:image/png;base64,AAA","name":"a.png","description":"shot"}|});
  check "written server file keeps origin field"
    (contains written {|"server":""|});
  (* submit payload shapes *)
  (match Prompt_attach.agents_json entry.mentions with
   | [ Message.Object fields ] ->
       check "submit agent mentionless"
         (List.assoc_opt "name" fields = Some (Message.String "reviewer")
         && List.assoc_opt "mention" fields = None)
   | _ -> failwith "par306: agents_json shape");
  (match Prompt_attach.skills_json entry.mentions with
   | [ Message.Object fields ] ->
       check "submit skill mentionless"
         (List.assoc_opt "id" fields = Some (Message.String "deploy")
         && List.assoc_opt "mention" fields = None)
   | _ -> failwith "par306: skills_json shape");
  (match Prompt_attach.files_json entry.files with
   | Some [ Message.Object first; Message.Object second ] ->
       check "submit file description, no mention/path/server"
         (List.assoc_opt "description" first
          = Some (Message.String "shot")
         && List.assoc_opt "mention" first = None
         && List.assoc_opt "path" first = None
         && List.assoc_opt "server" second = None
         && List.assoc_opt "mention" second <> None)
   | _ -> failwith "par306: files_json shape");

  (* --- label reuse metadata is [name, description] --- *)
  let existing =
    chip ~uri:"data:image/png;base64,AAA" ~name:(Some "a.png")
      ~description:(Some "one") ~label:"[Image 1]" ~start:0 ~stop:9 ()
  in
  check "same name+description reuses label"
    (Prompt_attach.label_for ~name:"a.png" ~description:"one"
       [ existing ] existing.uri
     = Some "[Image 1]");
  check "different description gets a new label"
    (Prompt_attach.label_for ~name:"a.png" ~description:"two"
       [ existing ] existing.uri
     = Some "[Image 2]");
  check "no description differs from described"
    (Prompt_attach.label_for ~name:"a.png" [ existing ] existing.uri
     = Some "[Image 2]");

  (* --- persistablePrompt server origin --- *)
  let dir = Filename.temp_file "par306" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let server_chip server =
    chip ~uri:"file:///srv/b.png" ~name:(Some "b.png") ~server
      ~label:"[Image 1]" ~start:0 ~stop:9 ()
  in
  let entry_of files : Tui_input.history_entry =
    {
      Tui_input.text = "hi";
      mode = Tui_input.Normal;
      pasted = [];
      mentions = [];
      files;
    }
  in
  let kept =
    Prompt_attach.persistable_entry ~server:"http://host:4096" dir
      (entry_of [ server_chip None ])
  in
  check "persistable records current origin"
    (match kept.files with
     | [ f ] -> f.server = Some "http://host:4096"
     | _ -> false);
  let kept =
    Prompt_attach.persistable_entry ~server:"http://host:4096" dir
      (entry_of [ server_chip (Some "http://other:1") ])
  in
  check "persistable keeps recalled origin"
    (match kept.files with
     | [ f ] -> f.server = Some "http://other:1"
     | _ -> false);
  let kept =
    Prompt_attach.persistable_entry ~server:"http://host:4096" dir
      (entry_of
         [
           chip ~uri:"file:///tmp/a.png" ~path:(Some "/tmp/a.png")
             ~label:"[Image 1]" ~start:0 ~stop:9 ();
         ])
  in
  check "local file gets no server"
    (match kept.files with [ f ] -> f.server = None | _ -> false);

  (* --- paste: ANSI-wrapped path attaches (main + mini) --- *)
  let png = Filename.concat dir "shot.png" in
  let oc = open_out_bin png in
  output_string oc "\137PNG\r\n\026\n";
  close_out oc;
  let _session, state = make_state () in
  let state, _ =
    Tui_app.step_input state
      (Tui_input.Paste ("\027[31m" ^ png ^ "\027[0m"))
  in
  check "main paste ANSI path attaches"
    (List.length state.input.files = 1
    && contains state.input.text "[Image 1]");
  let mini = Mini.create (Session.create "ses_par306") in
  let mini = Mini.paste_text mini ("\027[31m" ^ png ^ "\027[0m\r\n") in
  check "mini paste ANSI path attaches"
    (List.length mini.Mini.attachments = 1
    && contains mini.Mini.input "[Image 1]");
  let mini = Mini.create (Session.create "ses_par306b") in
  let mini = Mini.paste_text mini "\027[31mhello\027[0m\r\nworld" in
  check "mini paste plain text strips ANSI"
    (mini.Mini.input = "hello\nworld");

  (* --- QueuedPromptDock hover + click --- *)
  let session, state = make_state () in
  let sid = Session.id session in
  let state =
    {
      state with
      queued =
        [
          {
            Tui_app.pending_session_id = sid;
            pending_id = "msg_q9";
            pending_text = "later task";
            pending_files = [];
            pending_mentions = [];
            pending_delivery = Tui_app.Queue;
            pending_admitted_at = Message.now_ms ();
          };
        ];
    }
  in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  let dock_y =
    let rec go y = function
      | [] -> failwith "par306: dock not rendered"
      | line :: rest ->
          if contains line "1 queued" then y else go (y + 1) rest
    in
    go 0 lines
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Drag, (10, dock_y), []))
  in
  check "dock hover" state.queued_hovered;
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Drag, (10, 0), []))
  in
  check "dock hover clears" (not state.queued_hovered);
  let state, _ =
    Tui_app.step_term_event state
      (`Mouse (`Press `Left, (10, dock_y), []))
  in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Release, (10, dock_y), []))
  in
  check "dock click opens queued dialog"
    (match state.dialog with
     | Some (Tui_app.Queued_prompts, _) -> true
     | _ -> false);
  print_endline "par306 ok"
