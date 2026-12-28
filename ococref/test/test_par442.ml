(* par442: composer/home parity vs opencode v2.6.6 (read as text
   only).

   - component/prompt/local-attachment.ts decodeFileURL runs
     decodeURIComponent on the pathname, which throws when the
     percent-decoded bytes are not valid UTF-8, so such a paste
     keeps its text instead of naming a file with those bytes.
   - The same file looks attachments up by
     mimeTypes[path.extname(file).toLowerCase()] and readKept-
     Attachments falls back to video/<extname.slice(1).toLowerCase()>:
     node:path extname splits only on the platform separator (a
     POSIX backslash is an ordinary filename character, so
     a.png-backslash does not attach), a ".." component has no
     extension, and toLowerCase is full Unicode. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par442: " ^ name)

let () =
  let decode = Prompt_attach.decode_file_url in
  check "valid utf8 percent decodes"
    (decode "file:///p/caf%C3%A9.png" = Some "/p/caf\xc3\xa9.png");
  check "replacement char percent decodes"
    (decode "file:///p/%EF%BF%BD.png" = Some "/p/\xef\xbf\xbd.png");
  check "%FF rejected" (decode "file:///p/%FF.png" = None);
  check "overlong %C0%AF rejected" (decode "file:///p/%C0%AF.png" = None);
  check "surrogate %ED%A0%80 rejected"
    (decode "file:///p/%ED%A0%80.png" = None);
  check "truncated sequence rejected" (decode "file:///p/%E2%82.png" = None);
  check "lone continuation rejected" (decode "file:///p/%80.png" = None);
  check "invalid keeps pasted text"
    (Prompt_attach.normalize_filepath "file:///p/%FF.png"
    = "file:///p/%FF.png");
  check "invalid list entry keeps text"
    (Prompt_attach.parse_filepaths "file:///p/%FF.png file:///p/a.png"
    = [ "file:///p/%FF.png"; "/p/a.png" ]);

  let ext = Prompt_attach.extension_of_path in
  check "plain extension" (ext "a.PNG" = ".png");
  check "trailing slash keeps extension" (ext "a.png/" = ".png");
  check "dotfile has none" (ext ".png" = "");
  check "dotdot component has none" (ext ".." = "" && ext "x/.." = "");
  check "dotdot with trailing slash has none" (ext "x/../" = "");
  check "three dots is an extension" (ext "..." = ".");
  check "dotdot prefix keeps extension" (ext "..png" = ".png");
  if not Platform.is_windows then begin
    check "posix backslash is not a separator" (ext "a.png\\" = ".png\\");
    check "posix backslash inside extension" (ext "a.b\\c" = ".b\\c");
    check "trailing backslash does not attach"
      (Prompt_attach.mime_of_path "a.png\\" = None
      && not (Prompt_attach.may_attach "a.png\\"))
  end;
  (* U+0130 folds to i + combining dot above, U+212A to k *)
  check "extension full-unicode lowercase"
    (ext "a.\xc4\xb0MG" = ".i\xcc\x87mg" && ext "a.\xe2\x84\xaa" = ".k");

  (* readKeptAttachments fallback: video/<extname.slice(1).toLowerCase()> *)
  let dir = Filename.temp_file "par442" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let kept name =
    let path = Filename.concat dir name in
    let oc = open_out_bin path in
    output_string oc "x";
    close_out oc;
    let chip : Tui_input.file_chip =
      {
        uri = "file://" ^ path;
        name = None;
        description = None;
        path = Some path;
        server = None;
        label = "[Video 1]";
        start = 0;
        stop = 9;
      }
    in
    Prompt_attach.kept_uri chip
  in
  check "kept fallback unicode lowercase"
    (kept "clip.\xc4\xb0MG" = Some "data:video/i\xcc\x87mg;base64,eA==");
  check "kept fallback kelvin"
    (kept "clip.\xe2\x84\xaaEL" = Some "data:video/kel;base64,eA==");
  check "kept known image type"
    (kept "clip.PNG" = Some "data:image/png;base64,eA==");
  print_endline "par442 ok"
