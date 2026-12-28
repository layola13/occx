(* par402: composer/home parity vs opencode v2.6.6
   (prompt/directory-completion.ts directoryAutocompleteMatches,
   prompt/reference-completion.ts listReferenceEntries,
   component/prompt/index.tsx draftMedia; read as text only).

   - directory/reference completion lowercases with JS
     String.prototype.toLowerCase, which is full Unicode: an
     Armenian/Cherokee/Georgian/Greek-Extended/Deseret directory
     or reference entry matches a lowercase query. The local
     partial table (Latin/Greek/Cyrillic/fullwidth only) left
     those scripts unfolded, so the rows never matched.
   - draftMedia mime is /^data:([^;,]+)/ on the uri: a bare
     "data:image/png" still yields image/png, while "data:,x"
     and "data:;base64,x" do not match and fall back to
     mediaMime(file.path ?? file.uri). Splitting on the first
     ; or , gave "" for all three, dropping the tile.
   - draftMedia locality is file.uri.startsWith("file:"),
     case-sensitive: FILE:///... is not a local file tile.
   - the draft tile id is `draft:${mention?.text ?? index}`:
     the mention text alone, or the index alone. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par402: " ^ name)

let () =
  (* --- full-Unicode toLowerCase --- *)
  check "armenian lowercase"
    (Tui_input.lowercase_unicode "ԱՐՄԵՆ" = "արմեն");
  check "cherokee lowercase"
    (Tui_input.lowercase_unicode "ᎠᎡᎢ" = "ꭰꭱꭲ");
  check "georgian lowercase"
    (Tui_input.lowercase_unicode "ᲐᲑ" = "აბ");
  check "greek extended lowercase"
    (Tui_input.lowercase_unicode "ᾈᾉ" = "ᾀᾁ");
  check "deseret lowercase"
    (Tui_input.lowercase_unicode "𐐀𐐁" = "𐐨𐐩");
  check "dotted capital I" (Tui_input.lowercase_unicode "İ" = "i̇");
  check "final sigma kept"
    (Tui_input.lowercase_unicode "ΟΣ" = "ος"
    && Tui_input.lowercase_unicode "ΟΣΑ" = "οσα");
  check "directory match armenian"
    (Tui_input.directory_matches "ԱՐՄԵՆ" "արմ");
  check "directory match cherokee"
    (Tui_input.directory_matches "ᎠᎡᎢx" "ꭰꭱ");
  check "directory no false armenian match"
    (not (Tui_input.directory_matches "ԱՐՄ" "աբ"));

  (* --- reference leaf substring, both sides lowered --- *)
  let reference =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:"@alias" ~is_directory:true ~server_path:"/refs/alias"
      "alias"
  in
  let entry value =
    Tui_input.completion_option ~kind:Tui_input.OReference
      ~display:value ~server_path:("/refs/" ^ value) value
  in
  let candidates =
    {
      Tui_input.no_candidates with
      references = [ reference ];
      files = [ entry "alias/ԱՐՄԵՆ.md"; entry "alias/other.md" ];
    }
  in
  let values text =
    let input =
      Tui_input.refresh_autocomplete (Tui_input.of_text text) candidates
    in
    match input.Tui_input.autocomplete with
    | Some ac ->
        List.map
          (fun (o : Tui_input.completion_option) -> o.value)
          ac.options
    | None -> []
  in
  check "reference leaf lowercase query"
    (values "@alias/արմ" = [ "alias/ԱՐՄԵՆ.md" ]);
  check "reference leaf uppercase query"
    (values "@alias/ԱՐՄ" = [ "alias/ԱՐՄԵՆ.md" ]);

  (* --- draftMedia --- *)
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
  let session = Session.create_new ~title:"Par402" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let base = Tui_app.create ~width:100 ~height:30 tui in
  let state_with files =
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
  let media files = Tui_app.draft_media (state_with files) in
  (* bare data: mime, no ;base64, tail *)
  (match media [ chip "[Image 1]" "data:image/png" ] with
   | [ item ] ->
       check "bare data mime" (item.Tui_screens.mime = "image/png");
       check "bare data kind"
         (item.Tui_screens.kind = Tui_screens.Media_image);
       check "draft id is mention text"
         (item.Tui_screens.media_id = "draft:[Image 1]")
   | _ -> check "bare data tile present" false);
  (* data:,x does not match the regex: mediaMime(path) *)
  (match
     media [ chip ~path:"/tmp/pic.png" "" "data:,x" ]
   with
   | [ item ] ->
       check "data:, fallback mime"
         (item.Tui_screens.mime = "image/png");
       check "draft id is index alone"
         (item.Tui_screens.media_id = "draft:0")
   | _ -> check "data:, tile present" false);
  (* data:;base64,x does not match either *)
  (match
     media
       [ chip ~path:"/tmp/clip.mp4" "[Video 1]" "data:;base64,AAAA" ]
   with
   | [ item ] ->
       check "data:; fallback mime"
         (item.Tui_screens.mime = "video/mp4");
       check "data:; kind video"
         (item.Tui_screens.kind = Tui_screens.Media_video)
   | _ -> check "data:; tile present" false);
  (* FILE: is not local; file: is *)
  check "FILE: not a draft tile"
    (media [ chip ~name:"pic.png" "[Image 1]" "FILE:///tmp/pic.png" ]
     = []);
  (match
     media [ chip ~name:"pic.png" "[Image 1]" "file:///tmp/pic.png" ]
   with
   | [ item ] ->
       check "file: mime from uri" (item.Tui_screens.mime = "image/png")
   | _ -> check "file: tile present" false);
  (* index counts every deduplicated file, tile or not *)
  (match
     media
       [
         chip ~name:"pic.png" "[Image 1]" "FILE:///tmp/pic.png";
         chip "" "data:video/mp4;base64,AAAA";
       ]
   with
   | [ item ] ->
       check "draft id index counts skipped files"
         (item.Tui_screens.media_id = "draft:1")
   | _ -> check "video tile present" false);
  (* the palette gate mirrors draftMedia *)
  check "palette gate bare data"
    (Tui_app.palette_has_media_attachments
       (state_with [ chip "[Image 1]" "data:image/png" ]));
  check "palette gate FILE: closed"
    (not
       (Tui_app.palette_has_media_attachments
          (state_with
             [ chip ~name:"pic.png" "[Image 1]" "FILE:///tmp/pic.png" ])))
