(* par438: composer/home parity vs opencode v2.6.6 (read as text
   only).

   - component/prompt/index.tsx draftMedia eligibility tests
     [file.path] for JS truthiness: an empty-string path is no
     local path, so a remote image chip carrying one gets no
     draft tile (and the palette gate stays closed).
   - prompt/stash.tsx compares entries with Node
     isDeepStrictEqual (signal equals and remove's
     findLastIndex): -0 and 0 differ, in the timestamp and in
     numbers inside the prompt, so a row held from before
     another terminal rewrote -0 as 0 no longer matches. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par438: " ^ name)

let () =
  let session = Session.create_new ~title:"par438" () in
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let base = Tui_app.create ~width:100 ~height:30 tui in
  let state_with_files files =
    {
      base with
      Tui_app.input = { base.Tui_app.input with Tui_input.files };
      screens =
        {
          base.Tui_app.screens with
          Tui_screens.experiments_flag_enabled =
            (fun name -> name = "rich_media");
        };
    }
  in
  let chip ?name ?path label uri : Tui_input.file_chip =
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
  in
  (* --- draftMedia: empty path is falsy --- *)
  let remote =
    chip ~name:"pic.png" ~path:"" "[Image 1]"
      "https://example.invalid/pic.png"
  in
  check "empty path gets no draft tile"
    (Tui_app.draft_media (state_with_files [ remote ]) = []);
  check "empty path keeps palette gate closed"
    (not
       (Tui_app.palette_has_media_attachments
          (state_with_files [ remote ])));
  let local =
    chip ~name:"pic.png" ~path:"/tmp/pic.png" "[Image 1]"
      "https://example.invalid/pic.png"
  in
  check "nonempty path still gets a draft tile"
    (List.length (Tui_app.draft_media (state_with_files [ local ]))
     = 1);
  check "nonempty path opens palette gate"
    (Tui_app.palette_has_media_attachments (state_with_files [ local ]));

  (* --- stash: isDeepStrictEqual distinguishes -0 from 0 --- *)
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par438-%d" (Unix.getpid ()))
  in
  Tui_effects.mkdir_p tmp;
  let write path text =
    let channel = open_out_bin path in
    output_string channel text;
    close_out channel
  in
  let only_entry text =
    match Tui_data.parse_stash text with
    | [ entry ] -> entry
    | _ -> failwith "par438: one stash entry"
  in
  (* timestamp -0 held by the dialog, file rewritten to 0 *)
  let stash = Filename.concat tmp "prompt-stash.jsonl" in
  write stash
    "{\"prompt\":{\"text\":\"x\",\"pasted\":[]},\"timestamp\":0}\n";
  let held =
    only_entry
      "{\"prompt\":{\"text\":\"x\",\"pasted\":[]},\"timestamp\":-0}\n"
  in
  check "parsed -0 keeps its sign" (Float.sign_bit held.timestamp_ms);
  let removed, entries = Tui_data.stash_remove_entry ~path:stash held in
  check "-0 timestamp does not remove the 0 entry"
    (removed = None && List.length entries = 1);
  let held_zero =
    only_entry
      "{\"prompt\":{\"text\":\"x\",\"pasted\":[]},\"timestamp\":0}\n"
  in
  let removed, entries =
    Tui_data.stash_remove_entry ~path:stash held_zero
  in
  check "0 timestamp still removes its entry"
    (removed <> None && entries = []);
  (* a -0 inside the prompt likewise differs from 0 *)
  write stash
    "{\"prompt\":{\"text\":\"y\",\"pasted\":[],\"future\":0},\
     \"timestamp\":7}\n";
  let held =
    only_entry
      "{\"prompt\":{\"text\":\"y\",\"pasted\":[],\"future\":-0},\
       \"timestamp\":7}\n"
  in
  let removed, entries = Tui_data.stash_remove_entry ~path:stash held in
  check "-0 prompt number does not remove the 0 entry"
    (removed = None && List.length entries = 1);
  check "stash list equality also distinguishes -0"
    (not
       (Tui_data.stash_entries_equal [ held ]
          (Tui_data.parse_stash
             "{\"prompt\":{\"text\":\"y\",\"pasted\":[],\
              \"future\":0},\"timestamp\":7}\n")));

  print_endline "par438 ok"
