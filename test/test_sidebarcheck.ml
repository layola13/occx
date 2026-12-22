(* sidebarcheck: sidebar Context cache row + prompt footer
   live-counts/usage/cache right cluster.
   Original v2.5.1 source: sidebar/context.tsx shows tokens +
   % used (+ $ spent); prompt/footer.tsx shows live counts
   (scripts/subagents/shells, session.child.first shortcut),
   goal, usage, ctrl+p commands. Cache share (cache.read/total)
   shown as sidebar "<n>% cached" and footer "<n>% cache". *)

open Ocaml_opencode_lib

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let () =
  (* cache_hit_percent (2.6.4): read/(input+read+write) *)
  assert
    (Tui_util.cache_hit_percent ~input:794. ~cache_read:25666.
       ~cache_write:0.
     = Some "97");
  assert
    (Tui_util.cache_hit_percent ~input:1000. ~cache_read:0.
       ~cache_write:0.
     = Some "0");
  assert
    (Tui_util.cache_hit_percent ~input:0. ~cache_read:0. ~cache_write:0.
     = None);
  (* sidebar Context section: tokens / % used / % cached *)
  let sidebar =
    Tui_sidebar.create_sidebar ~tokens:26460 ~percent:1 ~cached_percent:"97"
      ~color_enabled:false ()
  in
  let lines = Tui_sidebar.context_section ~color:false ~width:42 sidebar in
  let joined = String.concat "\n" lines in
  assert (contains joined "Context");
  assert (contains joined "26,460 tokens");
  assert (contains joined "1% used");
  assert (contains joined "97% cached");
  (* no cache row when nothing cached *)
  let sidebar =
    Tui_sidebar.create_sidebar ~tokens:100 ~percent:1 ~color_enabled:false ()
  in
  let joined =
    String.concat "\n"
      (Tui_sidebar.context_section ~color:false ~width:42 sidebar)
  in
  assert (not (contains joined "cached"));
  (* footer right cluster: live counts, usage, cache, commands;
     location stays left *)
  let model : Message.model_ref =
    { providerID = "opencode"; id = "iceman-free"; variant = None }
  in
  let session = Session.create_new () in
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build" ~model
          ~tokens:
            {
              Message.input = 794.;
              output = 0.;
              reasoning = 0.;
              cache_read = 25666.;
              cache_write = 0.;
            }
          [ Message.Text { text = "hi"; native = None } ]));
  let tui =
    Tui.create ~context_limit:2621440 ~directory:"/content/sa_all/ococ"
      ~color_enabled:false session
  in
  let live = "\u{2193} 6 subagents" in
  let footer =
    Tui.footer_line ~color:false ~prefix:[ (live, live) ] ~width:160 tui
  in
  assert (contains footer "/content/sa_all/ococ");
  assert (contains footer "\u{2193} 6 subagents  26k");
  assert (contains footer "97% cache");
  assert (contains footer "ctrl+p commands");
  (* live counts survive a long location (location truncates,
     right cluster is not dropped) *)
  let footer =
    Tui.footer_line ~color:false ~prefix:[ (live, live) ] ~width:80 tui
  in
  assert (contains footer "6 subagents");
  (* prompt_footer.rs room at 80 sheds the cache extra *)
  assert (contains footer "26k");
  assert (not (contains footer "97% cache"));
  assert (Tui.text_width footer <= 80);
  (* usage_of_session carries cached percent *)
  let tokens, _cost, _model, cached, cold =
    Tui_wiring.usage_of_session session
  in
  assert (tokens = Some 26460);
  assert (cached = Some "97");
  assert (not cold);
  print_endline "test_sidebarcheck ok"
