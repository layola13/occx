(* par501: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only: core/src/session/diff.ts,
   cli-rs plugins/sidebar_mcp.rs + sidebar_todo.rs).

   Divergence fixed: SessionDiff.turn picks the range's
   snapshots by truthiness -- `steps.find((step) => step.start)
   ?.start` and `steps.findLast((step) => step.end)?.end` -- so
   an empty-string snapshot id in stored message data counts
   as unrecorded: with no other start (or no other end) the
   turn answers [] without diffing, and a later/earlier real
   id is picked past the empty one. ococ treated Some "" as a
   recorded tree and diffed against it, answering a snapshot
   failure instead of [] (or diffing from "" instead of the
   next recorded start). The snapshot service below points at
   a non-git directory, so any diff actually attempted fails:
   Ok [] vs Error Snapshot_failed is exactly the observable
   difference.

   Pinned, already matching: sidebar MCP/Todo fold headers at
   two rows (not foldable) with the stored view closed --
   MCP still suffixes "(N active[, M error(s)])" (its suffix
   gate is only !open) and both sections still show their
   rows, while Todo's "(N remaining)" needs foldable && !open
   so it stays absent. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par501: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

(* --- session diff empty snapshot ids (core session/diff.ts) --- *)

let service =
  let directory =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par501-nogit-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir directory 0o755 with Unix.Unix_error _ -> ());
  Snapshot.create ~directory ~project_directory:directory ~data:directory
    ~project_id:"par501" ~vcs_git:true ()

let step ?start ?end_ () =
  Message.assistant ~agent:"build"
    ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
    ~snapshot:{ Message.start; end_; files = None }
    ~time_completed:1L []

let turn steps =
  Session_diff.turn
    ~history:(Message.user "go" :: steps)
    ~active:false ~snapshot:(Some service) ()

let () =
  check "empty start only is no recorded start"
    (turn [ step ~start:"" ~end_:"tree-end" () ] = Ok []);
  check "empty end only is no recorded end"
    (turn [ step ~start:"tree-start" ~end_:"" () ] = Ok []);
  check "empty start and end is no snapshots"
    (turn [ step ~start:"" ~end_:"" () ] = Ok []);
  check "start picked past an empty first start"
    (turn
       [
         step ~start:"" ~end_:"tree-mid" ();
         step ~start:"tree-start" ~end_:"tree-end" ();
       ]
     = Error Session_diff.Snapshot_failed);
  check "end picked before an empty last end"
    (turn
       [
         step ~start:"tree-start" ~end_:"tree-end" ();
         step ~start:"tree-mid" ~end_:"" ();
       ]
     = Error Session_diff.Snapshot_failed);
  check "real ids still attempt the diff"
    (turn [ step ~start:"tree-start" ~end_:"tree-end" () ]
     = Error Session_diff.Snapshot_failed)

(* --- sidebar MCP/Todo headers at two rows, view closed --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~mcp_open:false
      ~mcp:
        [
          { Tui_sidebar.name = "alpha"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "beta"; status = Tui_sidebar.Failed };
        ]
      ~todo_open:false
      ~todos:
        [
          { Tui_sidebar.content = "first task"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "second task"; status = Tui_sidebar.Completed };
        ]
      ()
  in
  let mcp = String.concat "\n" (Tui_sidebar.mcp_section ~color:false ~width:42 sidebar) in
  check "mcp closed suffix without foldable" (contains mcp "MCP (1 active, 1 error)");
  check "mcp rows shown without foldable"
    (contains mcp "alpha" && contains mcp "beta");
  let todo =
    String.concat "\n" (Tui_sidebar.todo_section ~color:false ~width:42 sidebar)
  in
  check "todo no remaining suffix without foldable"
    (not (contains todo "remaining"));
  check "todo rows shown without foldable"
    (contains todo "first task" && contains todo "second task")
