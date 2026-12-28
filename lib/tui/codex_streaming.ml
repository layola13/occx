(* Streaming markdown controller: commit stable lines to
   scrollback, keep tail live.
   Upstream: codex-rs/tui/src/streaming/controller.rs,
   chunking.rs, code_fence.rs, table_holdback.rs,
   commit_tick.rs, markdown_stream.rs, live_wrap.rs.
   Rule transcribed: a line is committable once terminated
   and not inside an open code fence or a potential table
   (header row awaiting separator); final flush commits all.
   ococ reuse: lib/mini_live.ml streaming footer is the
   engine at wiring; commit/holdback policy is codex. *)

type t = {
  buffer : string; (* uncommitted tail *)
  committed : string list; (* lines, oldest first *)
  in_fence : bool;
}

let empty = { buffer = ""; committed = []; in_fence = false }

let is_fence_line l = Codex_markdown.fence_info l <> None

let is_table_candidate l =
  String.contains l '|' && String.trim l <> ""

(* Feed a delta; returns updated state + newly committed
   lines. *)
let feed t delta =
  let text = t.buffer ^ delta in
  let lines = String.split_on_char '\n' text in
  (* last element is the incomplete tail *)
  let complete, tail =
    match List.rev lines with
    | last :: rest -> (List.rev rest, last)
    | [] -> ([], "")
  in
  let rec commit acc in_fence = function
    | [] -> (List.rev acc, in_fence, [])
    | [ last ] when is_table_candidate last && not in_fence ->
        (* hold back: next line may be a table separator *)
        (List.rev acc, in_fence, [ last ])
    | l :: rest ->
        let in_fence' = if is_fence_line l then not in_fence else in_fence in
        if in_fence && not (is_fence_line l) then
          (* inside fence: hold until fence closes so the block
             renders atomically *)
          (List.rev acc, in_fence, l :: rest)
        else commit (l :: acc) in_fence' rest
  in
  let newly, in_fence, held = commit [] t.in_fence complete in
  let buffer =
    String.concat "\n" (held @ [ tail ])
  in
  ( { buffer; committed = t.committed @ newly; in_fence },
    newly )

let finalize t =
  let rest =
    if t.buffer = "" then []
    else String.split_on_char '\n' t.buffer
  in
  ({ t with buffer = ""; committed = t.committed @ rest }, rest)

let live_tail t = t.buffer
