(* par271: sidebar/footer/todo/subagent display deep scan vs
   opencode v2.6.6 (routes/session/sidebar.rs,
   plugins/{sidebar_context,sidebar_todo,sidebar_mcp,sidebar_limit,
   sidebar_footer,home_footer,prompt_footer}.rs,
   routes/session/messages/footer.rs,
   routes/session/tools/{todo,subagent}.rs, ui/locale.rs).

   Gaps fixed:
   - prompt footer still rendered the old TS usage line
     ("26.5K (1%) · $6.50 · 97% cache · $5.00 sub", cost always
     shown): now the ring indicator (percent only from 80%,
     warning/error roles, compact tokens, cost only under
     session.footer_cost at width >= 60 in short money, cache/sub
     behind two spaces, ring-only while the sidebar shows,
     extras shed first), the live pill is the single most
     pressing work ("⠋ 3 working" / scripts / shells, direct
     subagents counting a chain once), prefix items join with
     two spaces, and a child session shows no shortcut hints.
     "Session cost" joins the settings dialog (Session).
   - sidebar todo rows wrapped 2 cells too wide and truncated
     content away; MCP/Todo headers painted the fold arrow and
     the collapsed suffix bold base instead of base/muted; the
     getting-started "/connect" was base instead of muted;
     non-finite cost/limit rendered; a child session never
     showed the sidebar.
   - a completed todowrite without a "todos" key cleared the
     sidebar list instead of being skipped; an empty revert
     boundary hid context usage; cache-hit percent rendered
     NaN for non-finite inputs.
   - home footer kept a bottom padding row (padding bottom 0).
   - message footer: hidden-reasoning measured bytes at half
     rate instead of UTF-16 units per token; duration seconds
     rounded ties to even instead of up.
   - a subagent row whose child still works painted and
     expanded the call's error instead of hiding it. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par271: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

let indicator_text segments = String.concat "" (List.map fst segments)

(* --- prompt footer indicator (prompt_footer.rs) --- *)
let () =
  check "ring quarters"
    (List.map Tui_util.context_ring [ 0; 12; 13; 37; 38; 62; 63; 87; 88; 100 ]
     = [ "○"; "○"; "◔"; "◔"; "◑"; "◑"; "◕"; "◕"; "●"; "●" ]);
  check "compact tokens"
    (List.map Tui_util.compact_tokens
       [ 800.; 1000.; 4500.; 9950.; 429000.; 999500.; 1200000. ]
     = [ "800"; "1.0k"; "4.5k"; "10k"; "429k"; "1.0M"; "1.2M" ]);
  check "short money"
    (List.map Tui_util.short_money [ 4.31; 99.999; 312.; 3100.; 120000. ]
     = [ "$4.31"; "$100"; "$312"; "$3.1k"; "$120k" ]);
  let full =
    Tui_util.footer_indicator ~tokens:100100 ~percent:50
      ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45 ~show_cost:true
      ~width:100 ~room:60 ()
  in
  check "indicator full" (indicator_text full = "◑ 100k $1.45  99.5% cache  $0.45 sub");
  let no_cost =
    Tui_util.footer_indicator ~tokens:100100 ~percent:50
      ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45 ~width:100
      ~room:60 ()
  in
  check "indicator cost off by default"
    (indicator_text no_cost = "◑ 100k  99.5% cache");
  let narrow =
    Tui_util.footer_indicator ~tokens:100100 ~percent:50 ~cost:1.45
      ~subagent_cost:0.45 ~show_cost:true ~width:59 ~room:60 ()
  in
  check "indicator cost under 60 wide" (not (contains (indicator_text narrow) "$"));
  let cold =
    Tui_util.footer_indicator ~tokens:100100 ~percent:50
      ~cache_percent:"0" ~cold_start:true ~width:100 ~room:60 ()
  in
  check "indicator cold cache hidden" (not (contains (indicator_text cold) "cache"));
  let sidebar =
    Tui_util.footer_indicator ~tokens:100100 ~percent:86 ~cost:1.45
      ~show_cost:true ~sidebar_open:true ~width:200 ~room:80 ()
  in
  check "indicator ring only beside sidebar" (indicator_text sidebar = "◕");
  (* percent lead only from 80, warning then error *)
  let lead percent =
    Tui_util.footer_indicator ~tokens:1000 ~percent ~width:100 ~room:60 ()
  in
  check "percent hidden under 80" (indicator_text (lead 79) = "◕ 1.0k");
  check "percent warning at 80"
    (List.mem ("80%", Tui_util.Footer_warning) (lead 80));
  check "percent error at 95" (List.mem ("95%", Tui_util.Footer_error) (lead 95));
  (* shedding: sub, then cache, then cost, then tokens *)
  let shed room =
    indicator_text
      (Tui_util.footer_indicator ~tokens:100100 ~percent:50
         ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45
         ~show_cost:true ~width:100 ~room ())
  in
  check "shed sub first" (shed 30 = "◑ 100k $1.45  99.5% cache");
  check "shed cache next" (shed 16 = "◑ 100k $1.45");
  check "shed cost next" (shed 10 = "◑ 100k");
  check "shed tokens last" (shed 1 = "◑");
  check "shed to nothing" (shed 0 = "");
  check "footer room" (Tui_util.prompt_footer_room 100 = 64
                       && Tui_util.prompt_footer_room 40 = 16)

(* --- footer_line wiring --- *)
let footer_tui ?parentID () =
  let session =
    Session.create_new ?parentID ~title:"Fix the parser" ()
  in
  let model : Message.model_ref =
    { providerID = "opencode"; id = "iceman-free"; variant = None }
  in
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
  Tui.create ~directory:"/tmp/proj" ~color_enabled:false
    ~context_limits:[ ("opencode/iceman-free", 2621440) ]
    session

let () =
  let tui = footer_tui () in
  let line = Tui.footer_line ~color:false ~cost:(6.5, 5.0) ~width:160 tui in
  check "footer ring tokens cache" (contains line "○ 26k  97% cache");
  check "footer cost hidden by default" (not (contains line "$"));
  check "footer commands hint" (contains line "ctrl+p commands");
  let line =
    Tui.footer_line ~color:false ~cost:(6.5, 5.0) ~show_cost:true
      ~width:160 tui
  in
  check "footer cost shown on setting"
    (contains line "○ 26k $6.50  97% cache  $5.00 sub");
  let line =
    Tui.footer_line ~color:false ~cost:(6.5, 5.0) ~sidebar_open:true
      ~width:160 tui
  in
  check "footer ring only beside sidebar"
    (contains line "○" && not (contains line "26k"));
  let child = footer_tui ~parentID:"ses_parent" () in
  let line = Tui.footer_line ~color:false ~width:160 child in
  check "child footer no hints"
    (contains line "26k" && not (contains line "commands")
     && not (contains line "agents"));
  let line = Tui.footer_line ~color:false ~width:40 tui in
  check "narrow footer keeps commands, sheds indicator"
    (contains line "ctrl+p commands" && not (contains line "26k"));
  (* settings dialog carries Session cost, default off *)
  (match
     List.find_opt
       (fun (setting : Tui_dialogs.setting) ->
         setting.path = [ "session"; "footer_cost" ])
       Tui_dialogs.settings
   with
   | Some setting ->
       check "session cost setting"
         (setting.title = "Session cost"
          && setting.default = Tui_dialogs.SBool false)
   | None -> check "session cost setting" false)

(* --- sidebar sections --- *)
let () =
  let shown = Tui_sidebar.sidebar_shown in
  let closed = Tui_sidebar.create_sidebar () in
  let opened = Tui_sidebar.create_sidebar ~open_:true () in
  check "child sidebar auto wide shown (sidebar.rs wanted)"
    (shown ~is_child:true ~config_hide:false ~wide:true closed);
  check "child sidebar open narrow shown (overlay)"
    (shown ~is_child:true ~config_hide:true ~wide:false opened);
  (* todo wrap keeps every word *)
  let content =
    "alpha bravo charlie delta echo foxtrot golf hotel india juliet"
  in
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~todos:[ { Tui_sidebar.content; status = Pending } ]
      ()
  in
  let text = join (Tui_sidebar.todo_section ~width:42 sidebar) in
  List.iter
    (fun word -> check ("todo word kept " ^ word) (contains text word))
    (String.split_on_char ' ' content);
  (* header spans: arrow base, title bold, suffix muted *)
  let theme = Tui_theme.default in
  let fg_param (color : Tui_theme.color) =
    Printf.sprintf "38;2;%d;%d;%d" color.r color.g color.b
  in
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:true ~todo_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Pending };
          { Tui_sidebar.content = "two"; status = In_progress };
          { Tui_sidebar.content = "three"; status = Completed };
        ]
      ()
  in
  let header = List.hd (Tui_sidebar.todo_section ~width:42 sidebar) in
  check "todo header arrow not bold"
    (contains header (fg_param theme.text_base ^ ";48;2")
     && contains header "▶ ");
  check "todo header title bold" (contains header "\027[1;");
  check "todo header suffix muted"
    (contains header (fg_param theme.text_muted)
     && contains header " (2 remaining)");
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:true ~mcp_open:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Connected };
          { Tui_sidebar.name = "b"; status = Failed };
          { Tui_sidebar.name = "c"; status = Needs_auth };
        ]
      ()
  in
  let header = List.hd (Tui_sidebar.mcp_section ~width:42 sidebar) in
  check "mcp header suffix muted"
    (contains header (fg_param theme.text_muted)
     && contains header " (1 active, 2 errors)");
  (* onboarding /connect muted *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:true ~onboarding:true ()
  in
  let text = join (Tui_sidebar.onboarding_lines ~width:42 ~height:30 sidebar) in
  check "onboarding connect muted"
    (contains text (fg_param theme.text_muted) && contains text "/connect");
  (* sidebar_context.rs: a non-finite cost sanitizes away, so
     alone it hides the section (par425); a non-finite limit
     left still shows its row *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~cost:Float.infinity
      ~subagent_cost:Float.nan ()
  in
  check "context infinite cost hidden"
    (Tui_sidebar.context_section ~width:42 sidebar = []);
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false
      ~limit_left:Float.infinity ()
  in
  check "limit infinite shown"
    (contains (join (Tui_sidebar.limit_section ~width:42 sidebar)) "remaining")

(* --- todo source + context boundary + cache percent --- *)
let tool_part name input =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state = Message.Completed { input; content = []; metadata = None };
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let todo_input contents =
  [
    ( "todos",
      Message.Array
        (List.map
           (fun content ->
             Message.Object
               [
                 ("content", Message.String content);
                 ("status", Message.String "pending");
               ])
           contents) );
  ]

let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let session_with parts_list =
    let session = Session.create_new () in
    List.iter
      (fun parts ->
        ignore
          (Session.add_message session
             (Message.assistant ~agent:"build" ~model parts)))
      parts_list;
    session
  in
  let kept =
    session_with
      [
        [ tool_part "todowrite" (todo_input [ "first" ]) ];
        [ tool_part "todowrite" [] ];
      ]
  in
  (* par305: TS sessionTodos/parseTodos clears on a missing
     "todos" key; the cli-rs skip this line first took does not
     match the shipped TS surface *)
  check "todowrite without todos key clears list"
    (Tui_wiring.todos_of_session kept = []);
  let cleared =
    session_with
      [
        [ tool_part "todowrite" (todo_input [ "first" ]) ];
        [ tool_part "todowrite" [ ("todos", Message.String "nope") ] ];
      ]
  in
  check "todowrite non-array clears list"
    (Tui_wiring.todos_of_session cleared = []);
  (* empty boundary is no boundary *)
  let session =
    session_with
      [
        [
          Message.Text { text = "hi"; native = None };
        ];
      ]
  in
  ignore
    (Session.add_message session
       (Message.assistant ~agent:"build" ~model
          ~tokens:
            {
              Message.input = 100.;
              output = 10.;
              reasoning = 0.;
              cache_read = 0.;
              cache_write = 0.;
            }
          []));
  check "empty boundary keeps usage"
    (Context_usage.of_messages ~boundary:"" (Session.history session)
     <> None);
  check "missing boundary hides usage"
    (Context_usage.of_messages ~boundary:"msg_nope" (Session.history session)
     = None);
  check "cache percent non-finite"
    (Tui_util.cache_hit_percent ~input:Float.nan ~cache_read:100.
       ~cache_write:0.
     = None
     && Tui_util.cache_hit_percent ~input:100. ~cache_read:Float.infinity
          ~cache_write:0.
        = None
     && Tui_util.cache_hit_percent ~input:Float.max_float
          ~cache_read:Float.max_float ~cache_write:0.
        = None)

(* --- message footer duration + tps --- *)
let () =
  check "duration tie up" (Tui_message.duration_ms 1250 = "1.3s");
  check "duration tie up 2" (Tui_message.duration_ms 2250 = "2.3s");
  check "duration plain" (Tui_message.duration_ms 12400 = "12.4s");
  check "duration ms" (Tui_message.duration_ms 850 = "850ms");
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let user = Message.user ~id:"msg_u" ~time_created:0L "go" in
  let assistant =
    Message.assistant ~id:"msg_a" ~agent:"build" ~model
      ~time_created:0L ~time_first_token:9000L ~time_streamed:10000L
      ~tokens:
        {
          Message.input = 100.;
          output = 10.;
          reasoning = 100.;
          cache_read = 0.;
          cache_write = 0.;
        }
      [
        Message.Reasoning
          {
            text = String.make 60 'x';
            native = None;
            time_created = None;
            time_completed = None;
          };
      ]
  in
  (* 60 UTF-16 units < 100 reasoning tokens: hidden reasoning,
     so the rate counts from request dispatch (10s), not the
     1s decode window *)
  check "tps hidden reasoning window"
    (Tui_message.turn_tokens_per_second [ user; assistant ] assistant
     = Some 11.)

(* --- subagent row error hidden while child works --- *)
let () =
  let part =
    Message.Tool
      {
        id = "tool-1";
        name = "subagent";
        executed = None;
        native = None;
        state =
          Message.Error
            {
              input =
                [
                  ("agent", Message.String "explore");
                  ("description", Message.String "scan");
                ];
              error =
                {
                  Message.type_ = "unknown";
                  message = "child blew up";
                  status = None;
                  retryAfterMs = None;
                  response_body = None;
                };
              content = None;
              metadata =
                Some [ ("sessionID", Message.String "ses_child") ];
            };
        time_created = 0L;
        time_ran = None;
        time_completed = None;
      }
  in
  let running =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~subagent_running:[ "ses_child" ]
      ~expanded_keys:[ "error tool-1" ] part
    |> join
  in
  check "subagent error hidden while running"
    (contains running "Explore Subagent — scan"
     && not (contains running "child blew up"));
  let settled =
    Tui_message.tool_part_lines ~color:false ~width:80
      ~expanded_keys:[ "error tool-1" ] part
    |> join
  in
  check "subagent error shown when settled"
    (contains settled "child blew up")

(* --- home footer bottom row + live pill --- *)
let () =
  let session = Session.create_new () in
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:80 ~height:16 tui in
  let lines =
    Tui_app.render_lines ~color:false ~width:80 ~height:16 state
  in
  check "home footer on last row"
    (List.length lines = 16
     && contains (List.nth lines 15) "2.6.6");
  (* pill: direct child active through a grandchild job counts
     once as "1 working" *)
  Background_jobs.clear ();
  let parent = Session.create "ses_root" in
  Session.add_user parent "go";
  let state =
    Tui_wiring.create_state ~width:100 ~height:30 ~directory:"."
      ~data:Tui_wiring.empty_data parent
  in
  let entry id parent_id title =
    Tui_dialog.make_session_entry ~id ?parent_id ~title ()
  in
  let state =
    Tui_app.set_sessions state
      [
        entry "ses_root" None "Root";
        entry "ses_a" (Some "ses_root") "child";
        entry "ses_a1" (Some "ses_a") "nested";
        entry "ses_b" (Some "ses_root") "idle";
      ]
  in
  let _job =
    Background_jobs.register ~session_id:"ses_a1"
      ~kind:Background_jobs.Shell ~id:"shell_nested" ~command:"sleep 9" ()
  in
  let text =
    join (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)
  in
  check "pill counts direct chain once" (contains text "1 working");
  check "pill replaces live counts" (not (contains text "subagents"));
  Background_jobs.clear ();
  print_endline "par271 ok"
