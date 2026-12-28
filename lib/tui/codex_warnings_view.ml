(* Warnings viewer paging/dismissal (unit-test tui round
   four).
   Upstream: bottom_pane/warnings_view_tests.rs at
   52baeae.  Copy copies only the current diagnostic;
   dismissal on close covers only pages actually drawn
   (navigating past a page without a frame does not
   dismiss it -- unvisited warnings are never silently
   dropped); Keep (k, owned by this viewer even when a
   list action is remapped to it, repeat does not
   re-fire) keeps the current page and advances.
   Previously occx had no executable warnings-view
   surface.  ococ overlap registered only. *)

type entry = { id : string; source : string; details : string }

type event =
  | Copy_warning of string
  | Update_warnings of { dismissed : entry list; kept : entry list }

type view = {
  entries : entry list;
  mutable index : int;
  mutable drawn : int list;
  mutable kept : int list;
  mutable events : event list;
  mutable closed : bool;
  move_right_keys : string list;
}

let create ?(move_right_keys = [ "right"; "l" ]) entries =
  { entries;
    index = 0;
    drawn = [];
    kept = [];
    events = [];
    closed = false;
    move_right_keys }

let page_label view =
  Printf.sprintf "%d of %d" (view.index + 1)
    (List.length view.entries)

(* Drawing a frame marks the current page as viewed. *)
let draw view =
  if not (List.mem view.index view.drawn) then
    view.drawn <- view.drawn @ [ view.index ];
  page_label view

let current_entry view = List.nth_opt view.entries view.index

(* Returns true when the key closes the view (Esc/F2). *)
let handle_key view ?(repeat = false) key =
  let last = List.length view.entries - 1 in
  if key = "esc" || key = "F2" then true
  else if List.mem key view.move_right_keys then begin
    if view.index < last then view.index <- view.index + 1;
    false
  end
  else if key = "left" || key = "h" then begin
    if view.index > 0 then view.index <- view.index - 1;
    false
  end
  else if key = "k" then begin
    (* Keep owns k; repeat does not re-fire *)
    if not repeat then begin
      if not (List.mem view.index view.kept) then
        view.kept <- view.kept @ [ view.index ];
      if view.index < last then view.index <- view.index + 1
    end;
    false
  end
  else if key = "copy" then begin
    (match current_entry view with
     | Some entry ->
         view.events <- view.events @ [ Copy_warning entry.details ]
     | None -> ());
    false
  end
  else false

(* Close: drawn-and-not-kept pages are dismissed; kept
   pages are kept; unvisited pages are neither. *)
let close view =
  if not view.closed then begin
    view.closed <- true;
    let dismissed =
      view.entries
      |> List.mapi (fun idx entry -> (idx, entry))
      |> List.filter_map (fun (idx, entry) ->
             if List.mem idx view.drawn && not (List.mem idx view.kept)
             then Some entry
             else None)
    in
    let kept =
      view.entries
      |> List.mapi (fun idx entry -> (idx, entry))
      |> List.filter_map (fun (idx, entry) ->
             if List.mem idx view.kept then Some entry else None)
    in
    view.events <-
      view.events @ [ Update_warnings { dismissed; kept } ]
  end

(* Pending thread approvals strip
   (pending_thread_approvals.rs): empty renders nothing. *)
let pending_thread_approvals_desired_height threads =
  if threads = [] then 0 else 1 + List.length threads
