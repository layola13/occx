(* Closing round G wiring-debt ledger: markdown /
   widgets / analytics / sidebar decision surfaces versus
   the live paint path (Codex_session_state.paint ->
   Codex_render.screen_of_app, agent text through
   Codex_history_render -> Codex_markdown.render).

   Live = a representative transition reaches the surface
   through the real entry point, verified by the checks
   below.  Registered = no honest live caller exists yet
   (missing account/document/agent supply or no entry
   point in the live session); the surface stays pinned
   and is never fake-connected with invented data.
   Pin/live dual count: [live_surfaces] wired decision
   surfaces, [registered_surfaces] still pin-only. *)

type wiring_status =
  | Live of string (* real entry point *)
  | Registered of string (* blocker / missing supply *)

type wiring_entry = {
  area : string;
  surface : string;
  status : wiring_status;
}

let entries =
  [ { area = "markdown";
      surface = "table_key_value.should_render_records";
      status =
        Live "Codex_markdown.render table branch (agent text)" };
    { area = "markdown";
      surface = "table_key_value.render_records";
      status =
        Live "Codex_markdown.render table branch (agent text)" };
    { area = "widgets";
      surface = "status_indicator.status_lines";
      status =
        Live "Codex_session_state.paint Working line" };
    { area = "widgets";
      surface = "status_indicator.fmt_elapsed_compact";
      status =
        Live "Codex_session_state.paint Working line" };
    { area = "analytics";
      surface = "dashboard/summary/load lifecycle";
      status =
        Registered
          "no account analytics supply in the live session; \
           /usage stays the sign-in notice, no invented data" };
    { area = "analytics";
      surface = "compact_amount/headline report rows";
      status =
        Registered
          "no live report rows to format until analytics \
           supply lands" };
    { area = "sidebar";
      surface = "sidebar_document/chooser_tabstrip";
      status =
        Registered
          "no document-tab supply or sidebar layout split \
           in screen_of_app" };
    { area = "sidebar";
      surface = "sidebar_subagents.chooser_rows";
      status =
        Registered
          "no subagent navigation supply; /subagents panel \
           keeps the main-thread row only" } ]

let live_surfaces =
  List.length
    (List.filter
       (fun e -> match e.status with Live _ -> true | _ -> false)
       entries)

let registered_surfaces =
  List.length
    (List.filter
       (fun e ->
         match e.status with Registered _ -> true | _ -> false)
       entries)

(* ---- representative transitions, real entries ---- *)

let contains line needle =
  let n = String.length needle and m = String.length line in
  let rec go i =
    i + n <= m
    && (String.sub line i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line lines needle = List.exists (fun l -> contains l needle) lines

(* Cramped narrative table: grid columns starve, so the
   live markdown entry must switch to key/value records
   (repeated header labels, no pipe delimiter row). *)
let cramped_table =
  "| Name | Description | Owner |\n\
   | --- | --- | --- |\n\
   | alpha | a fairly long narrative description that keeps \
   going with many words | team-one |\n\
   | beta | another long narrative description with plenty \
   of words to wrap around | team-two |"

let markdown_records_live =
  let lines = Codex_markdown.render_plain ~width:36 cramped_table in
  any_line lines "Name"
  && any_line lines "Description"
  && any_line lines "alpha"
  && not (any_line lines "| ---")

(* Wide table still renders the grid (header separator),
   proving the record switch is decision-gated. *)
let markdown_grid_live =
  let lines =
    Codex_markdown.render_plain ~width:80
      "| Name | Owner |\n| --- | --- |\n| alpha | team-one |"
  in
  any_line lines "alpha" && any_line lines "\xe2\x94\x81"

(* Header-only narrow table keeps the pipe fallback. *)
let markdown_header_only_pipe =
  let lines =
    Codex_markdown.render_plain ~width:8
      "| Name | Description |\n| --- | --- |"
  in
  any_line lines "| Name | Description |"

(* Working line: compact elapsed and narrow compaction
   through the session paint helper. *)
let working_compact_elapsed =
  Codex_session_state.working_line ~width:80 ~animations:true
    ~elapsed_s:65 ~glyph:"\xe2\x80\xa2"
  = "\xe2\x80\xa2 Working (1m 05s \xe2\x80\xa2 esc to interrupt)"
  && Codex_session_state.working_line ~width:80
       ~animations:true ~elapsed_s:3723 ~glyph:"\xe2\x80\xa2"
     = "\xe2\x80\xa2 Working (1h 02m 03s \xe2\x80\xa2 esc to interrupt)"

let working_narrow_compaction =
  Codex_session_state.working_line ~width:23 ~animations:true
    ~elapsed_s:3 ~glyph:"\xe2\x80\xa2"
  = "\xe2\x80\xa2 Working (esc to stop)"

let working_reduced_motion =
  Codex_session_state.working_line ~width:80 ~animations:false
    ~elapsed_s:0 ~glyph:"\xe2\x80\xa2"
  = "Working (0s \xe2\x80\xa2 esc to interrupt)"

(* Analytics stays registered: /usage is the sign-in
   notice, never an invented dashboard. *)
let analytics_registered_notice =
  match
    Codex_dispatch_surfaces.notice_of_command
      Codex_dispatch_surfaces.default_state ~width:80
      ~has_history:true ~model_label:"gpt-x" "usage" "daily"
  with
  | Some (_, lines) ->
      any_line lines "Sign in with ChatGPT to use /usage."
  | None -> false

(* Sidebar stays registered: /subagents paints the
   main-thread row; no invented subagent rows. *)
let sidebar_registered_panel =
  match Codex_dispatch_surfaces.panel_of_command "subagents" with
  | None -> false
  | Some panel ->
      let lines =
        Codex_dispatch_surfaces.lines
          Codex_dispatch_surfaces.default_state ~width:80
          ~model_label:"gpt-x" ~cwd_display:"." 
          ~session_id:(Some "thread-1") panel
      in
      any_line lines "Main [default] (current)"
      && not (any_line lines "Loading transcript")

let ledger_consistent =
  live_surfaces = 4 && registered_surfaces = 4
  && List.length entries = live_surfaces + registered_surfaces

let all_pins =
  [ ("markdown records live", markdown_records_live);
    ("markdown grid live", markdown_grid_live);
    ("markdown header only pipe", markdown_header_only_pipe);
    ("working compact elapsed", working_compact_elapsed);
    ("working narrow compaction", working_narrow_compaction);
    ("working reduced motion", working_reduced_motion);
    ("analytics registered notice", analytics_registered_notice);
    ("sidebar registered panel", sidebar_registered_panel);
    ("ledger consistent", ledger_consistent) ]
