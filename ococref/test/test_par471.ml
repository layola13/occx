(* par471: dialogs/palette/connect rescan vs opencode v2.6.6
   (component/dialog-{shell-output,integration,model,model-free,
   open,session-list,workspaces,mcp,skill,variant,agent,config,
   status,debug,update,highlights,pair,stash,theme-list,
   experiments,error-details,image-preview,go-upsell}.tsx,
   component/command-palette.tsx, ui/dialog-select.tsx +
   select-controller.ts, util/form.ts, cli-rs dialogs/
   shell_output.rs, read as text only).

   Gap fixed: DialogShellOutput accumulation. load() seeks the
   first read to size-PAGE_BYTES, then appends PAGE_BYTES pages
   at the cursor and tail-caps the accumulated text at
   PAGE_BYTES UTF-16 units (TextBoundary.tail, par367's
   Tui_screens.shell_tail). The replica re-read the last
   PAGE_BYTES *bytes* of the file on every poll and
   Tui_data.shell_poll_step byte-tailed the joined text, so
   multibyte output that grew while the dialog was open was cut
   back to a byte page (30000 CJK chars shown as ~21845 with the
   omitted marker) and a character could split at the cut. The
   poll now accumulates at a byte cursor in state.shell_accum,
   appends pages until caught up, holds a character straddling
   a page end for the next read, keeps the shown output on a
   read error, and shell_poll_step tails by UTF-16 units. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par471: " ^ name)

let repeat text count = String.concat "" (List.init count (fun _ -> text))

(* --- Tui_data.shell_poll_step: UTF-16 tail, not byte tail --- *)

let () =
  let page = Tui_data.shell_page_bytes in
  (* 40000 two-byte characters accumulated over two polls:
     80000 bytes but only 40000 units, kept whole *)
  let text = repeat "é" 40000 in
  let half = repeat "é" 20000 in
  let poll, _ =
    Tui_data.shell_poll_step Tui_data.shell_poll_init ~head_size:40000
      { page_output = half; page_cursor = 40000; page_size = 40000 }
  in
  let poll, more =
    Tui_data.shell_poll_step poll ~head_size:80000
      { page_output = half; page_cursor = 80000; page_size = 80000 }
  in
  check "multibyte page kept whole" (poll.output = text && not more);
  check "multibyte page not omitted" (not poll.omitted);
  (* appending another 40000 caps at 65536 characters whole *)
  let poll, _ =
    Tui_data.shell_poll_step poll ~head_size:160000
      {
        page_output = text;
        page_cursor = 160000;
        page_size = 160000;
      }
  in
  check "multibyte cap by units"
    (poll.output = repeat "é" page && poll.omitted);
  (* astral characters count two units and never split *)
  let text = repeat "😀" 40000 in
  let poll, _ =
    Tui_data.shell_poll_step Tui_data.shell_poll_init
      ~head_size:(String.length text)
      {
        page_output = text;
        page_cursor = String.length text;
        page_size = String.length text;
      }
  in
  check "astral cap by units"
    (poll.output = repeat "😀" (page / 2) && poll.omitted)

(* --- Tui_app accumulation over the job output file --- *)

let with_job_file initial f =
  let path = Filename.temp_file "par471-shell" ".log" in
  let write mode text =
    let oc = open_out_gen [ Open_wronly; mode ] 0o644 path in
    output_string oc text;
    close_out oc
  in
  write Open_trunc initial;
  let job =
    Background_jobs.register ~session_id:"ses_par471"
      ~kind:Background_jobs.Shell ~command:"cmd" ~path ()
  in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () -> f job (write Open_append))

let () =
  (* grows while open: 10000 CJK chars, then 20000 more. The
     accumulated 30000 chars (90000 bytes) all show, unomitted;
     a byte-tail re-read showed ~21845 with the marker. *)
  with_job_file (repeat "漢" 10000) (fun job append ->
      let view, accum = Tui_app.shell_view_of_job job in
      check "fresh small output"
        (view.shell_output = Some (repeat "漢" 10000)
        && not view.shell_omitted);
      append (repeat "漢" 20000);
      let view, accum = Tui_app.shell_view_of_job ?accum job in
      check "grown multibyte kept whole"
        (view.shell_output = Some (repeat "漢" 30000)
        && not view.shell_omitted);
      (* past 65536 units the tail caps whole characters *)
      append (repeat "漢" 40000);
      let view, _accum = Tui_app.shell_view_of_job ?accum job in
      check "grown multibyte capped by units"
        (view.shell_output = Some (repeat "漢" 65536)
        && view.shell_omitted))

let () =
  (* a character straddling the page end waits for the next read *)
  let ch = "漢" in
  with_job_file ("abc" ^ String.sub ch 0 2) (fun job append ->
      let view, accum = Tui_app.shell_view_of_job job in
      check "incomplete character held" (view.shell_output = Some "abc");
      append (String.sub ch 2 1 ^ "d");
      let view, _accum = Tui_app.shell_view_of_job ?accum job in
      check "completed character shown"
        (view.shell_output = Some ("abc" ^ ch ^ "d")))

let () =
  (* first read of an already-large file still seeks to the last
     byte page and marks omitted (load()'s cursor init) *)
  with_job_file (repeat "漢" 30000) (fun job _append ->
      let view, accum = Tui_app.shell_view_of_job job in
      check "large file seeks byte page" view.shell_omitted;
      (match view.shell_output with
       | Some shown ->
           check "large file page bounded"
             (String.length shown <= Tui_screens.shell_page_bytes
             && String.length shown > Tui_screens.shell_page_bytes - 3)
       | None -> check "large file page bounded" false);
      (* a vanished file keeps the shown output under the error *)
      Sys.remove (Option.get job.path);
      let view2, _accum = Tui_app.shell_view_of_job ?accum job in
      check "missing file keeps output"
        (view2.shell_output = view.shell_output
        && view2.shell_error = Some Tui_screens.shell_missing))
