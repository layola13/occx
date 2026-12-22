(* par211c: startup --continue/--session resolving flow
   (cli handlers/default.ts + tui app.tsx/context/args.tsx/
   routes/home.tsx/routes/session/index.tsx) and model cost-tier
   cache support (tui util/session.ts contextUsage +
   client solid/usage.ts lastAssistantWithUsage). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par211c: " ^ name)

let resolve = Startup_target.resolve

let () =
  (* --- startup resolving --- *)
  check "resolving only continue without session"
    (Startup_target.initially_resolving ~continue_:true ~session_id:None
    && not
         (Startup_target.initially_resolving ~continue_:true
            ~session_id:(Some "ses_a"))
    && not
         (Startup_target.initially_resolving ~continue_:false
            ~session_id:None));
  (* explicit --session wins over --continue, existing or new *)
  let r =
    resolve ~session_id:(Some "ses_a") ~session_exists:true ~continue_:true
      ~continued_id:(Some "ses_b") ~prompt:(Some "hi")
  in
  check "session existing wins"
    (r.target = Startup_target.Existing_session "ses_a"
    && r.prompt_mode = Startup_target.Auto_submit);
  let r =
    resolve ~session_id:(Some "ses_new") ~session_exists:false
      ~continue_:true ~continued_id:(Some "ses_b") ~prompt:(Some "hi")
  in
  check "session missing is newSessionID, prompt auto"
    (r.target = Startup_target.New_session_id "ses_new"
    && r.prompt_mode = Startup_target.Auto_submit);
  (* --continue match opens it, prompt auto-submits there *)
  let r =
    resolve ~session_id:None ~session_exists:false ~continue_:true
      ~continued_id:(Some "ses_b") ~prompt:(Some "hi")
  in
  check "continue match"
    (r.target = Startup_target.Continued_session "ses_b"
    && r.prompt_mode = Startup_target.Auto_submit);
  (* --continue no match: home, prompt prefilled unsent *)
  let r =
    resolve ~session_id:None ~session_exists:false ~continue_:true
      ~continued_id:None ~prompt:(Some "hi")
  in
  check "continue miss home unsent"
    (r.target = Startup_target.Home
    && r.prompt_mode = Startup_target.Unsent);
  let r =
    resolve ~session_id:None ~session_exists:false ~continue_:true
      ~continued_id:None ~prompt:None
  in
  check "continue miss no prompt"
    (r.target = Startup_target.Home
    && r.prompt_mode = Startup_target.No_prompt);
  (* plain --prompt: home auto-submit; empty prompt is no prompt *)
  let r =
    resolve ~session_id:None ~session_exists:false ~continue_:false
      ~continued_id:None ~prompt:(Some "hi")
  in
  check "plain prompt auto"
    (r.target = Startup_target.Home
    && r.prompt_mode = Startup_target.Auto_submit);
  let r =
    resolve ~session_id:None ~session_exists:false ~continue_:false
      ~continued_id:None ~prompt:(Some "")
  in
  check "empty prompt none" (r.prompt_mode = Startup_target.No_prompt);

  (* --- contextUsage / cost-tier cache support --- *)
  let model : Message.model_ref =
    { id = "m1"; providerID = "prov"; variant = None }
  in
  let tokens input output reasoning cache_read cache_write : Message.tokens =
    { input; output; reasoning; cache_read; cache_write }
  in
  let assistant id usage =
    Message.assistant ~id ~agent:"build" ~model ~tokens:usage []
  in
  let compaction id =
    Message.Compaction
      {
        base = Message.base ~id ();
        reason = "auto";
        status =
          Message.Compaction_completed
            {
              model = None;
              credentialID = None;
              native_messages = None;
              native_extra = [];
              summary = "s";
              cost = None;
              tokens = None;
            };
      }
  in
  (* no cache in history, no tier support: no percent, no cold start *)
  let usage =
    Context_usage.of_messages [ assistant "msg_1" (tokens 100. 10. 5. 0. 0.) ]
  in
  (match usage with
   | Some usage ->
       check "tokens sum" (usage.tokens = 115);
       check "no support no percent"
         (usage.cached_percent = None && not usage.cold_start
         && not usage.has_cache_support)
   | None -> check "usage present" false);
  (* cost tier prices cache (any tier): support -> cold start on a
     first prompt with no cache read *)
  let free : Models_catalog.cost =
    {
      tier_size = None;
      input = 1.;
      output = 2.;
      cache_read = 0.;
      cache_write = 0.;
    }
  in
  check "tier check"
    (not (Context_usage.cost_tiers_price_cache [ free ])
    && Context_usage.cost_tiers_price_cache
         [ free; { free with tier_size = Some 200_000; cache_read = 0.1 } ]
    && Context_usage.cost_tiers_price_cache
         [ { free with cache_write = 1.25 } ]);
  let usage =
    Context_usage.of_messages ~cache_support:[ ("prov/m1", true) ]
      [ assistant "msg_1" (tokens 100. 10. 0. 0. 0.) ]
  in
  (match usage with
   | Some usage ->
       check "tier support cold start"
         (usage.has_cache_support && usage.cold_start
         && usage.cached_percent = Some "0")
   | None -> check "usage present" false);
  (* tier support for a different model does not count *)
  let usage =
    Context_usage.of_messages ~cache_support:[ ("prov/other", true) ]
      [ assistant "msg_1" (tokens 100. 10. 0. 0. 0.) ]
  in
  (match usage with
   | Some usage -> check "other model no support" (not usage.has_cache_support)
   | None -> check "usage present" false);
  (* history cache support + hit percent *)
  let usage =
    Context_usage.of_messages
      [
        assistant "msg_1" (tokens 50. 10. 0. 50. 0.);
        assistant "msg_2" (tokens 25. 10. 0. 75. 0.);
      ]
  in
  (match usage with
   | Some usage ->
       check "history support percent"
         (usage.has_cache_support && not usage.cold_start
         && usage.cached_percent = Some "75")
   | None -> check "usage present" false);
  (* lastAssistantWithUsage: completed compaction cuts off earlier
     usage; nothing after it means no usage *)
  check "compaction cutoff"
    (Context_usage.of_messages
       [ assistant "msg_1" (tokens 100. 10. 0. 0. 0.); compaction "msg_c" ]
     = None);
  let usage =
    Context_usage.of_messages
      [
        assistant "msg_1" (tokens 999. 0. 0. 0. 0.);
        compaction "msg_c";
        assistant "msg_2" (tokens 10. 1. 0. 0. 0.);
      ]
  in
  (match usage with
   | Some usage -> check "after compaction" (usage.tokens = 11)
   | None -> check "usage present" false);
  (* revert boundary: usage strictly before it; unknown boundary
     yields nothing *)
  let history =
    [
      assistant "msg_1" (tokens 10. 1. 0. 0. 0.);
      assistant "msg_2" (tokens 20. 2. 0. 0. 0.);
    ]
  in
  (match Context_usage.of_messages ~boundary:"msg_2" history with
   | Some usage -> check "boundary excludes" (usage.tokens = 11)
   | None -> check "usage present" false);
  check "unknown boundary none"
    (Context_usage.of_messages ~boundary:"msg_missing" history = None);
  (* tokens <= 0 hides *)
  check "zero tokens none"
    (Context_usage.of_messages [ assistant "msg_1" (tokens 0. 0. 0. 0. 0.) ]
     = None);

  (* sidebar wiring: tier support reaches usage_of_session *)
  let session = Session.create_new () in
  ignore
    (Session.add_message session
       (assistant "msg_1" (tokens 100. 10. 0. 0. 0.)));
  let tokens', _cost, _model, cached, cold =
    Tui_wiring.usage_of_session ~cache_support:[ ("prov/m1", true) ] session
  in
  check "sidebar tier cold start"
    (tokens' = Some 110 && cached = Some "0" && cold);
  let _tokens, _cost, _model, cached, cold =
    Tui_wiring.usage_of_session session
  in
  check "sidebar no support" (cached = None && not cold);

  (* footer: tier support shows cold-start-hidden cache extra only
     once cache reads land; percent vs last model's limit *)
  let state =
    Tui.create ~model:"m1" ~provider:"prov"
      ~context_limits:[ ("prov/m1", 220) ]
      ~cache_support_models:[ ("prov/m1", true) ]
      session
  in
  let line = Tui.footer_line ~color:false ~width:120 state in
  (* prompt_footer.rs: percent lead only from 80%; ring + tokens *)
  check "footer usage percent"
    (let needle = "◑ 110" in
     let n = String.length line and m = String.length needle in
     let rec go i = i + m <= n && (String.sub line i m = needle || go (i + 1)) in
     go 0);
  ignore
    (Session.add_message session
       (assistant "msg_2" (tokens 25. 10. 0. 75. 0.)));
  let line = Tui.footer_line ~color:false ~width:120 state in
  let contains needle =
    let n = String.length line and m = String.length needle in
    let rec go i = i + m <= n && (String.sub line i m = needle || go (i + 1)) in
    go 0
  in
  check "footer cache extra" (contains "75% cache");
  print_endline "par211c ok"
