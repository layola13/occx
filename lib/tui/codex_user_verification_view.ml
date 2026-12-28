(* User-verification prompt view (unit-test tui round
   four, fail-open first).
   Upstream: bottom_pane/user_verification_tests.rs at
   52baeae.  Cancellation is available before (Prompt)
   and during (Waiting) verification via Esc, the
   approval cancel binding (default c, remappable), and
   emits exactly one Cancel decision; a resolved request
   dismisses only the matching waiting view (server +
   request id must both match); the full-screen request
   is available in both states without deciding or
   completing the view.  Previously occx had no
   executable surface for this view.
   ococ overlap registered only; no replacement. *)

type state = Prompt | Waiting

type decision = Cancel | Approve

type event =
  | Decision of decision
  | Full_screen_request of string (* description *)

type view = {
  server_name : string;
  request_id : string;
  description : string;
  mutable state : state;
  mutable completion : [ `Cancelled | `Accepted ] option;
  mutable events : event list;
  cancel_keys : string list;
  fullscreen_keys : string list;
}

let create ?(cancel_keys = [ "esc"; "c" ])
    ?(fullscreen_keys = [ "ctrl+v" ]) ~server_name ~request_id
    ~description () =
  { server_name;
    request_id;
    description;
    state = Prompt;
    completion = None;
    events = [];
    cancel_keys;
    fullscreen_keys }

let is_complete view = view.completion <> None
let completion view = view.completion
let terminal_title_requires_action _view = true

let handle_key view key =
  if is_complete view then ()
  else if List.mem key view.cancel_keys then begin
    view.events <- view.events @ [ Decision Cancel ];
    view.completion <- Some `Cancelled
  end
  else if List.mem key view.fullscreen_keys then
    view.events <-
      view.events @ [ Full_screen_request view.description ]

(* Resolved elsewhere: only the matching server+request
   dismisses; a foreign resolution never closes the
   waiting verification. *)
let dismiss_resolved view ~server_name ~request_id =
  if
    view.server_name = server_name && view.request_id = request_id
    && not (is_complete view)
  then begin
    view.completion <- Some `Accepted;
    true
  end
  else false
