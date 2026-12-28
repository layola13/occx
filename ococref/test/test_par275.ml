(* par275: transcript / message rendering / scroll-selection
   deep scan vs opencode v2.6.6 (routes/session/index.tsx,
   routes/session/rows.ts, routes/session/message-parts.tsx,
   routes/session/message-navigation.ts, util/scroll.ts,
   util/selection.ts).

   Gaps fixed:
   - debug.turn_tokens had no transcript row at all: rows.ts
     turn-usage accumulation (idle-closed turns, legacy
     terminal-step turns, previous-turn cache, completed
     compaction resetting cache continuity) and the
     TurnTokenUsage rendering (collapsed summary, expanded
     per-step table, verbose tool lists, cache-reuse drops
     with the OpenAI 1-2 bucket exemption) were missing.
   - an idle marker repeating the error already shown by the
     turn's last step or a failed compaction rendered the
     error a second time (rows.ts shownError). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par275: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let count_occurrences haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i acc =
    if i + n > h then acc
    else go (i + 1) (if String.sub haystack i n = needle then acc + 1 else acc)
  in
  go 0 0

let join = String.concat "\n"

let model provider id : Message.model_ref =
  { providerID = provider; id; variant = None }

let tokens ~input ~output ~cache_read =
  {
    Message.input;
    output;
    reasoning = 0.;
    cache_read;
    cache_write = 0.;
  }

let step ~id ~finish ~model ~tokens content =
  Message.assistant ~id ~agent:"build" ~model ~finish ~tokens
    ~time_created:0L ~time_completed:1000L content

let text_part text = Message.Text { text; native = None }

let render ?(turn_tokens = Tui_message.Turn_tokens_on) ?(expanded_groups = [])
    messages =
  join
    (Tui_message.render_messages ~color:false ~width:100 ~turn_tokens
       ~expanded_groups messages)

(* --- collapsed summary: idle closes the turn, latest step --- *)
let () =
  let m = model "anthropic" "claude" in
  let user = Message.user ~id:"msg_u" ~time_created:0L "go" in
  let s1 =
    step ~id:"msg_a1" ~finish:"tool-calls" ~model:m
      ~tokens:(tokens ~input:100. ~output:50. ~cache_read:900.)
      [ text_part "first" ]
  in
  let s2 =
    step ~id:"msg_a2" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:200. ~output:80. ~cache_read:1000.)
      [ text_part "done" ]
  in
  let idle = Message.idle "completed" in
  let out = render [ user; s1; s2; idle ] in
  (* latest: total 1280, new 280, cached 1000, hit 1000/1200=83% *)
  check "collapsed summary"
    (contains out
       "   + Tokens: 2 steps \xc2\xb7 latest: 280 new \xc2\xb7 1,000 cached \
        (83%) \xc2\xb7 1,280 total");
  check "no bust when cache grows" (not (contains out "cache bust"));
  (* off by default *)
  let off =
    render ~turn_tokens:Tui_message.Turn_tokens_off [ user; s1; s2; idle ]
  in
  check "off hides row" (not (contains off "Tokens:"));
  (* expanded table *)
  let expanded =
    render ~expanded_groups:[ Tui_message.turn_usage_key "msg_a1" ]
      [ user; s1; s2; idle ]
  in
  check "expanded header" (contains expanded "- Tokens: 2 steps");
  check "expanded columns" (contains expanded "Step");
  check "expanded tool-call row"
    (contains expanded "tool-call" && contains expanded "1,050");
  check "expanded stop row" (contains expanded "stop");
  (* group summary span: header row is the click target *)
  let rows =
    Tui_message.group_summary_rows ~color:false ~width:100
      ~turn_tokens:Tui_message.Turn_tokens_on [ user; s1; s2; idle ]
  in
  check "summary span registered"
    (List.mem_assoc (Tui_message.turn_usage_key "msg_a1") rows)

(* --- legacy history (no idle): terminal step flushes --- *)
let () =
  let m = model "p" "m" in
  let user = Message.user ~id:"msg_u" ~time_created:0L "go" in
  let s1 =
    step ~id:"msg_a1" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:10. ~output:5. ~cache_read:0.)
      [ text_part "hi" ]
  in
  let out = render [ user; s1 ] in
  check "legacy flush" (contains out "\n\n   + Tokens: 1 step");
  check "legacy totals"
    (contains out
       "latest: 15 new \xc2\xb7 0 cached (0%) \xc2\xb7 15 total");
  (* zero-token steps are filtered; an all-zero turn shows no row *)
  let zero =
    step ~id:"msg_a2" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:0. ~output:0. ~cache_read:0.)
      [ text_part "hi" ]
  in
  check "zero turn no row" (not (contains (render [ user; zero ]) "Tokens:"))

