(* par545: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   util/permission.ts permissionPresentation lsp branch,
   feature-plugins/sidebar/{mcp,todo}.tsx,
   feature-plugins/system/diff-viewer-file-tree.tsx
   fileTreeRowStatus/truncateDirectoryChain,
   mini/permission.shared.ts, mini/form.shared.ts).

   Gap fixed: the LSP permission Operation line gated on the
   operation's text, so a non-string truthy input.operation
   (123, true, {}) hid it.  permission.ts gates on the raw
   value's truthiness (input.operation ? line : none) while the
   label itself falls back to "request"; 0/false/null/"" hide. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par545: " ^ name)

(* --- mini permission presentation: lsp operation truthiness --- *)

let () =
  let lines_of operation =
    let request =
      Permission.make_request ~session_id:"ses_1" ~action:"lsp"
        ~resources:[]
        ~tool_input:
          (Message.Object
             [
               ("operation", operation);
               ("path", Message.String "a.ml");
             ])
        ()
    in
    let _, title, lines = Tui_live.permission_presentation request in
    (title, lines)
  in
  let title, lines = lines_of (Message.Int 123) in
  check "lsp numeric operation title falls back"
    (title = "LSP request a.ml");
  check "lsp numeric operation still shows line"
    (List.mem "Operation: request" lines);
  let _, lines = lines_of (Message.Bool true) in
  check "lsp true operation shows line"
    (List.mem "Operation: request" lines);
  let _, lines = lines_of (Message.Object []) in
  check "lsp object operation shows line"
    (List.mem "Operation: request" lines);
  let _, lines = lines_of (Message.Array []) in
  check "lsp array operation shows line"
    (List.mem "Operation: request" lines);
  List.iter
    (fun (name, operation) ->
      let _, lines = lines_of operation in
      check ("lsp falsy operation hides line: " ^ name)
        (not (List.mem "Operation: request" lines)))
    [
      ("zero", Message.Int 0);
      ("false", Message.Bool false);
      ("null", Message.Null);
      ("empty", Message.String "");
      ("nan", Message.Float Float.nan);
    ];
  let title, lines = lines_of (Message.String "hover") in
  check "lsp string operation unchanged"
    (title = "LSP hover a.ml" && List.mem "Operation: hover" lines)

(* --- sidebar: mcp needs_auth is an error, todo remaining --- *)

let () =
  let strip text =
    let buf = Buffer.create (String.length text) in
    let rec go i =
      if i < String.length text then
        if text.[i] = '\027' then
          let rec skip j =
            if j < String.length text && text.[j] <> 'm' then skip (j + 1)
            else j + 1
          in
          go (skip i)
        else (
          Buffer.add_char buf text.[i];
          go (i + 1))
    in
    go 0;
    Buffer.contents buf
  in
  let contains hay needle =
    let rec go i =
      i + String.length needle <= String.length hay
      && (String.sub hay i (String.length needle) = needle || go (i + 1))
    in
    go 0
  in
  (* mcp.tsx: bad counts failed AND needs_auth; the row label is
     "Sign in", and the collapsed summary pluralizes errors *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Needs_auth };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
          { Tui_sidebar.name = "c"; status = Tui_sidebar.Connected };
        ]
      ~mcp_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.In_progress };
          { Tui_sidebar.content = "three"; status = Tui_sidebar.Cancelled };
          { Tui_sidebar.content = "four"; status = Tui_sidebar.Completed };
        ]
      ~todo_open:false ()
  in
  let mcp_lines =
    Tui_sidebar.mcp_section ~width:42 sidebar |> List.map strip
    |> String.concat "\n"
  in
  check "mcp summary counts needs_auth as error"
    (contains mcp_lines "(1 active, 2 errors)");
  check "mcp rows hidden when many and closed"
    (not (contains mcp_lines "Sign in"));
  let todo_lines =
    Tui_sidebar.todo_section ~width:42 sidebar |> List.map strip
    |> String.concat "\n"
  in
  (* todo.tsx remaining = pending + in_progress only *)
  check "todo remaining excludes cancelled/completed"
    (contains todo_lines "(2 remaining)")

(* --- diff: tree row status / directory chain truncation --- *)

