(* par561: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,mcp,todo,footer}.tsx,
   feature-plugins/system/diff-viewer.tsx +
   diff-viewer-file-tree{,-utils}.ts(x), component/patch-diff.tsx,
   routes/session/{sidebar,form}.tsx, util/{diff,form,todo}.ts,
   mini/{form.shared,footer.width,mono,verbosity}.ts).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   settled by earlier lanes -- initial form selection reading the
   merged answer, empty form placeholder, tree row status for an
   out-of-range index, mono ballot-box -- left as they stand).
   This test pins edge semantics probed in this lane that
   earlier lines did not pin; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par561: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- sidebar mcp/todo (mcp.tsx vs todo.tsx): at two rows or
       fewer a stored-closed MCP section still prints its
       "(N active...)" summary (Show when={!open}) while its rows
       stay visible (<= 2 || open); Todo's remaining summary
       additionally requires > 2, so it never prints there --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
        ]
      ~mcp_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.Completed };
        ]
      ~todo_open:false ()
  in
  let mcp = Tui_sidebar.mcp_section ~width:42 sidebar in
  check "mcp closed at two keeps summary and rows"
    (any_line "(1 active, 1 error)" mcp && any_line "Connected" mcp
     && any_line "Error" mcp && not (any_line "▶" mcp));
  let todo = Tui_sidebar.todo_section ~width:42 sidebar in
  check "todo closed at two has no summary, rows shown"
    (not (any_line "remaining" todo) && any_line "one" todo
     && any_line "two" todo && not (any_line "▶" todo))

(* --- sidebar context (context.tsx): the subagents row nests
       under cost > 0, so a subagent amount alone (tokens
       present) prints no money rows; the cache row is its own
       Show under usage, independent of percent, and coldStart
       replaces the percent text --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~tokens:100
      ~subagent_cost:5. ()
  in
  let context = Tui_sidebar.context_section ~width:42 sidebar in
  check "subagents row needs spent row"
    (any_line "100 tokens" context && not (any_line "subagents" context)
     && not (any_line "spent" context));
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~tokens:100
      ~cached_percent:"0" ~cold_start:true ~cost:6.5 ~subagent_cost:5. ()
  in
  let context = Tui_sidebar.context_section ~width:42 sidebar in
  check "cold start cache row without percent"
    (any_line "cold start" context && any_line "0% cached" context
     && not (any_line "% used" context)
     && any_line "$6.50 spent" context
     && any_line "$5.00 subagents" context)

(* --- diff source detail / body switch (diff-viewer.tsx
       sourceDetail + DiffViewerContent Switch): working reads
       "vs HEAD" before the error branch, turn only ever reports
       its error, a loading branch source resolves before any
       known base; loading wins the body over error, and the
       unavailable body is committed-only --- *)

let () =
  let detail = Tui_feature.diff_source_detail in
  check "working detail beats error"
    (detail ~loading:false ~mode:"working"
       ~detail:(Some "Base or diff unavailable")
     = Some "vs HEAD");
  check "turn detail only on error"
    (detail ~loading:true ~mode:"turn" ~detail:None = None
     && detail ~loading:false ~mode:"turn"
          ~detail:(Some "Diff unavailable")
        = Some "Diff unavailable");
  check "branch loading resolves before base"
    (detail ~loading:true ~mode:"branch" ~detail:(Some "vs main")
     = Some "Resolving diff…");
  let body = Tui_feature.diff_body_state in
  check "diff body loading beats error"
    (body ~loading:true ~mode:"branch"
       ~detail:(Some "Base or diff unavailable") ~file_count:0
     = Tui_feature.Diff_loading);
  check "diff body unavailable committed only"
    (body ~loading:false ~mode:"committed"
       ~detail:(Some "Base not reported") ~file_count:3
     = Tui_feature.Diff_unavailable
     && body ~loading:false ~mode:"branch"
          ~detail:(Some "Base not reported") ~file_count:0
        = Tui_feature.Diff_empty)

(* --- mini statusline (footer.width.ts): a newline in a
       required group returns the required layout untouched,
       and a newline stage breaks the stage walk instead of
       being skipped -- later, shorter groups never backfill --- *)

let () =
  let text groups = Mini.statusline_text ~mono:false groups in
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~status:("a\nb", None) ~cost:"$1.00" ()
  in
  check "statusline required newline stops stages"
    (text groups = "a\nb");
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false ~agent:"a\nb"
      ~cost:"$1.00" ~provider:"prov" ()
  in
  check "statusline newline stage breaks, no backfill" (groups = [])

(* --- mini form (util/form.ts via form.shared.ts): the
       required-empty check precedes the type checks, an
       optional empty string still runs length/option checks,
       an empty options array is present (not textual, rejects
       every answer), duplicate multiselect picks validate,
       array answers select row 0 while an unmatched custom
       string selects the custom row, and formLabel keeps an
       empty title (nullish, not falsy) --- *)

let () =
  let open Mini_service in
  let number =
    form_field ~key:"n" ~required:true F_number
  in
  check "form required empty beats type check"
    (form_validate_value number (Some (Str "")) = Some "Answer required");
  let text = form_field ~key:"t" ~min_length:3 F_string in
  check "form optional empty still length-checked"
    (form_validate_value text (Some (Str ""))
     = Some "Must be at least 3 characters");
  let choice = form_field ~key:"c" ~options:[] F_string in
  check "form empty options present"
    (not (form_textual (Some choice))
     && form_validate_value choice (Some (Str "x"))
        = Some "Select an available option");
  let multi =
    form_field ~key:"m"
      ~options:[ { value = "a"; label = "A"; description = None } ]
      F_multiselect
  in
  check "form duplicate multiselect picks validate"
    (form_validate_value multi (Some (Str_list [ "a"; "a" ])) = None);
  check "form selected array row zero"
    (form_selected (Some multi) (Some (Str_list [ "a" ])) = 0);
  let custom =
    form_field ~key:"c" ~custom:true
      ~options:[ { value = "a"; label = "A"; description = None } ]
      F_string
  in
  check "form selected unmatched custom row"
    (form_selected (Some custom) (Some (Str "z")) = 1);
  let untitled =
    form_field ~key:"k" ~title:"" ~url:"https://example.com" F_external
  in
  check "form label empty title kept" (form_label untitled = "");
  let ext_field =
    form_field ~key:"k" ~url:"https://example.com" F_external
  in
  check "form label external url" (form_label ext_field = "https://example.com")
