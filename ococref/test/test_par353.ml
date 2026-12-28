(* par353: sidebar/tabs/diff/form/mini rescan vs opencode
   v2.6.6 (mini/footer.width.ts footerStatuslinePolicy +
   mini/footer.view.tsx statusText/statusColor/statusline JSX,
   cli-rs mini prompt/status.rs; read as text only).
   Sidebar/tabs/diff/form rescanned (sidebar context/limit,
   session-tabs-model, diff file tree, util/form validate):
   already match, no change there.

   Gaps fixed in the mini statusline, which previously kept
   status/esc/agent/model/provider/menu and dropped groups
   from the end until the line fit:
   - staged admission in footer.width order (work hints,
     identity 8, agent, compact context, identity 24, full
     context, cost, provider, menu, full identity, expanded
     work, expanded status), stopping at the first stage that
     does not fit with no backfilling;
   - model identity truncation to 8/24 cells with ellipsis
     (mono "..."), trimEnd before the ellipsis, variant after;
   - required groups (spinner/status/escape) are never
     dropped for optional ones and word-wrap, growing the
     footer; the busy spinner box (placeholder glyph, mono
     "*") plus its gap precede the sections;
   - armed exit/interrupt phrases shrink to statusWidth,
     busy "reconnecting" wins over the interrupt hint, the
     wide form is "esc interrupt", and status color is
     exit error / armed warning / busy-notice-status text /
     muted otherwise;
   - action groups paint key in text and label muted, display
     order puts provider before cost, provider needs a model,
     and pending prompts are the queued work group
     (ctrl+x q "N pending") instead of a notice takeover. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par353: " ^ name)

let contains text needle =
  let n = String.length needle and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let strip_ansi text =
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < String.length text do
    if text.[!i] = '\027' then begin
      while !i < String.length text && text.[!i] <> 'm' do
        incr i
      done;
      incr i
    end
    else begin
      Buffer.add_char buf text.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let trim_end text =
  let rec go n =
    if n > 0 && text.[n - 1] = ' ' then go (n - 1) else String.sub text 0 n
  in
  go (String.length text)

let plain line = trim_end (strip_ansi line)

let policy_text groups = Mini.statusline_text ~mono:false groups

let action key label expanded =
  {
    Mini.action_key = key;
    action_label = label;
    action_expanded = expanded;
  }

let () =
  (* wide: every stage admitted, display order spinner, status,
     queued, subagents, agent, model, context, provider, cost,
     menu; expanded work/status replace their compact forms *)
  let groups =
    Mini.footer_statusline_policy ~width:200 ~mono:false
      ~status:("esc stop", Some "esc interrupt")
      ~work:
        [
          (Mini.Group_queued, action "ctrl+x q" "2 pending" None);
          ( Mini.Group_subagents,
            action "\u{2193}" "1 sub" (Some "1 subagent") );
        ]
      ~model:("Big Pickle", None) ~agent:"Build"
      ~context:("12% ctx", "12.3K (12%)") ~cost:"$0.50"
      ~provider:"OpenCode"
      ~menu:(action "ctrl+p" "menu" None)
      ~spinner:"\u{25aa}" ()
  in
  check "wide order and expanded forms"
    (policy_text groups
     = "\u{25aa} esc interrupt \u{b7} ctrl+x q 2 pending \u{b7} \
        \u{2193} 1 subagent \u{b7} Build \u{b7} Big Pickle \u{b7} \
        12.3K (12%) \u{b7} OpenCode \u{b7} $0.50 \u{b7} ctrl+p menu");
  (* action parts: key text tone, label muted *)
  let menu_group =
    List.find (fun g -> g.Mini.group_id = Mini.Group_menu) groups
  in
  check "menu part tones"
    (menu_group.Mini.group_parts
     = [ ("ctrl+p", Mini.Tone_text); (" menu", Mini.Tone_muted) ]);
  (* no backfilling: identity(8) does not fit at width 19, so
     agent/menu never enter even though they would fit alone *)
  let groups =
    Mini.footer_statusline_policy ~width:19 ~mono:false
      ~status:("esc stop", None)
      ~model:("abcdefghijklmnop", None) ~agent:"Build"
      ~menu:(action "ctrl+p" "menu" None) ()
  in
  check "first non-fitting stage stops admission"
    (policy_text groups = "esc stop");
  (* identity(8) fits exactly at 20: 8-cell take plus ellipsis *)
  let groups =
    Mini.footer_statusline_policy ~width:20 ~mono:false
      ~status:("esc stop", None)
      ~model:("abcdefghijklmnop", None) ~agent:"Build" ()
  in
  check "identity truncated to 8 cells"
    (policy_text groups = "esc stop \u{b7} abcdefgh\u{2026}");
  (* variant rides after the truncated identity *)
  let groups =
    Mini.footer_statusline_policy ~width:27 ~mono:false
      ~status:("esc stop", None)
      ~model:("abcdefghijklmnop", Some "high") ()
  in
  check "variant after truncation"
    (policy_text groups = "esc stop \u{b7} abcdefgh\u{2026} [high]");
  (* a name of cells+ellipsis width is not truncated; trimEnd
     eats the spaces a take lands on *)
  let groups =
    Mini.footer_statusline_policy ~width:20 ~mono:false
      ~status:("esc stop", None) ~model:("abcdefghi", None) ()
  in
  check "cells+ellipsis name kept whole"
    (policy_text groups = "esc stop \u{b7} abcdefghi");
  let groups =
    Mini.footer_statusline_policy ~width:20 ~mono:false
      ~status:("esc stop", None) ~model:("abcd    efghijkl", None) ()
  in
  check "trimEnd before ellipsis"
    (policy_text groups = "esc stop \u{b7} abcd\u{2026}");
  (* mono ellipsis and separator *)
  let groups =
    Mini.footer_statusline_policy ~width:22 ~mono:true
      ~status:("esc stop", None) ~model:("abcdefghijklmnop", None) ()
  in
  check "mono identity"
    (Mini.statusline_text ~mono:true groups
     = "esc stop - abcdefgh...");
  (* identity widens 8 -> 24 -> full as room allows *)
  let at width =
    policy_text
      (Mini.footer_statusline_policy ~width ~mono:false
         ~status:("esc stop", None)
         ~model:("abcdefghijklmnopqrstuvwxyz0123456789", None) ())
  in
  check "identity 24 stage"
    (at 36 = "esc stop \u{b7} abcdefghijklmnopqrstuvwx\u{2026}");
  check "identity full stage"
    (at 60 = "esc stop \u{b7} abcdefghijklmnopqrstuvwxyz0123456789");
  (* required groups alone when they overflow or carry a
     newline: optional groups never crowd the fallback *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~status:("hello\nworld", None) ~model:("Big Pickle", None)
      ~agent:"Build" ~menu:(action "ctrl+p" "menu" None) ()
  in
  check "newline status keeps required only"
    (policy_text groups = "hello\nworld");
  let groups =
    Mini.footer_statusline_policy ~width:10 ~mono:false
      ~status:("a very long status", None)
      ~escape:(action "esc" "normal" None) ~agent:"Build"
      ~spinner:"\u{25aa}" ()
  in
  check "overflowing required kept whole"
    (policy_text groups
     = "\u{25aa} a very long status \u{b7} esc normal");
  (* expanded work before expanded status, each gated on fit:
     base line is 44 wide, expanded work 49, expanded status 54 *)
  let staged width =
    policy_text
      (Mini.footer_statusline_policy ~width ~mono:false
         ~status:("esc stop", Some "esc interrupt")
         ~work:
           [
             ( Mini.Group_subagents,
               action "\u{2193}" "1 sub" (Some "1 subagent") );
           ]
         ~model:("M", None) ~agent:"Build"
         ~menu:(action "ctrl+p" "menu" None) ())
  in
  check "compact forms at base width"
    (staged 44
     = "esc stop \u{b7} \u{2193} 1 sub \u{b7} Build \u{b7} M \u{b7} \
        ctrl+p menu");
  check "expanded work admitted, status still compact"
    (contains (staged 49) "1 subagent"
     && contains (staged 49) "esc stop");
  check "expanded status last"
    (contains (staged 54) "esc interrupt");
  (* statusText phrases shrink to statusWidth *)
  let session = Session.create "ses_par353" in
  let options =
    {
      Mini.default_options with
      model = Some "openai/gpt-5#high";
      agent = Some "build";
    }
  in
  let state = Mini.create ~options session in
  let exiting = { state with Mini.exit_armed = true } in
  check "exit phrase full"
    (Mini.status_text ~width:80 exiting = "Press ctrl+c again to exit");
  check "exit phrase medium"
    (Mini.status_text ~width:20 exiting = "ctrl+c again to exit");
  check "exit phrase short"
    (Mini.status_text ~width:18 exiting = "ctrl+c again: exit");
  check "exit phrase shortest fallback"
    (Mini.status_text ~width:10 exiting = "ctrl+c exit");
  let armed =
    { state with Mini.phase = Mini.Running; interrupt_armed = true }
  in
  check "interrupt phrase full"
    (Mini.status_text ~width:80 armed = "Press esc again to interrupt");
  check "interrupt phrase accounts spinner box"
    (Mini.status_text ~width:17 armed = "esc again: stop");
  check "interrupt phrase shortest"
    (Mini.status_text ~width:13 armed = "esc stop");
  (* busy reconnecting wins; idle status and shell fallbacks *)
  let running =
    { state with Mini.phase = Mini.Running; status = " reconnecting " }
  in
  check "reconnecting wins over esc stop"
    (Mini.status_text ~width:80 running = "reconnecting");
  check "busy esc stop"
    (Mini.status_text ~width:80 { state with Mini.phase = Mini.Running }
     = "esc stop");
  check "notice trimmed with JS whitespace"
    (Mini.status_text ~width:80
       { state with Mini.notice = "\u{a0}hello\u{a0}" }
     = "hello");
  (* statusline integration: spinner box, expanded esc
     interrupt at width, agent/model/provider/menu order *)
  let busy = { state with Mini.phase = Mini.Running } in
  check "busy wide statusline"
    (plain (Mini.statusline ~width:80 busy)
     = "\u{25aa} esc interrupt \u{b7} Build \u{b7} gpt-5 [high] \
        \u{b7} OpenAI \u{b7} ctrl+p menu");
  check "idle wide statusline"
    (plain (Mini.statusline ~width:80 state)
     = "Build \u{b7} gpt-5 [high] \u{b7} OpenAI \u{b7} ctrl+p menu");
  (* narrow: identity(8) admitted before agent, menu last *)
  check "narrow statusline stages"
    (plain (Mini.statusline ~width:20 state)
     = "Build \u{b7} gpt-5 [high]");
  (* shell escape is a required action group; no menu/agent *)
  let shell = { state with Mini.mode = Mini.Shell } in
  check "shell statusline"
    (plain (Mini.statusline ~width:80 shell) = "Shell \u{b7} esc normal");
  (* footer hidden: status empty, menu still staged *)
  let hidden =
    {
      state with
      Mini.options = { options with Mini.footer_show = false };
    }
  in
  check "footer hidden keeps menu"
    (plain (Mini.statusline ~width:80 hidden) = "ctrl+p menu");
  (* provider without a model never shows *)
  let no_model = { state with Mini.model = "" } in
  check "provider needs model"
    (not (contains (plain (Mini.statusline ~width:80 no_model)) "OpenAI"));
  (* required status word-wraps and grows the footer *)
  let noticed =
    { state with Mini.notice = "one two three four five six" }
  in
  let lines = Mini.statusline_lines ~width:12 noticed in
  check "notice wraps to multiple rows" (List.length lines > 1);
  check "wrapped rows keep every word"
    (contains (String.concat " " (List.map plain lines)) "one two"
     && contains (String.concat " " (List.map plain lines)) "six");
  check "footer grows with wrapped status"
    (List.length (Mini.footer_lines ~width:12 ~height:24 noticed)
     > List.length (Mini.footer_lines ~width:80 ~height:24 noticed));
  (* status colors: exit error, armed warning, busy text,
     idle muted *)
  let theme = Mini.mini_theme in
  check "exit color"
    (Mini.status_color exiting = theme.Tui_theme.text_feedback_error.base);
  check "armed color"
    (Mini.status_color armed
     = theme.Tui_theme.text_feedback_warning.base);
  check "busy color" (Mini.status_color busy = theme.Tui_theme.text_base);
  check "idle color" (Mini.status_color state = theme.Tui_theme.text_muted);
  (* queued prompts: work group beside agent/model/menu, not a
     takeover; wired through Mini_live pending *)
  check "queued group in statusline"
    (plain (Mini.statusline ~queued:2 ~width:80 state)
     = "ctrl+x q 2 pending \u{b7} Build \u{b7} gpt-5 [high] \u{b7} \
        OpenAI \u{b7} ctrl+p menu");
  let live = Mini_live.create ~options session in
  let queued =
    {
      Mini_service.message_id = "msg_par353";
      text = "later";
      delivery = Mini_service.Queue;
      admitted_at = 0L;
      files = [];
      mentions = [];
    }
  in
  let live = { live with Mini_live.pending = [ queued ] } in
  let footer =
    Mini_live.footer_lines ~width:80 ~height:24 live
    |> List.map plain |> String.concat "\n"
  in
  check "pending wired as queued group"
    (contains footer "ctrl+x q 1 pending" && contains footer "Build");
  print_endline "test_par353 ok"
