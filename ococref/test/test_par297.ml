(* par297: sidebar/footer/session tabs/list/subagent/todo/jobs
   rescan vs upstream v2.6.6 (packages/tui TS text only).

   Gaps fixed:
   - sidebar/mcp.tsx Switch fallback: a status this build does not
     know shows its raw text in the sidebar row (muted dot, not an
     error count), instead of being folded into "Connecting".
     Only "pending" reads Connecting.
   - component/session-tabs.tsx compact idleLabel:
     Locale.graphemes(title().trimStart())[0] ?? "U" -- trimStart
     is JS whitespace (NBSP/U+3000/U+FEFF/...), so a title led by
     those shows its first real grapheme, and an all-JS-whitespace
     title shows "U".
   - context/session-tabs-model.ts reopenSessionTab splice and
     recordSessionTabHistory slice: negative indexes count back
     from the end.
   - dialog-session-list.tsx slotByID is a Map built in order: a
     duplicated pin's last slot is the gutter number.
   - util/session.ts sessionFamily byID is a Map (duplicate id:
     last row wins for the root walk), ownedJobs while (current)
     ends on an empty id, and scriptLabel item.trim() is JS
     whitespace.
   - Intl.NumberFormat USD money (sidebar context / prompt footer
     / subagents tab): NaN -> $NaN, infinities -> $∞ / -$∞, and
     -0 keeps its sign (-$0.00); formatDollars inherits it.

   Checked with no gap: sidebar context/limit/todo sections and
   fold suffixes (incl. the MCP/Todo collapsed-suffix asymmetry),
   onboarding card gates, footer directory FilePath truncation,
   home footer gates/order, prompt footer layout shedding,
   busyCounts/busyTab, jobs-tab kind padding/elapsed/progress,
   subagent label agent-match stripping/titlecase/status parts,
   todo parse/markers/remaining, session-list scope/pins/date
   categories/quick-switch range, tab model open/close/move/
   cycle/adaptive layout, composer tab order/hints/filter.
   Known TS-vs-cli-rs conflicts left as-is: latest todowrite
   without a todos key (TS clears, sidebar_todo.rs keeps the
   earlier list) and finite-cost guards in the context section;
   child-session composer auto-visibility (routes/session
   composerVisible replaces the prompt) is not modelled. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par297: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let () =
  (* --- sidebar MCP unknown status: raw fallback label --- *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:
        [
          { Tui_sidebar.name = "alpha"; status = Tui_sidebar.Other_mcp "starting" };
          { Tui_sidebar.name = "beta"; status = Tui_sidebar.Pending_mcp };
          { Tui_sidebar.name = "gamma"; status = Tui_sidebar.Connected };
        ]
      ()
  in
  let rendered =
    String.concat "\n"
      (Tui_sidebar.render_sidebar ~height:20 sidebar)
  in
  check "unknown mcp status shows raw" (contains rendered "starting");
  check "pending mcp still Connecting" (contains rendered "Connecting");
  check "connected mcp label" (contains rendered "Connected");
  check "mcp label fn raw"
    (Tui_sidebar.mcp_status_label (Tui_sidebar.Other_mcp "needs_client")
     = "needs_client");

  (* --- compact tab idle label: JS trimStart --- *)
  let compact_title title =
    let state =
      Tui_sidebar.create_tabs ~color_enabled:false
        [ Tui_sidebar.make_tab ~title "ses_1" ]
        "ses_other"
    in
    String.concat "\n"
      (Tui_sidebar.render_tabs ~width:5 ~height:10 state)
  in
  check "NBSP-led title shows first grapheme"
    (contains (compact_title "\u{00a0}\u{00a0}Beta") "B");
  check "ideographic-space-led title shows first grapheme"
    (contains (compact_title "\u{3000}Gamma") "G");
  check "all JS-whitespace title shows U"
    (contains (compact_title "\u{feff}\u{2003}") "U");

  (* --- tab model negative indexes --- *)
  let tabs =
    List.map Tui_sidebar.make_tab [ "ses_a"; "ses_b"; "ses_c" ]
  in
  let ids tabs =
    List.map (fun (t : Tui_sidebar.tab) -> t.session_id) tabs
  in
  let reopened index =
    match
      Tui_sidebar.reopen_tab
        [ { Tui_sidebar.tab = Tui_sidebar.make_tab "ses_x"; index } ]
        tabs
    with
    | _, Some tabs, Some "ses_x" -> ids tabs
    | _ -> []
  in
  check "reopen index -1 inserts before last"
    (reopened (-1) = [ "ses_a"; "ses_b"; "ses_x"; "ses_c" ]);
  check "reopen index -99 inserts at front"
    (reopened (-99) = [ "ses_x"; "ses_a"; "ses_b"; "ses_c" ]);
  check "reopen index 99 appends"
    (reopened 99 = [ "ses_a"; "ses_b"; "ses_c"; "ses_x" ]);
  (match
     Tui_sidebar.reopen_tab_by_id
       [ { Tui_sidebar.tab = Tui_sidebar.make_tab "ses_x"; index = -2 } ]
       tabs "ses_x"
   with
   | _, Some tabs, Some "ses_x" ->
       check "reopen by id index -2"
         (ids tabs = [ "ses_a"; "ses_x"; "ses_b"; "ses_c" ])
   | _ -> check "reopen by id index -2" false);
  let history index =
    Tui_sidebar.record_history
      { Tui_sidebar.entries = [ "ses_a"; "ses_b"; "ses_c" ]; index }
      "ses_x"
  in
  check "history index -1 keeps nothing"
    ((history (-1)).entries = [ "ses_x" ]);
  check "history index -2 drops last"
    ((history (-2)).entries = [ "ses_a"; "ses_b"; "ses_x" ]);
  check "history index 1 truncates forward"
    ((history 1).entries = [ "ses_a"; "ses_b"; "ses_x" ]);

  (* --- session list duplicated pin: last slot wins --- *)
  let entry id =
    Tui_dialog.make_session_entry ~id ~title:id ()
  in
  let options =
    Tui_dialog.session_options ~tabs_enabled:false
      ~pinned:[ "ses_a"; "ses_b"; "ses_a" ]
      ~directory:"" ~project_id:"" ~filter:""
      [ entry "ses_a"; entry "ses_b" ]
  in
  let gutter_of value =
    List.find_map
      (fun (item : Tui_dialog.item) ->
        if item.value = value then item.gutter else None)
      options
  in
  check "duplicated pin gutter is last slot" (gutter_of "ses_a" = Some "3");
  check "other pin gutter" (gutter_of "ses_b" = Some "2");

  (* --- util/session.ts family / ownedJobs / scriptLabel --- *)
  let node id parent_id = { Tui_util.id; parent_id } in
  let family =
    Tui_util.session_family
      [
        node "root" None;
        node "kid" (Some "root");
        (* duplicate kid row: Map keeps this one, parented to other *)
        node "other" None;
        node "kid" (Some "other");
        node "grand" (Some "kid");
      ]
      "grand"
  in
  check "duplicate id last row wins root walk"
    (List.map (fun (s, _) -> s.Tui_util.id) family = [ "kid"; "grand" ]);
  let job kind session_id child_session_id =
    {
      Tui_util.kind;
      job_id = "job_1";
      session_id;
      child_session_id;
      title = None;
    }
  in
  check "ownedJobs empty child id owns nothing"
    (Tui_util.owned_jobs
       [ job "subagent" "ses_root" (Some "") ]
       "ses_root" (fun _ -> None)
     = []);
  check "ownedJobs empty parent ends walk"
    (Tui_util.owned_jobs
       [ job "codemode" "ses_kid" None ]
       "ses_root"
       (fun id -> if id = "ses_kid" then Some "" else Some "ses_root")
     = []);
  check "scriptLabel JS-whitespace-only lines skipped"
    (Tui_util.script_label
       [ "\u{3000}\n\u{00a0}build it\u{feff}\nmore" ]
       (job "codemode" "ses_root" None)
     = "build it");

  (* --- sidebar_context.rs money (par437: the Rust cents cast,
     not Intl) --- *)
  check "money NaN" (Tui_util.money Float.nan = "$0.00");
  check "money infinity"
    (Tui_util.money Float.infinity = "$184,467,440,737,095,520.15");
  check "money -infinity"
    (Tui_util.money Float.neg_infinity = "-$184,467,440,737,095,520.15");
  check "money -0" (Tui_util.money (-0.) = "$0.00");
  check "money plain" (Tui_util.money 1234.5 = "$1,234.50");
  check "formatDollars NaN" (Tui_util.format_dollars Float.nan = "$NaN");
  check "formatDollars infinity"
    (Tui_util.format_dollars Float.infinity = "$inf");
  check "formatDollars -0" (Tui_util.format_dollars (-0.) = "$0");
  print_endline "par297 ok"
