(* par537: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   mini/footer.prompt.tsx files memo, cli-rs mini prompt/
   complete.rs files(), util/diff.ts splitAddedPatch/
   splitPatchHunks, util/form.ts formInitialValues/
   formToggleMultiselect/formSetMultiselectCustom,
   feature-plugins/sidebar/{mcp,todo}.tsx storage,
   cli-rs plugins/sidebar_mcp.rs unfolded/section).

   Gap fixed: mini's file-mention display dropped a directory's
   trailing slash.  The files memo computes
   parts.slice(0, directory ? -1 : undefined) only to bound the
   suffix count; every suffix joins the full parts from its
   index, trailing empty segment included, so "@src/components/"
   shortens to "@components/" (cli-rs complete.rs agrees), and
   the slash counts toward the menu width.  The port dropped the
   empty segment before suffixing, showing "@components" and
   fitting it one cell narrower than the original. *)

open Ocaml_opencode_lib

module S = Mini_service

let check name cond = if not cond then failwith ("par537: " ^ name)

(* --- mini file mention display: directory trailing slash --- *)

let () =
  let display ~width file =
    match
      S.mention_options ~width ~query:"" ~agents:[] ~files:[ file ]
        ~references:[]
    with
    | [ option ] -> S.completion_display option
    | _ -> failwith "par537: one mention option"
  in
  check "directory display keeps slash"
    (display ~width:80 "src/components/" = "@src/components/");
  check "directory suffix keeps slash"
    (display ~width:12 "src/components/" = "@components/");
  (* "@components/" is 12 cells: at width 11 no suffix fits, so
     the last (shortest) suffix shows anyway, slash included *)
  check "directory slash counts toward width"
    (display ~width:11 "src/components/" = "@components/");
  check "root directory display" (display ~width:80 "/" = "@/");
  check "single directory display" (display ~width:80 "src/" = "@src/");
  check "file suffix unchanged"
    (display ~width:8 "src/main.ts" = "@main.ts");
  check "file full display" (display ~width:80 "src/main.ts" = "@src/main.ts")

(* --- diff: splitAddedPatch / splitPatchHunks edges --- *)

let () =
  (* a marker-only body is a zero-line added file: no chunks *)
  check "added marker only"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n\\ No newline at end of file" 128
     = Some []);
  check "added marker only trailing newline"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n\\ No newline at end of file\n" 128
     = Some []);
  (* the count is a JS Number: leading zeros parse, and the chunk
     header is rewritten without them *)
  (match
     Tui_util.split_added_patch "@@ -0,0 +1,01 @@\n+hello\n" 128
   with
   | Some [ chunk ] ->
       check "added leading zero count"
         (chunk.Tui_util.patch = "@@ -0,0 +1,1 @@\n+hello"
          && chunk.Tui_util.rows = 1)
   | _ -> check "added leading zero count" false);
  (* a malformed earlier header is skipped; it stays in the prefix *)
  (match
     Tui_util.split_added_patch
       "@@ -0,0 +1,x @@\n@@ -0,0 +1,1 @@\n+hello\n" 128
   with
   | Some [ chunk ] ->
       check "added malformed header skipped"
         (chunk.Tui_util.patch
          = "@@ -0,0 +1,x @@\n@@ -0,0 +1,1 @@\n+hello")
   | _ -> check "added malformed header skipped" false);
  (* malformed hunk headers start no hunk (cli-rs diff.rs test) *)
  let hunks patch = Tui_util.split_patch_hunks patch in
  check "malformed headers no split"
    (match hunks "@@ -1, +1 @@\n-a\n@@ -1 +1@@\n+b\n" with
     | [ hunk ] -> hunk.Tui_util.hunk_header = None
     | _ -> false);
  check "leading space header no split"
    (match hunks " @@ -1 +1 @@\n-a\n@@ -2 +2 @@\n+b\n" with
     | [ hunk ] -> hunk.Tui_util.hunk_header = None
     | _ -> false)

(* --- form: initial values and multiselect custom edges --- *)

let () =
  let option (value : string) : S.form_option =
    { S.value; label = value; description = None }
  in
  let field key default =
    S.form_field ~key ~default:(S.Str default)
      ~options:[ option "a"; option "b" ] ~custom:true S.F_string
  in
  let form =
    {
      S.id = "f";
      session_id = "s";
      fields = [ field "k" "custom-value"; field "k" "a"; field "j" "b" ];
    }
  in
  let state = S.form_create form in
  (* Object.fromEntries: a repeated key keeps its first position
     and takes the last value *)
  check "form initial duplicate key last wins"
    (state.S.answers = [ ("k", S.Str "a"); ("j", S.Str "b") ]);
  (* custom text only for a default outside the options; the
     repeated key's later in-options default contributes no
     custom entry at all, so the earlier custom text survives
     fromEntries even though the answer moved on *)
  check "form initial custom survives duplicate"
    (state.S.custom_text = [ ("k", "custom-value") ]);
  let single =
    S.form_create
      { S.id = "f"; session_id = "s"; fields = [ field "k" "custom-value" ] }
  in
  check "form initial custom kept"
    (single.S.custom_text = [ ("k", "custom-value") ]);
  (* toSpliced removes the first occurrence only *)
  check "toggle duplicate removes first"
    (S.toggle_multiselect (Some (S.Str_list [ "x"; "x"; "y" ])) "x"
     = [ "x"; "y" ]);
  check "set custom duplicate previous first only"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "x"; "x"; "y" ]))
       (Some "x") "y"
     = [ "x"; "y" ]);
  (* an empty previous is falsy: it removes nothing, so an empty
     entry already in the list survives *)
  check "set custom empty previous removes nothing"
    (S.set_multiselect_custom (Some (S.Str_list [ "" ])) (Some "") "z"
     = [ ""; "z" ]);
  check "set custom empty next just removes"
    (S.set_multiselect_custom
       (Some (S.Str_list [ "a"; "mine" ]))
       (Some "mine") ""
     = [ "a" ])

(* --- sidebar: fold storage merge + markers --- *)

let () =
  check "todo markers"
    (Tui_sidebar.todo_marker Tui_sidebar.Completed = "[✓]"
     && Tui_sidebar.todo_marker Tui_sidebar.In_progress = "[•]"
     && Tui_sidebar.todo_marker Tui_sidebar.Cancelled = "[-]"
     && Tui_sidebar.todo_marker Tui_sidebar.Pending = "[ ]");
  check "mcp unknown status label is raw"
    (Tui_sidebar.mcp_status_label (Tui_sidebar.Other_mcp "starting")
     = "starting");
  (* storage_merge: saving the fold keeps other stored keys, and
     only an explicit false reads back closed *)
  let path = Filename.temp_file "par537-sidebar" ".json" in
  let write text =
    let channel = open_out_bin path in
    output_string channel text;
    close_out channel
  in
  let read () =
    let channel = open_in_bin path in
    let text = really_input_string channel (in_channel_length channel) in
    close_in channel;
    text
  in
  write "{\"other\":1,\"open\":true}";
  Tui_sidebar.save_mcp_open ~path false;
  check "sidebar fold save merges"
    (read () = "{\"other\":1,\"open\":false}"
     && not (Tui_sidebar.load_mcp_open ~path ()));
  write "{\"open\":0}";
  check "sidebar fold non-bool reads open"
    (Tui_sidebar.load_mcp_open ~path ());
  write "[]";
  check "sidebar fold array reads open" (Tui_sidebar.load_todo_open ~path ());
  Sys.remove path;
  check "sidebar fold missing reads open"
    (Tui_sidebar.load_mcp_open ~path ())
