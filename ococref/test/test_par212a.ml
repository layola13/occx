open Ocaml_opencode_lib

(* par212a: tool-output head+tail truncation, empty-stop
   continuation, read media model text. *)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let temp_dir () =
  let dir = Filename.temp_file "par212a" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  dir

let write path content =
  let oc = open_out_bin path in
  output_string oc content;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let text = really_input_string ic (in_channel_length ic) in
  close_in ic;
  text

let output_path result =
  match List.assoc_opt "outputPath" result.Tool_output.metadata with
  | Some (Json.String path) -> path
  | _ -> assert false

let only_text result =
  match result.Tool_output.content with
  | [ Tool_output.Text text ] -> text
  | _ -> assert false

let truncate_with ?max_lines ?max_bytes data content =
  let output = Tool_output.create ~data () in
  Tool_output.transform output
    (Tool_output.configure ?max_lines ?max_bytes);
  Tool_output.truncate output { Tool_output.content; metadata = [] }

(* ---------- 1. tool-output head+tail ---------- *)

let () =
  let tmp = temp_dir () in
  (* 100 lines, maxLines 10: head 5 + tail 5, lines 6-95 cut. *)
  let text =
    List.init 100 (fun i -> Printf.sprintf "line %d" (i + 1))
    |> String.concat "\n"
  in
  let result =
    truncate_with ~max_lines:10 tmp [ Tool_output.Text text ]
  in
  assert (
    List.assoc_opt "truncated" result.Tool_output.metadata
    = Some (Json.Bool true));
  let path = output_path result in
  assert (read_file path = text);
  assert (
    only_text result
    = Printf.sprintf
        "line 1\nline 2\nline 3\nline 4\nline 5\n\n\
         [lines 6-95 of 100 cut (716 bytes); full output saved to %s]\n\n\
         line 96\nline 97\nline 98\nline 99\nline 100"
        path);
  (* Under the limits: truncated false, content untouched. *)
  let result = truncate_with ~max_lines:10 tmp [ Tool_output.Text "a\nb" ] in
  assert (
    List.assoc_opt "truncated" result.Tool_output.metadata
    = Some (Json.Bool false));
  assert (only_text result = "a\nb");
  (* metadata.truncated already defined (false) returns as-is. *)
  let preset =
    {
      Tool_output.content = [ Tool_output.Text text ];
      metadata = [ ("truncated", Json.Bool false) ];
    }
  in
  let output = Tool_output.create ~data:tmp () in
  Tool_output.transform output (Tool_output.configure ~max_lines:10);
  assert (Tool_output.truncate output preset = preset);
  (* Save failure: <data>/tool-output is a regular file. The note
     carries the error's first line and there is no outputPath. *)
  let blocked = temp_dir () in
  write (Filename.concat blocked "tool-output") "not a directory";
  let result =
    truncate_with ~max_lines:1 blocked [ Tool_output.Text "a\nb\nc" ]
  in
  assert (
    List.assoc_opt "truncated" result.Tool_output.metadata
    = Some (Json.Bool true));
  assert (List.assoc_opt "outputPath" result.Tool_output.metadata = None);
  let shown = only_text result in
  assert (
    contains shown
      "a\n\n[lines 2-3 of 3 cut (3 bytes); full output could not be saved: ");
  assert (not (contains shown "full output saved to"));
  (* Byte limit on one long line: head 500 a's, tail 500 b's. *)
  let text = String.make 3000 'a' ^ String.make 3000 'b' in
  let result =
    truncate_with ~max_bytes:1000 tmp [ Tool_output.Text text ]
  in
  assert (
    only_text result
    = Printf.sprintf "%s\n\n[part of line 1 of 1 cut (5 KB); full output \
                      saved to %s]\n\n%s"
        (String.make 500 'a') (output_path result) (String.make 500 'b'));
  (* UTF-8 characters are never split at either cut. *)
  let repeat s n = String.concat "" (List.init n (fun _ -> s)) in
  let result =
    truncate_with ~max_bytes:100 tmp
      [ Tool_output.Text (repeat "✓" 1000) ]
  in
  assert (
    only_text result
    = Printf.sprintf "%s\n\n[part of line 1 of 1 cut (3 KB); full output \
                      saved to %s]\n\n%s"
        (repeat "✓" 16) (output_path result) (repeat "✓" 16));
  let result =
    truncate_with ~max_bytes:100 tmp
      [ Tool_output.Text (repeat "😀" 1000) ]
  in
  assert (
    only_text result
    = Printf.sprintf "%s\n\n[part of line 1 of 1 cut (4 KB); full output \
                      saved to %s]\n\n%s"
        (repeat "😀" 12) (output_path result) (repeat "😀" 12));
  (* Zero limits: only the cut note remains. *)
  let result =
    truncate_with ~max_lines:0 ~max_bytes:0 tmp
      [ Tool_output.Text "hello\nworld" ]
  in
  assert (
    only_text result
    = Printf.sprintf
        "[lines 1-2 of 2 cut (11 bytes); full output saved to %s]"
        (output_path result));
  (* formatSize: 1 byte, 1024 KB at exactly 1 MiB cut, x.x MB. *)
  let result = truncate_with ~max_bytes:2 tmp [ Tool_output.Text "abc" ] in
  assert (contains (only_text result) "cut (1 byte);");
  let result =
    truncate_with ~max_bytes:1000 tmp
      [ Tool_output.Text (String.make (1024 * 1024 + 1000) 'a') ]
  in
  assert (contains (only_text result) "cut (1024 KB);");
  let result =
    truncate_with ~max_bytes:1000 tmp
      [ Tool_output.Text (String.make 3_000_000 'a') ]
  in
  assert (contains (only_text result) "cut (2.9 MB);");
  (* File parts stay in place; the merged text takes the first
     text part's position and the other text parts are dropped.
     Text parts join with a line break in the retained file. *)
  let file_part name =
    Tool_output.File
      (Json.Object [ ("type", Json.String "file"); ("name", Json.String name) ])
  in
  let big = String.make 3000 'a' ^ String.make 3000 'b' in
  let result =
    truncate_with ~max_bytes:1000 tmp
      [
        file_part "before";
        Tool_output.Text big;
        file_part "after";
        Tool_output.Text "more";
      ]
  in
  (match result.Tool_output.content with
  | [ Tool_output.File _; Tool_output.Text shown; Tool_output.File _ ] ->
      assert (contains shown (String.make 500 'a'));
      (* the joined tail ends in the second text part *)
      assert (contains shown "\nmore")
  | _ -> assert false);
  assert (read_file (output_path result) = big ^ "\nmore");
  (* No text part: the preview is appended after the file part. *)
  let result =
    truncate_with ~max_bytes:(-1) tmp [ file_part "only" ]
  in
  (match result.Tool_output.content with
  | [ Tool_output.File _; Tool_output.Text shown ] ->
      assert (contains shown "cut (0 bytes);")
  | _ -> assert false)

(* ---------- 2. empty-stop continue ---------- *)

let finish_turn events =
  events
  @ [
      Turn.Finish
        {
          finish = { reason = Turn.Stop; detail = None; raw = None };
          usage = None;
          native = None;
        };
    ]

let text_turn text =
  finish_turn
    [
      Turn.Text_start { id = "t1"; native = None };
      Turn.Text_delta { id = "t1"; text; native = None };
      Turn.Text_end { id = "t1"; text = Some text; native = None };
    ]

let reasoning_turn =
  finish_turn
    [
      Turn.Reasoning_start { id = "r1"; native = None };
      Turn.Reasoning_delta { id = "r1"; text = "thinking"; native = None };
      Turn.Reasoning_end { id = "r1"; text = Some "thinking"; native = None };
    ]

let scripted turns =
  let queue = ref turns in
  let requests = ref [] in
  let provider (request : Session_runner.request) =
    requests := request :: !requests;
    match !queue with
    | turn :: rest ->
        queue := rest;
        Ok turn
    | [] -> assert false
  in
  (provider, requests)

let make_runner provider =
  let store = Session_store.create_store () in
  let agents = Agent.registry_of (Agent.builtins ~home:"/home/test" ()) in
  let runner =
    Session_runner.create ~store ~agents ~cwd:(Sys.getcwd ()) ~provider
      ~sleep_ms:(fun _ -> ()) ()
  in
  let session =
    match Session_store.create store () with
    | Ok session -> session
    | Error _ -> assert false
  in
  (runner, session)

let types session = List.map Message.type_name (Session.history session)

let synthetic_texts session =
  Session.history session
  |> List.filter_map (function
       | Message.Synthetic { text; _ } -> Some text
       | _ -> None)

let () =
  (* has_visible_output: reasoning / whitespace do not count, a
     tool call does. *)
  assert (
    not
      (Session_runner.has_visible_output
         [
           Message.Reasoning
             {
               text = "thinking";
               native = None;
               time_created = None;
               time_completed = None;
             };
         ]));
  assert (
    not
      (Session_runner.has_visible_output
         [ Message.Text { text = "  \n\t "; native = None } ]));
  assert (
    Session_runner.has_visible_output
      [ Message.Text { text = " x "; native = None } ]);
  assert (
    Session_runner.has_visible_output
      [
        Message.Tool
          {
            id = "call1";
            name = "read";
            executed = None;
            native = None;
            state = Message.Streaming { input = "" };
            time_created = 0L;
            time_ran = None;
            time_completed = None;
          };
      ]);
  (* Reasoning-only stop continues behind the synthetic prompt,
     same step, then the visible response succeeds. *)
  let provider, requests = scripted [ reasoning_turn; text_turn "done" ] in
  let runner, session = make_runner provider in
  (match
     Session_runner.prompt runner ~session_id:(Session.id session) "go"
   with
  | Ok Session_runner.Succeeded -> ()
  | _ -> assert false);
  assert (types session = [ "user"; "assistant"; "synthetic"; "assistant"; "idle" ]);
  assert (synthetic_texts session = [ Session_runner.empty_stop_text ]);
  assert (
    Session_runner.empty_stop_text
    = "Your previous response had no visible output. Continue and produce \
       a visible response.");
  (* The continuation request carries the synthetic in history. *)
  (match !requests with
  | second :: _ ->
      assert (
        List.exists
          (function
            | Message.Synthetic { text; _ } ->
                text = Session_runner.empty_stop_text
            | _ -> false)
          second.Session_runner.history)
  | [] -> assert false);
  (* Whitespace-only stop continues the same way. *)
  let provider, _ = scripted [ text_turn "  \n\t "; text_turn "done" ] in
  let runner, session = make_runner provider in
  (match
     Session_runner.prompt runner ~session_id:(Session.id session) "go"
   with
  | Ok Session_runner.Succeeded -> ()
  | _ -> assert false);
  assert (List.length (synthetic_texts session) = 1);
  (* Three empty stops in a row fail empty-response after exactly
     two synthetic continuations. *)
  let provider, _ =
    scripted [ reasoning_turn; reasoning_turn; reasoning_turn ]
  in
  let runner, session = make_runner provider in
  (match
     Session_runner.prompt runner ~session_id:(Session.id session) "go"
   with
  | Ok (Session_runner.Failed error) ->
      assert (error.Message.type_ = "empty-response");
      assert (
        error.Message.message
        = "Response remained empty after two continuations")
  | _ -> assert false);
  assert (List.length (synthetic_texts session) = 2);
  assert (
    types session
    = [
        "user";
        "assistant";
        "synthetic";
        "assistant";
        "synthetic";
        "assistant";
        "idle";
      ]);
  (* A new prompt resets the streak: two empties, a visible reply,
     then another empty on the next prompt still continues. *)
  let provider, _ =
    scripted
      [
        reasoning_turn;
        reasoning_turn;
        text_turn "done";
        reasoning_turn;
        text_turn "again";
      ]
  in
  let runner, session = make_runner provider in
  (match
     Session_runner.prompt runner ~session_id:(Session.id session) "go"
   with
  | Ok Session_runner.Succeeded -> ()
  | _ -> assert false);
  (match
     Session_runner.prompt runner ~session_id:(Session.id session) "more"
   with
  | Ok Session_runner.Succeeded -> ()
  | _ -> assert false);
  assert (List.length (synthetic_texts session) = 3)

(* ---------- 3. read media model text ---------- *)

let () =
  let media mime =
    Tool_read.Media { mime; name = "f"; uri = ""; bytes = "" }
  in
  assert (
    Tool_read.to_model_content ~path:"x.png" ~offset:None
      (media "image/png")
    = "Image read successfully: x.png [image/png]");
  assert (
    Tool_read.to_model_content ~path:"doc.pdf" ~offset:None
      (media "application/pdf")
    = "PDF read successfully: doc.pdf [application/pdf]");
  assert (
    Tool_read.to_model_content ~path:"a.mp3" ~offset:None
      (media "audio/mpeg")
    = "Audio read successfully: a.mp3 [audio/mpeg]")
