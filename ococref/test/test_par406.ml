(* par406: composer/home parity vs opencode v2.6.6
   (component/prompt/local-attachment.ts resolvePastedAttachments /
   readKeptAttachments / keptVideoExtension, editor.ts openEditor;
   read as text only).

   - resolvePastedAttachments stores path.resolve(filepath): a
     pasted "./sub/../a.png" or "/tmp//sub/../a.png" keeps the
     resolved absolute path, not the pasted spelling joined to cwd.
   - readKeptAttachments reads the mime from Bun.file(path).type,
     the full extension table: a kept .heic/.bmp/.tiff image or
     .mkv/.avi video comes back under its own type, not the
     video/<ext> fallback (which only covers a type that is
     neither image/ nor video/, e.g. a kept .pdf).
   - keptVideoExtension lowercases with JS toLowerCase (full
     Unicode) and slices six characters: a subtype spelled with
     U+212A/U+0130 folds to ASCII and survives the strip, and a
     slashless type keeps only what follows its sixth character.
   - openEditor's failure names Node's exit signal: an editor
     killed by SIGUSR1 reads "Editor exited with signal SIGUSR1",
     not OCaml's abstract signal number. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par406: " ^ name)

let () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par406-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  let sub = Filename.concat dir "sub" in
  (try Unix.mkdir sub 0o755 with Unix.Unix_error _ -> ());
  let write name content =
    let path = Filename.concat dir name in
    let oc = open_out_bin path in
    output_string oc content;
    close_out oc;
    path
  in
  let png = write "a.png" "\137PNG\r\n\026\n" in
  let mp4 = write "clip.mp4" "video" in
  let here = Sys.getcwd () in
  Sys.chdir dir;
  let cwd = Sys.getcwd () in

  (* --- path.resolve on the stored attachment path --- *)
  (match Prompt_attach.resolve_pasted "./sub/../a.png" with
   | Some [ Prompt_attach.File_data { path; filename; _ } ] ->
       check "relative paste path resolved" (path = cwd ^ "/a.png");
       check "relative paste filename" (filename = "a.png")
   | _ -> check "relative paste attaches" false);
  (match Prompt_attach.resolve_pasted (dir ^ "/sub//../a.png") with
   | Some [ Prompt_attach.File_data { path; _ } ] ->
       check "absolute paste path resolved" (path = cwd ^ "/a.png")
   | _ -> check "absolute paste attaches" false);
  (match Prompt_attach.resolve_pasted ~video:true "./sub/../clip.mp4" with
   | Some [ Prompt_attach.File_data { path; uri; _ } ] ->
       check "video paste path resolved" (path = cwd ^ "/clip.mp4");
       check "video paste uri resolved"
         (uri = "file://" ^ cwd ^ "/clip.mp4")
   | _ -> check "video paste attaches" false);
  check "plain absolute path unchanged"
    (match Prompt_attach.resolve_pasted png with
     | Some [ Prompt_attach.File_data { path; _ } ] -> path = png
     | _ -> false);
  ignore mp4;
  Sys.chdir here;

  (* --- readKeptAttachments mime: Bun.file(path).type --- *)
  let kept name =
    let path = write name "x" in
    let chip : Tui_input.file_chip =
      {
        uri = "file://" ^ path;
        name = Some name;
        description = None;
        path = Some path;
        server = None;
        label = "";
        start = 0;
        stop = 0;
      }
    in
    Prompt_attach.kept_uri chip
  in
  check "kept heic mime" (kept "pic.heic" = Some "data:image/heic;base64,eA==");
  check "kept bmp mime" (kept "pic.bmp" = Some "data:image/bmp;base64,eA==");
  check "kept tiff mime"
    (kept "pic.tiff" = Some "data:image/tiff;base64,eA==");
  check "kept mkv mime"
    (kept "clip.mkv" = Some "data:video/x-matroska;base64,eA==");
  check "kept avi mime"
    (kept "clip.avi" = Some "data:video/x-msvideo;base64,eA==");
  check "kept webm mime" (kept "clip.webm" = Some "data:video/webm;base64,eA==");
  check "kept pdf falls back" (kept "doc.pdf" = Some "data:video/pdf;base64,eA==");
  check "kept unknown falls back"
    (kept "clip.xyz" = Some "data:video/xyz;base64,eA==");
  check "kept png mime unchanged"
    (kept "pic.png" = Some "data:image/png;base64,eA==");

  (* --- keptVideoExtension --- *)
  check "kelvin subtype folds to k"
    (Prompt_attach.kept_extension "video/\u{212a}ustom" = ".kustom");
  check "dotted capital I subtype folds to i"
    (Prompt_attach.kept_extension "image/\u{0130}mage" = ".image");
  check "slashless type slices six"
    (Prompt_attach.kept_extension "heic" = ".");
  check "known mime extension kept"
    (Prompt_attach.kept_extension "IMAGE/PNG" = ".png"
    && Prompt_attach.kept_extension "video/x-m4v" = ".m4v"
    && Prompt_attach.kept_extension "image/jpeg" = ".jpeg"
    && Prompt_attach.kept_extension "image/heic" = ".heic");

  (* --- openEditor signal name --- *)
  let script = write "editor.sh" "#!/bin/sh\nkill -USR1 $$\n" in
  Unix.chmod script 0o755;
  let old_visual = Sys.getenv_opt "VISUAL" in
  Unix.putenv "VISUAL" script;
  let result = Tui_input.open_editor "hi" in
  Unix.putenv "VISUAL" (Option.value old_visual ~default:"");
  check "editor signal named"
    (result = Error "Editor exited with signal SIGUSR1")
