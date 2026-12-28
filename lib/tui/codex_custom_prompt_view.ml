(* Custom prompt view state machine.
   Upstream: codex-rs/tui/src/bottom_pane/custom_prompt_view.rs
   (submit/cancel, background text suggestion prefill).
   A background suggestion only lands on a matching,
   unedited prompt: any typing or paste, even if later
   deleted, preserves the user's text; cursor movement
   alone does not.  Events are returned as values.
   ococ overlap: none. *)

type completion = Accepted | Cancelled

type suggestion = {
  request_id : string;
  loading_label : string;
  ready_label : string;
}

type view = {
  text : string;
  cursor : int;
  edited : bool;
  suggestion : suggestion option;
  context_label : string option;
  complete : bool;
  completion : completion option;
}

let create () =
  { text = "";
    cursor = 0;
    edited = false;
    suggestion = None;
    context_label = None;
    complete = false;
    completion = None }

let with_text_suggestion view request_id loading_label ready_label =
  { view with
    suggestion = Some { request_id; loading_label; ready_label };
    context_label = Some loading_label }

let set_text view text =
  { view with text; cursor = String.length text }

(* Returns true when the suggestion was consumed (matching
   request), whether or not its text was applied. *)
let apply_text_suggestion view request_id suggestion_text =
  match view.suggestion with
  | Some s when s.request_id = request_id && not view.complete ->
      if view.edited then
        ( { view with suggestion = None; context_label = None },
          true )
      else
        (match suggestion_text with
         | Some text ->
             ( { view with
                 text;
                 cursor = String.length text;
                 suggestion = None;
                 context_label = Some s.ready_label },
               true )
         | None ->
             ( { view with suggestion = None; context_label = None },
               true ))
  | _ -> (view, false)

let handle_paste view pasted =
  let before = String.sub view.text 0 view.cursor in
  let after =
    String.sub view.text view.cursor
      (String.length view.text - view.cursor)
  in
  { view with
    text = before ^ pasted ^ after;
    cursor = view.cursor + String.length pasted;
    edited = true }

type event = Submitted of string

let handle_key view (ev : Codex_key.event) =
  let open Codex_key in
  if ev.code = Esc then
    ( { view with complete = true; completion = Some Cancelled },
      [] )
  else if ev.code = Enter then
    ( { view with complete = true; completion = Some Accepted },
      [ Submitted view.text ] )
  else if ev.code = Left then
    ({ view with cursor = max 0 (view.cursor - 1) }, [])
  else if ev.code = Right then
    ( { view with
        cursor = min (String.length view.text) (view.cursor + 1) },
      [] )
  else if ev.code = Backspace then
    if view.cursor = 0 then (view, [])
    else
      let before = String.sub view.text 0 (view.cursor - 1) in
      let after =
        String.sub view.text view.cursor
          (String.length view.text - view.cursor)
      in
      ( { view with
          text = before ^ after;
          cursor = view.cursor - 1;
          edited = true },
        [] )
  else
    match ev.code with
    | Char c ->
        let before = String.sub view.text 0 view.cursor in
        let after =
          String.sub view.text view.cursor
            (String.length view.text - view.cursor)
        in
        ( { view with
            text = before ^ String.make 1 c ^ after;
            cursor = view.cursor + 1;
            edited = true },
          [] )
    | _ -> (view, [])
