(* par564: transcript/message/part/tool rendering rescan vs
   opencode v2.6.6 (source read as text only, never compiled or
   run: packages/tui/src/routes/session/{index,message-parts,
   group-view,rows,activity-summary,message-navigation,anchors,
   mount-budget,render-context,find,gallery}.tsx/ts,
   grouping/session.ts, context/thinking.ts,
   util/{collapse-tool-output,tool-display,locale}.ts,
   packages/util/src/{session-turn,duration}.ts).

   Provable gap found and fixed: SessionTurn.tokensPerSecond
   (util/session-turn.ts) finds its steps via inputIndex, which
   returns -1 when an idle marker precedes the step with no
   user/synthetic input after it; turnSteps then slices from
   the start of history, so the rate aggregates every assistant
   step so far and an unstreamed earlier step poisons it
   (durations.length !== steps.length).  The replica's direct
   turn_tokens_per_second already did this, but the one-pass
   turn_metrics_map the footer actually reads reset its
   aggregate at every idle marker, so a step that follows a
   marker without a new prompt (e.g. after a compaction) showed
   only its own rate.  The aggregate now survives the marker
   and resets at the next input, which is also what excludes
   marker-to-input steps from the new turn; only the duration
   anchor clears at the marker.  The TurnTokenUsage Hit column
   remains the known par444 leftover, untouched.

   Rescanned without further provable gaps: activity summary
   counts/busy labels, exploration/reasoning/instruction group
   labels and completion, rows terminal/footer/shownError/
   turn-usage projection, collapse budgets, tool rows
   (read range, glob/grep counts, skill name fallback,
   subagent label, generic/execute summaries), compaction
   divider/usage, find parts/pattern, reasoning summary.  A
   sample of those edges is pinned below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par564: " ^ name)

let approx name expected = function
  | Some value -> check name (Float.abs (value -. expected) < 0.001)
  | None -> check name false

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let tokens output : Message.tokens =
  { input = 0.; output; reasoning = 0.; cache_read = 0.; cache_write = 0. }

let step id created streamed completed output =
  Message.assistant ~id ~agent:"build" ~model ~time_created:created
    ?time_streamed:streamed ~time_completed:completed
    ~tokens:(tokens output)
    [ Message.Text { text = "x"; native = None } ]

let metrics messages id =
  Hashtbl.find (Tui_message.turn_metrics_map messages) id

(* --- idle marker, then a step with no new input: the rate
       aggregates the whole history (inputIndex = -1) --- *)
let () =
  let a = step "msg_a" 0L (Some 2000L) 2000L 30. in
  let b = step "msg_b" 10000L (Some 11000L) 11000L 10. in
  let messages =
    [
      Message.user ~time_created:0L "go";
      a;
      Message.idle "succeeded";
      b;
    ]
  in
  let duration, tps = metrics messages "msg_b" in
  (* duration anchors on the step itself, not the old prompt *)
  check "post-idle duration from own creation" (duration = Some 1000);
  (* (30 + 10) tokens over (2000 + 1000)ms, not 10 over 1000 *)
  approx "post-idle tps aggregates history" (40. /. 3.) tps;
  (* the direct SessionTurn port agrees with the metrics map *)
  approx "direct tps agrees" (40. /. 3.)
    (Tui_message.turn_tokens_per_second messages b);
  (* the earlier step keeps its own turn's rate *)
  let _, tps_a = metrics messages "msg_a" in
  approx "first turn tps unchanged" 15. tps_a

(* --- an unstreamed earlier step poisons the post-idle rate --- *)
let () =
  let a = step "msg_a" 0L None 2000L 30. in
  let b = step "msg_b" 10000L (Some 11000L) 11000L 10. in
  let messages =
    [ Message.user ~time_created:0L "go"; a; Message.idle "succeeded"; b ]
  in
  let _, tps = metrics messages "msg_b" in
  check "unstreamed history poisons post-idle tps" (tps = None);
  check "direct tps poisoned too"
    (Tui_message.turn_tokens_per_second messages b = None)

(* --- the next input resets: marker-to-input steps and the old
       turn stay out of the new turn's rate --- *)
let () =
  let a = step "msg_a" 0L (Some 2000L) 2000L 30. in
  let b = step "msg_b" 10000L (Some 11000L) 11000L 10. in
  let c = step "msg_c" 20000L (Some 21000L) 21500L 20. in
  let messages =
    [
      Message.user ~time_created:0L "go";
      a;
      Message.idle "succeeded";
      b;
      Message.user ~time_created:20000L "again";
      c;
    ]
  in
  let duration, tps = metrics messages "msg_c" in
  check "new turn duration from its prompt" (duration = Some 1500);
  approx "new turn tps is its own step only" 20. tps;
  (* b still aggregates a+b in the same history *)
  let _, tps_b = metrics messages "msg_b" in
  approx "post-idle step still aggregates" (40. /. 3.) tps_b

(* --- steer inside a marker-era turn does not reset --- *)
let () =
  let a = step "msg_a" 4000L (Some 6000L) 6000L 30. in
  let b = step "msg_b" 7500L (Some 9500L) 10000L 30. in
  let messages =
    [
      Message.idle "succeeded";
      Message.user ~time_created:4000L "go";
      a;
      Message.user ~time_created:7500L "steer";
      b;
    ]
  in
  let duration, tps = metrics messages "msg_b" in
  check "steer duration from first input" (duration = Some 6000);
  approx "steer tps aggregates both steps" 15. tps

(* --- pinned rescan edges --- *)
let () =
  (* reasoningSummary: bold title block, body trimEnd only *)
  check "reasoning title and body"
    (Tui_message.reasoning_summary "**Inspecting**\n\n  body  \n"
     = (Some "Inspecting", "  body"));
  check "reasoning title needs blank line"
    (Tui_message.reasoning_summary "**Inspecting**\nbody"
     = (None, "**Inspecting**\nbody"));
  check "reasoning streaming title only"
    (Tui_message.reasoning_summary "**Inspecting**"
     = (Some "Inspecting", ""));
  (* changeCounts: negative counts show no text, unit by sum *)
  check "change counts negative additions"
    (Tui_message.change_counts (-1.) 2. = Some "-2 line");
  check "change counts both negative"
    (Tui_message.change_counts (-1.) (-1.) = Some " lines");
  check "change counts zero"
    (Tui_message.change_counts 0. 0. = None);
  (* subagentModelLabel: variant is the second #-segment only *)
  check "subagent label extra hash dropped"
    (Tui_message.subagent_model_label (Some "p/m#v#x") []
     = Some "p/m (v)");
  check "subagent label empty variant"
    (Tui_message.subagent_model_label (Some "p/m#") [] = Some "p/m");
  check "subagent label catalog name"
    (Tui_message.subagent_model_label (Some "p/m#v")
       [ ("p", "m", "Model") ]
     = Some "Model (v)");
  (* cacheReuseDrop: OpenAI 1-2 bucket exemption boundaries *)
  let openai : Message.model_ref =
    { providerID = "openai"; id = "gpt"; variant = None }
  in
  let drop previous current =
    Tui_message.cache_reuse_drop (Some (previous, openai)) (current, openai)
  in
  check "openai drop 1023 counts" (drop 2023. 1000. = Some 1023.);
  check "openai drop 1024 exempt" (drop 2024. 1000. = None);
  check "openai drop 2048 exempt" (drop 3048. 1000. = None);
  check "openai drop 2049 counts" (drop 3049. 1000. = Some 2049.);
  (* Locale.duration thresholds *)
  check "duration ms" (Tui_message.duration_ms 850 = "850ms");
  check "duration seconds" (Tui_message.duration_ms 12400 = "12.4s");
  check "duration minutes" (Tui_message.duration_ms 185000 = "3m 5s");
  check "duration hours" (Tui_message.duration_ms 7800000 = "2h 10m");
  check "duration days" (Tui_message.duration_ms 100800000 = "1d 4h")