let () =
  let file status : Tui_feature.diff_file =
    { file = "a.ml"; patch = ""; additions = 1; deletions = 2; status }
  in
  let row index : Tui_feature.tree_row =
    {
      row_id = 0;
      row_depth = 0;
      row_kind = `File;
      row_name = "a.ml";
      row_file_index = index;
    }
  in
  check "tree row status letters"
    (Tui_feature.tree_row_status [ file "modified" ] (row (Some 0))
       ~reviewed:false
     = "M"
     && Tui_feature.tree_row_status [ file "added" ] (row (Some 0))
          ~reviewed:false
        = "A"
     && Tui_feature.tree_row_status [ file "deleted" ] (row (Some 0))
          ~reviewed:false
        = "D"
     && Tui_feature.tree_row_status [ file "renamed" ] (row (Some 0))
          ~reviewed:false
        = "?");
  check "tree row reviewed check replaces status"
    (Tui_feature.tree_row_status [ file "modified" ] (row (Some 0))
       ~reviewed:true
     = "\u{2713}");
  (* a directory row (no fileIndex) and an out-of-range index
     show nothing, reviewed or not *)
  check "tree row status empty without file"
    (Tui_feature.tree_row_status [ file "modified" ] (row None)
       ~reviewed:true
     = ""
     && Tui_feature.tree_row_status [ file "modified" ] (row (Some 5))
          ~reviewed:true
        = "");
  (* truncateDirectoryChain drops whole leading segments *)
  check "directory chain drops segments"
    (Tui_feature.truncate_directory_chain "alpha/beta/gamma/delta" 14
     = "\u{2026}/gamma/delta"
     && Tui_feature.truncate_directory_chain "alpha/beta" 20 = "alpha/beta")

(* --- mini: permission state machine edges --- *)

let () =
  let module S = Mini_service in
  let state =
    S.permission_create
      (Permission.make_request ~session_id:"ses_1" ~action:"shell"
         ~resources:[] ~save:[ "*" ] ())
  in
  (* permissionRun in the always stage: only cancel goes back,
     every other option replies always *)
  let always_stage = { state with S.stage = S.Always } in
  let _, reply = S.permission_run always_stage S.Once in
  check "always stage non-cancel replies always"
    (match reply with
     | Some reply -> reply.S.decision = Permission.Always
     | None -> false);
  let back, reply = S.permission_run always_stage S.Cancel in
  check "always stage cancel returns to permission"
    (reply = None && back.S.stage = S.Permission
     && back.S.selected = S.Always_option);
  (* submitting blocks every run/reject *)
  let submitting = { state with S.submitting = true } in
  check "submitting blocks permission run"
    (snd (S.permission_run submitting S.Once) = None
     && S.permission_reject submitting = None);
  (* permissionEscape from reject stage stays reject *)
  let escaped =
    S.permission_escape { state with S.stage = S.Reject_stage }
  in
  check "escape from reject stays reject"
    (escaped.S.stage = S.Reject_stage
     && escaped.S.selected = S.Reject_option)

(* --- form: single/placeholder/move/commit edges --- *)

let () =
  let module S = Mini_service in
  let form fields : S.form = { S.id = "f"; session_id = "ses_1"; fields } in
  (* formSingle: a lone multiselect is not single, a lone string
     with options is *)
  check "form single excludes multiselect"
    (not
       (S.form_single
          (form [ S.form_field ~key:"k" S.F_multiselect ]))
     && S.form_single
          (form
             [
               S.form_field ~key:"k"
                 ~options:
                   [ { S.value = "a"; label = "a"; description = None } ]
                 S.F_string;
             ])
     && not
          (S.form_single
             (form
                [
                  S.form_field ~key:"a" S.F_boolean;
                  S.form_field ~key:"b" S.F_boolean;
                ])));
  (* formPlaceholder: an empty string placeholder is kept
     (?? not ||); non-string fields read "Enter a number" *)
  check "form placeholder empty kept"
    (S.form_placeholder
       (Some (S.form_field ~key:"k" ~placeholder:"" S.F_string))
     = ""
     && S.form_placeholder (Some (S.form_field ~key:"k" S.F_boolean))
        = "Enter a number"
     && S.form_placeholder None = "Enter a number");
  (* formMove with no rows returns the state untouched, error
     included *)
  let textual = form [ S.form_field ~key:"k" S.F_string ] in
  let state = { (S.form_create textual) with S.error = "keep" } in
  check "form move no rows keeps error"
    ((S.form_move state textual 1).S.error = "keep");
  (* formCommitInput on a boolean field is a no-op *)
  let bool_form = form [ S.form_field ~key:"k" S.F_boolean ] in
  let state = S.form_create bool_form in
  check "form commit boolean no-op"
    (S.form_commit_input state bool_form "yes" = state)

let () = print_endline "par545 ok"
