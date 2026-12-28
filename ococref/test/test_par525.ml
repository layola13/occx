(* par525: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   tui util/usage-limits.ts refusalReset/goLimitName/goLimitLink,
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   feature-plugins/system/diff-viewer-file-tree-utils.ts,
   mini/{form,prompt,permission}.shared.ts + verbosity.ts,
   util/form.ts, cli-rs diffs/{sources,base_branch}.rs +
   mini prompt/parts.rs).

   Gap fixed, in the usage-limit body scans behind the sidebar
   Limit section (Tui_screens.body_string_field):
   - \s was ASCII-only; the JS regex whitespace set also takes
     NBSP, ideographic space, FEFF and friends around the colon.
   - goLimitLink took the first workspace value and fell back
     when it was not org_/wrk_-shaped; the shape is inside the
     regex (quoted workspace, colon, quoted org_/wrk_ value), so a
     non-fitting earlier value is skipped and a later fitting
     one wins. refusalReset/goLimitName keep first-match: their
     capture is any non-empty quoted text, so a bad resetsAt still
     ends the scan, while an empty or non-string first value
     never matches and the scan moves on.

   Pinned, already matching: mini exit-command trim (cli-rs
   Rust trim: NBSP counts, FEFF does not), permission shift
   from an out-of-stage selection, form multiselect toggle
   removing one duplicate only, diff directory toggle on a
   file/unknown node. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par525: " ^ name)

module S = Tui_screens

(* --- goLimitLink: shape inside the regex, scan continues --- *)

let () =
  let link body = S.go_limit_link (Some body) in
  check "workspace plain"
    (link {|{"workspace":"org_abc-1"}|}
     = "https://opencode.ai/console/org_abc-1/go");
  check "workspace wrk"
    (link {|{"workspace":"wrk_x"}|}
     = "https://opencode.ai/console/wrk_x/go");
  (* an earlier non-fitting value does not end the scan *)
  check "workspace skip plain"
    (link {|{"workspace":"personal","workspace":"org_later"}|}
     = "https://opencode.ai/console/org_later/go");
  check "workspace skip dotted"
    (link {|{"workspace":"org_a.b","workspace":"wrk_b"}|}
     = "https://opencode.ai/console/wrk_b/go");
  check "workspace skip empty suffix"
    (link {|{"workspace":"org_","workspace":"org_ok"}|}
     = "https://opencode.ai/console/org_ok/go");
  check "workspace skip non-string"
    (link {|{"workspace":42,"workspace":"org_ok"}|}
     = "https://opencode.ai/console/org_ok/go");
  (* first fitting value wins *)
  check "workspace first fitting"
    (link {|{"workspace":"org_first","workspace":"org_second"}|}
     = "https://opencode.ai/console/org_first/go");
  check "workspace none fitting"
    (link {|{"workspace":"personal"}|} = "https://opencode.ai/console");
  check "workspace absent" (S.go_limit_link None = "https://opencode.ai/console")

(* --- \s is the JS whitespace set --- *)

let () =
  (* NBSP and ideographic space around the colon *)
  check "workspace nbsp"
    (S.go_limit_link (Some "{\"workspace\"\u{a0}:\u{3000}\"org_nb\"}")
     = "https://opencode.ai/console/org_nb/go");
  check "limit name feff"
    (S.go_limit_name (Some "{\"limitName\"\u{feff}: \"5 hour\"}")
     = Some "5 hour");
  check "limit name ascii"
    (S.go_limit_name (Some "{\"limitName\" \t:\n \"weekly\"}")
     = Some "weekly");
  (* empty / non-string first values never match *)
  check "limit name skip empty"
    (S.go_limit_name (Some {|{"limitName":"","limitName":"monthly"}|})
     = Some "monthly");
  check "limit name first wins"
    (S.go_limit_name (Some {|{"limitName":"weekly","limitName":"monthly"}|})
     = Some "weekly")

(* --- refusalReset: first capture wins, even unparseable --- *)

let () =
  check "resetsAt skip empty"
    (S.refusal_reset_ms
       (Some {|{"resetsAt":"","resetsAt":"2026-12-24T00:00:00.000Z"}|})
     <> None);
  check "resetsAt bad first ends scan"
    (S.refusal_reset_ms
       (Some {|{"resetsAt":"soon","resetsAt":"2026-12-24T00:00:00.000Z"}|})
     = None);
  check "resetsAt nbsp"
    (S.refusal_reset_ms
       (Some "{\"resetsAt\"\u{a0}: \"2026-12-24T00:00:00.000Z\"}")
     <> None)

(* --- pinned: mini exit trim / permission shift / form toggle --- *)

let () =
  check "exit nbsp" (Mini.is_exit_command "\u{a0}/QUIT\u{a0}");
  check "exit feff is not rust trim"
    (not (Mini.is_exit_command "\u{feff}/quit"));
  check "exit plain word" (not (Mini.is_exit_command "quit"));
  let stray : Mini_service.permission_state =
    {
      request_id = "r";
      session_id = "s";
      stage = Mini_service.Permission;
      selected = Mini_service.Confirm;
      message = "";
      submitting = false;
      can_always = true;
    }
  in
  (* selected outside the stage list: indexOf -1 clamps to 0 *)
  check "permission shift stray down"
    ((Mini_service.permission_shift stray 1).selected
     = Mini_service.Always_option);
  check "permission shift stray up wraps"
    ((Mini_service.permission_shift stray (-1)).selected
     = Mini_service.Reject_option);
  check "toggle removes one duplicate"
    (Mini_service.toggle_multiselect
       (Some (Mini_service.Str_list [ "a"; "b"; "a" ]))
       "a"
     = [ "b"; "a" ]);
  check "toggle appends"
    (Mini_service.toggle_multiselect
       (Some (Mini_service.Str_list [ "a" ]))
       "b"
     = [ "a"; "b" ])

(* --- pinned: diff directory toggle --- *)

let () =
  let file name : Tui_feature.diff_file =
    { file = name; patch = ""; additions = 0; deletions = 0; status = "modified" }
  in
  let tree = Tui_feature.build_file_tree [ file "src/a.ml"; file "top.ml" ] in
  let dirs = Tui_feature.all_expanded_directories tree in
  check "one directory" (List.length dirs = 1);
  let dir = List.hd dirs in
  check "toggle closes"
    (Tui_feature.toggle_directory tree dirs (Some dir) = []);
  check "toggle reopens"
    (Tui_feature.toggle_directory tree [] (Some dir) = [ dir ]);
  check "toggle unknown keeps"
    (Tui_feature.toggle_directory tree dirs (Some 999) = dirs);
  check "toggle none keeps"
    (Tui_feature.toggle_directory tree dirs None = dirs)
