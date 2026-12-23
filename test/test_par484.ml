(* par484: transcript/markdown/tool/footer rescan vs opencode
   v2.6.6 (Rust TUI packages/cli-rs/crates/tui/src/routes/
   session/messages/{footer,list,errors}.rs; original read as
   text only, never compiled or run).

   Leftover from par480: with no catalog loaded at all
   (model_names = [], the original's models defaulting to
   empty in list.rs Context construction), the assistant
   footer and the usage-limit notice still fell back to the
   caller's currently-selected model label, which tui_live
   passes as tui.model_label -- a label that may even read
   "<id> (unavailable)" (tui_wiring parsed()).  The original
   Context::model_name (list.rs) has no such fallback: catalog
   name, else the message's own "provider/id"; limit_notice
   (errors.rs) falls back to the bare model id.  Fixed in
   assistant_footer_lines; the selected label now never leaks
   into another message's footer. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par484: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let join = String.concat "\n"

let assistant ~id ~provider ~model_id ?error () =
  Message.assistant ~id ~agent:"build" ~finish:"stop" ?error
    ~time_created:1000L ~time_completed:3000L
    ~model:{ Message.id = model_id; providerID = provider; variant = None }
    [ Message.Text { text = "hi"; native = None } ]

let () =
  let old =
    assistant ~id:"msg_old" ~provider:"anthropic" ~model_id:"sonnet" ()
  in
  (* no catalog: footer is the message's own provider/id, not
     the selected model's label *)
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember" old)
  in
  check "footer no catalog provider/id"
    (contains rendered "Build · anthropic/sonnet");
  check "footer no catalog not selected label"
    (not (contains rendered "Muse Ember"));
  (* the "(unavailable)" selected label must not leak either *)
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"ember (unavailable)" old)
  in
  check "footer no unavailable leak"
    (not (contains rendered "unavailable"));
  check "footer still provider/id with unavailable label"
    (contains rendered "anthropic/sonnet");
  (* two messages, no catalog: each footer names its own model *)
  let other =
    assistant ~id:"msg_other" ~provider:"opencode" ~model_id:"ember" ()
  in
  let rendered =
    join
      (Tui_message.render_messages ~color:false ~width:80
         ~model_name:"Muse Ember" [ old; other ])
  in
  check "first footer own model" (contains rendered "anthropic/sonnet");
  check "second footer own model" (contains rendered "opencode/ember");
  (* catalog loaded still resolves the display name (par480) *)
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember"
         ~model_names:[ ("anthropic", "sonnet", "Claude Sonnet") ]
         old)
  in
  check "footer catalog name" (contains rendered "Build · Claude Sonnet");
  (* limit notice with no catalog: bare model id, not the
     selected label *)
  let limited =
    assistant ~id:"msg_lim" ~provider:"anthropic" ~model_id:"sonnet"
      ~error:
        {
          Message.type_ = "provider.model-budget-limit";
          message = "limit";
          status = None;
          retryAfterMs = None;
          response_body = None;
        }
      ()
  in
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember" limited)
  in
  check "limit notice no catalog bare id"
    (contains rendered "sonnet usage limit reached");
  check "limit notice not selected label"
    (not (contains rendered "Muse Ember"));
  (* tui_live path: render_lines threads no catalog, and the
     selected label on Tui.state must not relabel the footer *)
  let session = Session.create_new () in
  ignore (Session.add_message session old);
  let tui =
    Tui.create ~model:"ember" ~provider:"opencode"
      ~model_label:"ember (unavailable)" ~directory:"/tmp"
      ~color_enabled:false session
  in
  let state = Tui_live.create ~width:80 ~height:24 tui in
  let rendered =
    join (Tui_live.render_lines ~color:false ~width:80 ~height:24 state)
  in
  check "tui_live footer provider/id"
    (contains rendered "anthropic/sonnet");
  print_endline "test_par484 ok"
