(* par309: sidebar/footer/session tabs/session list/terminal
   pane/diff/review/question-permission rescan vs opencode
   v2.6.6 TS TUI (feature-plugins/sidebar/{context,limit,footer}.tsx,
   feature-plugins/{home,prompt}/footer.tsx,
   context/session-tabs-model.ts, component/dialog-session-list.tsx,
   util/{session,diff,permission,usage-limits}.ts,
   feature-plugins/system/diff-viewer-file-tree-utils.ts,
   routes/session/permission.tsx, client solid/data.ts cost;
   read as text only).

   Gaps fixed:
   - sidebar_hit: the footer location row hits only while the
     sidebar.footer plugin is enabled (render_sidebar gates it).
   - sidebar context/limit: cost > 0 shows even when infinite
     ("$∞ spent/subagents"); a NaN/infinite limit left shows
     "$NaN/$∞ remaining" instead of hiding the section.
   - Intl USD money/formatDollars at huge magnitudes: exact
     grouped digits instead of an overflowing cents count.
   - empty parentID is falsy everywhere it gates: sessionFamily
     root/children, session-list root rows/pins/slots,
     family cost (root sum), permission reject-reason child.
   - family cost: raw descendant sum (negative entries lower
     it), each family id once, subagent share max(0, ...).
   - session tabs duplicate ids: open refreshes the first tab
     only, close/move filter every duplicate, reopen-by-id
     consumes one stacked entry (duplicates stay unless the
     session is already open, when each is consumed).
   - quickSwitchRange with an empty first label.
   - diff file tree name order is JS UTF-16 code-unit order.
   - splitAddedPatch: the first regex header wins (count 0 or
     overflowing count blocks a later clean header);
     splitPatchHunks splitRows counts a lone blank body line.
   - permission LSP position is JS number text (1e21, 1e-7,
     -0); permissionSemanticLabel keeps an empty title. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par309: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

(* --- sidebar footer hit + context/limit sections --- *)
let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~directory:"/tmp/proj"
      ~color_enabled:false ()
  in
  check "footer location hits when enabled"
    (Tui_sidebar.sidebar_hit ~width:42 ~height:24 sidebar ~x:2 ~y:22
     = Tui_sidebar.Hit_location);
  let disabled =
    {
      sidebar with
      Tui_sidebar.disabled_sections = [ "opencode.sidebar.footer" ];
    }
  in
  check "footer location does not hit when footer disabled"
    (Tui_sidebar.sidebar_hit ~width:42 ~height:24 disabled ~x:2 ~y:22
     <> Tui_sidebar.Hit_location);
  let infinite =
    Tui_sidebar.create_sidebar ~cost:Float.infinity
      ~subagent_cost:Float.infinity ~color_enabled:false ()
  in
  let rows =
    join (Tui_sidebar.context_section ~color:false ~width:42 infinite)
  in
  check "infinite cost spent row" (contains rows "$\u{221e} spent");
  check "infinite subagent row" (contains rows "$\u{221e} subagents");
  let nan_cost =
    Tui_sidebar.create_sidebar ~cost:Float.nan ~color_enabled:false ()
  in
  check "NaN cost hides context section"
    (Tui_sidebar.context_section ~color:false ~width:42 nan_cost = []);
  let limit left =
    join
      (Tui_sidebar.limit_section ~color:false ~width:42
         (Tui_sidebar.create_sidebar ~limit_left:left
            ~color_enabled:false ()))
  in
  check "infinite limit remaining"
    (contains (limit Float.infinity) "$\u{221e} remaining");
  check "NaN limit remaining" (contains (limit Float.nan) "$NaN remaining")

(* --- Intl USD money at huge magnitudes --- *)
let () =
  check "money 1e21"
    (Tui_util.money 1e21 = "$1,000,000,000,000,000,000,000.00");
  check "money -1e21"
    (Tui_util.money (-1e21) = "-$1,000,000,000,000,000,000,000.00");
  check "formatDollars 1e21"
    (Tui_util.format_dollars 1e21 = "$1,000,000,000,000,000,000,000");
  check "money ordinary still cents" (Tui_util.money 1234.5 = "$1,234.50")

(* --- util/session.ts sessionFamily empty parentID --- *)
let () =
  let node id parent_id : Tui_util.session_node = { id; parent_id } in
  let sessions =
    [
      node "" None;
      node "root" (Some "");
      node "child" (Some "root");
      node "stray" (Some "");
    ]
  in
  let family =
    Tui_util.session_family sessions "child"
    |> List.map (fun (s, _) -> s.Tui_util.id)
  in
  check "empty parentID does not walk to empty-id session"
    (family = [ "child" ]);
  let family =
    Tui_util.session_family sessions "" |> List.map (fun (s, _) -> s.Tui_util.id)
  in
  check "empty-id session has no empty-parent children" (family = [])

(* --- family cost: empty parent, negative + duplicate entries --- *)
let () =
  let entry id ?parent_id ~cost () =
    Tui_dialog.make_session_entry ~id ?parent_id ~cost ~title:id ()
  in
  let root = Session.create_new ~parentID:"" () in
  let sessions =
    [
      entry root.Session.id ~cost:1.0 ();
      entry "ses_child" ~parent_id:root.Session.id ~cost:2.0 ();
      entry "ses_child" ~parent_id:root.Session.id ~cost:2.0 ();
      entry "ses_neg" ~parent_id:root.Session.id ~cost:(-0.5) ();
      entry "ses_empty_parent" ~parent_id:"" ~cost:10.0 ();
    ]
  in
  let total, sub = Tui_wiring.family_costs ~sessions root ~own_cost:1.0 in
  check "family cost raw sum once per id" (total = 2.5 && sub = 1.5);
  let sessions =
    [
      entry root.Session.id ~cost:1.0 ();
      entry "ses_neg" ~parent_id:root.Session.id ~cost:(-3.0) ();
    ]
  in
  let total, sub = Tui_wiring.family_costs ~sessions root ~own_cost:1.0 in
  check "family cost negative lowers total, subagent floored"
    (total = -2.0 && sub = 0.0)

(* --- session tabs duplicate ids --- *)
let () =
  let tab id title = Tui_sidebar.make_tab ~title id in
  let ids tabs =
    List.map (fun (t : Tui_sidebar.tab) -> t.session_id) tabs
  in
  let titles tabs =
    List.map
      (fun (t : Tui_sidebar.tab) -> Option.value t.title ~default:"")
      tabs
  in
  let tabs = [ tab "a" "one"; tab "a" "two"; tab "b" "bee" ] in
  check "open refreshes first duplicate only"
    (titles (Tui_sidebar.open_tab tabs (tab "a" "new"))
     = [ "new"; "two"; "bee" ]);
  let remaining, next = Tui_sidebar.close_tab tabs "a" in
  check "close filters every duplicate"
    (ids remaining = [ "b" ] && next = Some "a");
  check "move filters every duplicate"
    (ids (Tui_sidebar.move_tab tabs "a" 2) = [ "b"; "a" ]);
  let closed index title : Tui_sidebar.closed_tab =
    { tab = tab "a" title; index }
  in
  let stack = [ closed 0 "first"; closed 1 "second" ] in
  let stack', tabs', id =
    Tui_sidebar.reopen_tab_by_id stack [ tab "b" "bee" ] "a"
  in
  check "reopen by id consumes one entry"
    (id = Some "a"
     && List.length stack' = 1
     && titles (Option.value tabs' ~default:[]) = [ "first"; "bee" ]);
  let stack', tabs', id =
    Tui_sidebar.reopen_tab_by_id stack [ tab "a" "open" ] "a"
  in
  check "reopen by id already open consumes duplicates"
    (stack' = [] && tabs' = None && id = None)

(* --- session list empty parent + quickSwitchRange --- *)
let () =
  check "quickSwitchRange empty first"
    (Tui_dialog.quick_switch_range "" "ctrl+x 9" = " through ctrl+x 9");
  let entry id ?parent_id () =
    Tui_dialog.make_session_entry ~id ?parent_id ~directory:"/tmp/proj"
      ~title:id ()
  in
  let sessions =
    [ entry "ses_root" ~parent_id:"" (); entry "ses_child" ~parent_id:"ses_root" () ]
  in
  let options =
    Tui_dialog.session_options ~tabs_enabled:false
      ~pinned:[ "ses_root" ] ~directory:"/tmp/proj" ~project_id:""
      ~filter:"" sessions
  in
  check "empty-parent session lists as pinned root"
    (List.length options = 1
     && (List.hd options).Tui_dialog.category = Some "Pinned")

(* --- diff file tree UTF-16 name order --- *)
let () =
  let file name : Tui_feature.diff_file =
    { file = name; patch = ""; additions = 0; deletions = 0; status = "modified" }
  in
  (* U+10000 lead surrogate D800 sorts before U+E000 in JS *)
  let tree =
    Tui_feature.build_file_tree [ file "\u{e000}.txt"; file "\u{10000}.txt" ]
  in
  let rows = Tui_feature.flatten_file_tree tree in
  check "file tree astral before E000"
    (List.map (fun r -> r.Tui_feature.row_name) rows
     = [ "\u{10000}.txt"; "\u{e000}.txt" ])

(* --- util/diff.ts splitAddedPatch / splitPatchHunks --- *)
let () =
  check "splitAddedPatch count-0 first header blocks later"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,0 @@\n@@ -0,0 +1,1 @@\n+x\n" 10
     = None);
  check "splitAddedPatch overflowing count blocks later"
    (Tui_util.split_added_patch
       "@@ -0,0 +1,99999999999999999999999 @@\n@@ -0,0 +1,1 @@\n+x\n" 10
     = None);
  check "splitAddedPatch clean still splits"
    (match
       Tui_util.split_added_patch "@@ -0,0 +1,2 @@\n+x\n+y\n" 1
     with
     | Some chunks -> List.length chunks = 2
     | None -> false);
  let hunks =
    Tui_util.split_patch_hunks "@@ -1 +1 @@\n\n@@ -5 +5 @@\n x\n"
  in
  check "splitPatchHunks lone blank body row"
    (List.map (fun h -> h.Tui_util.hunk_rows) hunks = [ Some 1; Some 1 ]);
  let hunks = Tui_util.split_patch_hunks "@@ -1 +1 @@\n@@ -5 +5 @@\n" in
  check "splitPatchHunks empty body rows"
    (List.map (fun h -> h.Tui_util.hunk_rows) hunks = [ Some 0; Some 0 ])

(* --- permission LSP numbers / semantic label / child --- *)
let () =
  let request line character =
    Permission.make_request ~session_id:"ses_1" ~action:"lsp"
      ~resources:[]
      ~tool_input:
        (Message.Object
           [
             ("operation", Message.String "hover");
             ("path", Message.String "a.ml");
             ("line", Message.Float line);
             ("character", Message.Float character);
           ])
      ()
  in
  let _, title, lines =
    Tui_live.permission_presentation (request 1e21 1e-7)
  in
  check "lsp position JS numbers in title"
    (contains title "a.ml:1e+21:1e-7");
  check "lsp position JS numbers in lines"
    (List.mem "Position: 1e+21:1e-7" lines);
  let _, title, _ = Tui_live.permission_presentation (request (-0.) 2.5) in
  check "lsp position -0 and fraction" (contains title "a.ml:0:2.5");
  check "semantic label keeps empty title"
    (Tui_util.permission_semantic_label "shell" (Some "")
     = "Permission required: ");
  check "semantic label falls back without title"
    (Tui_util.permission_semantic_label "shell" None
     = "Permission required: shell");
  let session = Session.create_new ~parentID:"" () in
  let live =
    Tui_live.request_permission
      (Tui_live.create (Tui.create ~color_enabled:false session))
      (Permission.make_request ~session_id:session.Session.id
         ~action:"shell" ~resources:[] ())
  in
  check "empty parent permission is not child"
    (match live.Tui_live.permission with
     | Some pending -> not pending.Tui_live.child
     | None -> false)

let () = print_endline "par309 ok"