(* --- cache reuse drop across steps and turns --- *)
let () =
  let m = model "anthropic" "claude" in
  let user = Message.user ~id:"msg_u" ~time_created:0L "go" in
  let s1 =
    step ~id:"msg_a1" ~finish:"tool-calls" ~model:m
      ~tokens:(tokens ~input:100. ~output:10. ~cache_read:5000.)
      [ text_part "a" ]
  in
  let s2 =
    step ~id:"msg_a2" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:4000. ~output:10. ~cache_read:1000.)
      [ text_part "b" ]
  in
  let out =
    render ~expanded_groups:[ Tui_message.turn_usage_key "msg_a1" ]
      [ user; s1; s2; Message.idle "completed" ]
  in
  check "bust counted in summary" (contains out "! 1 likely cache bust");
  check "bust detail line"
    (contains out
       "! Likely cache bust: 4,000 fewer cached tokens than the previous step");
  (* previous turn's cache seeds the next turn *)
  let user2 = Message.user ~id:"msg_u2" ~time_created:0L "again" in
  let s3 =
    step ~id:"msg_a3" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:900. ~output:10. ~cache_read:100.)
      [ text_part "c" ]
  in
  let out2 =
    render [ user; s1; s2; Message.idle "completed"; user2; s3; Message.idle "completed" ]
  in
  check "cross-turn bust" (count_occurrences out2 "likely cache bust" = 2);
  (* model switch: no drop *)
  let other = model "anthropic" "other" in
  check "model switch no drop"
    (Tui_message.cache_reuse_drop (Some (5000., m)) (100., other) = None);
  check "variant switch no drop"
    (Tui_message.cache_reuse_drop (Some (5000., m))
       (100., { m with variant = Some "high" })
     = None);
  (* OpenAI 1-2 bucket exemption *)
  let openai = model "openai" "gpt" in
  check "openai bucket exempt"
    (Tui_message.cache_reuse_drop (Some (3000., openai)) (1500., openai)
     = None);
  check "openai big drop counts"
    (Tui_message.cache_reuse_drop (Some (9000., openai)) (1000., openai)
     = Some 8000.);
  check "no previous no drop"
    (Tui_message.cache_reuse_drop None (100., m) = None)

(* --- verbose: tool-call step lists its tools --- *)
let () =
  let m = model "p" "m" in
  let tool =
    Message.Tool
      {
        id = "tool-1";
        name = "read";
        executed = None;
        native = None;
        state =
          Message.Completed
            {
              input =
                [
                  ("path", Message.String "lib/tui.ml");
                  ("offset", Message.Int 10);
                  ("verbose", Message.Bool true);
                  ("nested", Message.Object [ ("x", Message.Int 1) ]);
                ];
              content = [];
              metadata = None;
            };
        time_created = 0L;
        time_ran = None;
        time_completed = Some 1L;
      }
  in
  let s1 =
    step ~id:"msg_a1" ~finish:"tool-calls" ~model:m
      ~tokens:(tokens ~input:10. ~output:5. ~cache_read:0.)
      [ tool ]
  in
  let s2 =
    step ~id:"msg_a2" ~finish:"stop" ~model:m
      ~tokens:(tokens ~input:10. ~output:5. ~cache_read:0.)
      [ text_part "done" ]
  in
  let messages =
    [ Message.user ~id:"msg_u" ~time_created:0L "go"; s1; s2; Message.idle "completed" ]
  in
  let verbose =
    render ~turn_tokens:Tui_message.Turn_tokens_verbose
      ~expanded_groups:[ Tui_message.turn_usage_key "msg_a1" ]
      messages
  in
  check "verbose tool summary"
    (contains verbose "read" && contains verbose "lib/tui.ml  offset: 10  verbose: true");
  check "verbose drops non-primitive" (not (contains verbose "nested"));
  let plain =
    render ~expanded_groups:[ Tui_message.turn_usage_key "msg_a1" ] messages
  in
  check "non-verbose hides tool list"
    (not (contains plain "offset: 10"));
  check "tool summary primary key order"
    (Tui_message.turn_token_tool_summary tool
     = "lib/tui.ml  offset: 10  verbose: true")

(* --- idle error dedup (rows.ts shownError) --- *)
let () =
  let m = model "p" "m" in
  let error : Message.error =
    {
      type_ = "provider.error";
      message = "boom";
      status = None;
      retryAfterMs = None;
      response_body = None;
    }
  in
  let failed =
    Message.assistant ~id:"msg_a1" ~agent:"build" ~model:m ~error
      ~time_created:0L ~time_completed:1000L [ text_part "partial" ]
  in
  let user = Message.user ~id:"msg_u" ~time_created:0L "go" in
  let repeated =
    render ~turn_tokens:Tui_message.Turn_tokens_off
      [ user; failed; Message.idle ~error "error" ]
  in
  check "idle repeat deduped" (count_occurrences repeated "Error: boom" = 1);
  let different =
    render ~turn_tokens:Tui_message.Turn_tokens_off
      [
        user;
        failed;
        Message.idle ~error:{ error with message = "other failure" } "error";
      ]
  in
  check "idle different error shown"
    (contains different "Error: boom"
    && contains different "Error: other failure");
  let standalone =
    render ~turn_tokens:Tui_message.Turn_tokens_off
      [ user; Message.idle ~error "error" ]
  in
  check "idle standalone error shown" (contains standalone "Error: boom");
  (* a later turn's idle repeats nothing: shownError cleared *)
  let again =
    render ~turn_tokens:Tui_message.Turn_tokens_off
      [
        user;
        failed;
        Message.idle ~error "error";
        Message.user ~id:"msg_u2" ~time_created:0L "retry";
        Message.idle ~error "error";
      ]
  in
  check "shownError cleared after idle"
    (count_occurrences again "Error: boom" = 2)

(* --- config string mapping --- *)
let () =
  check "turn_tokens_of_string"
    (Tui_message.turn_tokens_of_string "verbose"
     = Tui_message.Turn_tokens_verbose
    && Tui_message.turn_tokens_of_string "on" = Tui_message.Turn_tokens_on
    && Tui_message.turn_tokens_of_string "off" = Tui_message.Turn_tokens_off
    && Tui_message.turn_tokens_of_string "junk" = Tui_message.Turn_tokens_off);
  check "locale_int"
    (List.map Tui_message.locale_int [ 0.; 999.; 1000.; 1234567.; -1234. ]
     = [ "0"; "999"; "1,000"; "1,234,567"; "-1,234" ])

let () = print_endline "par275 ok"
