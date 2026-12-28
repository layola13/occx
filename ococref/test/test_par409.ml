(* par409: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: core/src/git.ts diffGroup,
   core/src/vcs/patch.ts, core/src/plugin/vcs/git.ts files(),
   tui util/form.ts + routes/session/form.tsx,
   mini/form.shared.ts; sidebar context/limit/mcp/todo/footer,
   diff-viewer image/file-menu/tree utils and mini
   verbosity/session/catalog/prompt shared rescanned without a
   further change).

   Gaps fixed:
   - diff patch loads pass -c core.quotepath=false (git.ts
     diffGroup), so a non-ASCII path stays unquoted in the
     patch headers instead of octal-escaped.
   - parse_patch decodes git's quoted header paths
     (vcs/patch.ts parseQuotedPath/fileFromGitHeader): a tab in
     the name still quotes even with quotepath off, in
     diff --git, ---/+++, Binary files and rename/copy lines;
     only the Binary form strips the " differ" suffix, a real
     path may end in " differ".
   - diff rows sort by file with localeCompare (git.ts
     files()), so "a_b" precedes "a-b" in ICU punctuation
     order, not byte order.
   - form initial values and replies are Object.fromEntries
     (util/form.ts formInitialValues, form.tsx reply,
     mini formAnswer): a repeated field key keeps its first
     position and takes the last default, and integer-like
     keys order numerically before string keys, in both the
     session form and mini. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par409: " ^ name)

let check_files name expected files =
  let actual =
    List.map (fun (f : Tui_feature.diff_file) -> f.file) files
  in
  if actual <> expected then
    failwith
      (Printf.sprintf "par409: %s: expected [%s], got [%s]" name
         (String.concat "; " expected)
         (String.concat "; " actual))

let () =
  (* --- quoted header paths (vcs/patch.ts) --- *)
  let files =
    Tui_feature.parse_patch
      "diff --git \"a/tab\\tname.txt\" \"b/tab\\tname.txt\"\n\
       index 111..222 100644\n\
       --- \"a/tab\\tname.txt\"\n\
       +++ \"b/tab\\tname.txt\"\n\
       @@ -1 +1 @@\n\
       -old\n\
       +new\n"
  in
  check_files "quoted tab path decodes" [ "tab\tname.txt" ] files;
  let files =
    Tui_feature.parse_patch
      "diff --git \"a/bin\\tname.bin\" \"b/bin\\tname.bin\"\n\
       index 111..222 100644\n\
       Binary files \"a/bin\\tname.bin\" and \"b/bin\\tname.bin\" differ\n"
  in
  check_files "quoted binary path decodes" [ "bin\tname.bin" ] files;
  let files =
    Tui_feature.parse_patch
      "diff --git a/x differ b/x differ\n\
       --- a/x differ\n\
       +++ b/x differ\n\
       @@ -1 +1 @@\n\
       -old\n\
       +new\n"
  in
  check_files "path ending in differ kept" [ "x differ" ] files;
  let files =
    Tui_feature.parse_patch
      "diff --git a/old.txt \"b/new\\tname.txt\"\n\
       similarity index 90%\n\
       rename from old.txt\n\
       rename to \"new\\tname.txt\"\n\
       --- a/old.txt\n\
       +++ \"b/new\\tname.txt\"\n\
       @@ -1 +1 @@\n\
       -old\n\
       +new\n"
  in
  check_files "quoted rename target decodes" [ "new\tname.txt" ] files;
  let files =
    Tui_feature.parse_patch
      "--- \"a/quo\\\"te.txt\"\n\
       +++ \"b/quo\\\"te.txt\"\n\
       @@ -1 +1 @@\n\
       -old\n\
       +new\n"
  in
  check_files "quoted quote path decodes" [ "quo\"te.txt" ] files;

  (* --- real repo: quotepath off + localeCompare row order --- *)
  let dir = Filename.temp_file "par409" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let sh cmd =
    ignore
      (Sys.command (Printf.sprintf "cd %s && %s" (Filename.quote dir) cmd))
  in
  let write name body =
    let oc = open_out_bin (Filename.concat dir name) in
    output_string oc body;
    close_out oc
  in
  sh
    "git init -q -b main && git config user.email t@t && git config \
     user.name t";
  write "café.txt" "one\n";
  write "tab\tname.txt" "one\n";
  sh "git add . && git commit -qm base";
  write "café.txt" "two\n";
  write "tab\tname.txt" "two\n";
  write "a-b.txt" "new\n";
  write "a_b.txt" "new\n";
  write "naïve.txt" "new\n";
  let files, detail =
    Tui_data.diff_files_of_source ~directory:dir ~mode:"working" ()
  in
  check "working detail" (detail = Some "vs HEAD");
  check_files "non-ascii names unquoted, locale order"
    [ "a_b.txt"; "a-b.txt"; "café.txt"; "naïve.txt"; "tab\tname.txt" ]
    files;
  ignore (Sys.command ("rm -rf " ^ Filename.quote dir));

  (* --- form duplicate keys: Object.fromEntries --- *)
  let field key default =
    Form_present.make_field ~key ~default:(Json.String default) "string"
  in
  let view =
    Form_present.create_view ~title:"T"
      ~fields:
        [
          field "10" "ten";
          field "k" "first";
          field "2" "two";
          field "k" "last";
          field "a" "aye";
        ]
  in
  check "session form last default wins"
    (Form_present.answer_of view "k" = Some (Json.String "last"));
  check "session form reply dedupes and orders integer keys"
    (Form_present.reply_answers view
     = [
         ("2", Json.String "two");
         ("10", Json.String "ten");
         ("k", Json.String "last");
         ("a", Json.String "aye");
       ]);
  let custom_field default =
    Form_present.make_field ~key:"c" ~custom:true
      ~options:[ ("x", "X", None) ]
      ~default:(Json.String default) "string"
  in
  let view =
    Form_present.create_view ~title:"T"
      ~fields:[ custom_field "first"; custom_field "last" ]
  in
  check "session form custom last default wins"
    (Form_present.custom_input view (custom_field "ignored") = "last");

  let mini_field key default =
    Mini_service.form_field ~key
      ~default:(Mini_service.Str default)
      Mini_service.F_string
  in
  let form : Mini_service.form =
    {
      id = "frm_par409";
      session_id = "ses_par409";
      fields =
        [
          mini_field "10" "ten";
          mini_field "k" "first";
          mini_field "2" "two";
          mini_field "k" "last";
          mini_field "a" "aye";
        ];
    }
  in
  let state = Mini_service.form_create form in
  check "mini form last default wins"
    (List.assoc_opt "k" state.answers = Some (Mini_service.Str "last"));
  check "mini form answer dedupes and orders integer keys"
    (Mini_service.form_answer form state
     = Some
         [
           ("2", Mini_service.Str "two");
           ("10", Mini_service.Str "ten");
           ("k", Mini_service.Str "last");
           ("a", Mini_service.Str "aye");
         ])
