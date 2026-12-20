(* upstream264: 2.6.4 cache/subagents/footer mechanisms.
   cacheHitPercent formula+precision, cold start, footer extras
   shedding (promptFooterLayout). *)

open Ocaml_opencode_lib

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let () =
  (* session-turn.test.ts cases *)
  assert
    (Tui_util.cache_hit_percent ~input:0. ~cache_read:0. ~cache_write:0.
     = None);
  assert
    (Tui_util.cache_hit_percent ~input:1000. ~cache_read:0.
       ~cache_write:0.
     = Some "0");
  assert
    (Tui_util.cache_hit_percent ~input:100. ~cache_read:900.
       ~cache_write:0.
     = Some "90");
  assert
    (Tui_util.cache_hit_percent ~input:100. ~cache_read:99900.
       ~cache_write:0.
     = Some "99.9");
  assert
    (Tui_util.cache_hit_percent ~input:0. ~cache_read:10000.
       ~cache_write:0.
     = Some "100");
  (* write counts in denominator *)
  assert
    (Tui_util.cache_hit_percent ~input:100. ~cache_read:800.
       ~cache_write:100.
     = Some "80");
  (* cold start sidebar row *)
  let sidebar =
    Tui_sidebar.create_sidebar ~tokens:1000 ~percent:1
      ~cached_percent:"0" ~cold_start:true ~color_enabled:false ()
  in
  let joined =
    String.concat "\n"
      (Tui_sidebar.context_section ~color:false ~width:42 sidebar)
  in
  assert (contains joined "cold start");
  assert (contains joined "0% cached");
  (* promptFooterLayout sheds extras before core/shortcuts *)
  let items, shortcuts =
    Tui_util.prompt_footer_layout ~width:152
      ~core:[ "26.5K (1%)" ] ~extras:[ "97% cache" ]
      ~shortcuts:[ "ctrl+p commands" ]
  in
  assert (items = [ "26.5K (1%)"; "97% cache" ] && shortcuts);
  let items, shortcuts =
    Tui_util.prompt_footer_layout ~width:40 ~core:[ "26.5K (1%)" ]
      ~extras:[ "97% cache" ] ~shortcuts:[ "ctrl+p commands" ]
  in
  assert (items = [ "26.5K (1%)" ] || items = []);
  ignore shortcuts;
  (* usage_of_session cold start: earlier cache, last read=0 *)
  let model : Message.model_ref =
    { providerID = "opencode"; id = "iceman-free"; variant = None }
  in
  let session = Session.create_new () in
  let add input read =
    ignore
      (Session.add_message session
         (Message.assistant ~agent:"build" ~model
            ~tokens:
              {
                Message.input;
                output = 10.;
                reasoning = 0.;
                cache_read = read;
                cache_write = 0.;
              }
            [ Message.Text { text = "hi"; native = None } ]))
  in
  add 100. 900.;
  add 1000. 0.;
  let _tokens, _cost, _model, cached, cold =
    Tui_wiring.usage_of_session session
  in
  assert (cached = Some "0");
  assert cold;
  print_endline "test_upstream264 ok"
