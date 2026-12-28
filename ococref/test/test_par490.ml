(* par490: composer/home scan vs opencode v2.6.6
   (packages/tui/src/editor.ts openEditor, read as text only).

   openEditor passes cwd to spawn whenever it existsSync:
   `cwd: input.cwd && existsSync(input.cwd) ? input.cwd :
   process.cwd()`. An existing regular file (a project
   directory replaced by a file, say) is therefore handed to
   spawn and the editor fails to start (ENOTDIR), surfacing
   the "Failed to open editor" toast; only a missing path
   falls back to the process cwd. ococ checked Sys.is_directory
   instead, so a file cwd silently fell back and the editor
   opened in the wrong directory and replaced the draft. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par490: " ^ name)

let () =
  let dir = Filename.temp_file "par490" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let marker = Filename.concat dir "ran" in
  let script = Filename.concat dir "editor.sh" in
  let oc = open_out script in
  output_string oc
    ("#!/bin/sh\nfor last; do :; done\nprintf ran > '"
    ^ marker
    ^ "'\nprintf edited > \"$last\"\n");
  close_out oc;
  Unix.chmod script 0o755;
  let old_visual = Sys.getenv_opt "VISUAL" in
  let old_editor = Sys.getenv_opt "EDITOR" in
  Unix.putenv "VISUAL" script;
  Unix.putenv "EDITOR" "";
  let here = Sys.getcwd () in
  (* cwd exists but is a regular file: spawn fails, editor
     never runs, process cwd is untouched *)
  let file_cwd = Filename.concat dir "not-a-directory" in
  let oc = open_out file_cwd in
  output_string oc "x";
  close_out oc;
  (match Tui_input.open_editor ~cwd:file_cwd "draft" with
   | Error _ -> ()
   | Ok _ -> check "file cwd fails" false);
  check "editor did not run for file cwd" (not (Sys.file_exists marker));
  check "cwd restored after file cwd" (Sys.getcwd () = here);
  (* cwd missing: falls back to the process cwd, editor runs *)
  (match
     Tui_input.open_editor ~cwd:(Filename.concat dir "missing") "draft"
   with
   | Ok (Some "edited") -> ()
   | _ -> check "missing cwd falls back" false);
  check "editor ran for missing cwd" (Sys.file_exists marker);
  Sys.remove marker;
  (* cwd is a directory: editor runs there, as before *)
  (match Tui_input.open_editor ~cwd:dir "draft" with
   | Ok (Some "edited") -> ()
   | _ -> check "directory cwd runs" false);
  check "editor ran for directory cwd" (Sys.file_exists marker);
  check "cwd restored after directory cwd" (Sys.getcwd () = here);
  Unix.putenv "VISUAL" (Option.value old_visual ~default:"");
  Unix.putenv "EDITOR" (Option.value old_editor ~default:"");
  print_endline "par490 ok"
