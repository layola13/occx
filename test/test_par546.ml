(* par546: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   local-attachment}, prompt/{parse,display,content,mention,
   history,stash,frecency,attachment,codec,traits,
   reference-completion,directory-completion,
   directory-recents}, feature-plugins/{home,prompt}/footer.tsx,
   feature-plugins/prompt/{btw,goal}.tsx,
   routes/session/composer/{index,tabs,jobs-tab,shell-tab,
   subagents-tab,terminals-tab}, util/{locale,session}.ts, and
   the Rust twins cli-rs/crates/tui/src/{prompt/{editor,submit,
   paste,autocomplete/{mod,parts,reference,cd},attach,draft,
   history,stash,move,metadata,external_editor,shell,media},
   routes/home,plugins/{home_footer,prompt_footer,goal,btw},
   subagents/{popup,tree}}, cli-rs/crates/ui/src/prompt_input/
   {parse,editor,attach,paste}, cli-rs/crates/mini/src/prompt/
   status.rs).

   No provable 1:1 gap found in this lane: the candidates
   probed (shell-mode metadata with an empty agent, Rust/TS
   footer and trim divergences, move-progress dots under the
   synchronous replay, the SVG empty-filename label, the
   oversized-video toast name, mini context-usage rounding)
   are unreachable through the original's own callers or are
   twin divergences the port already follows the shipped TS
   surface on.  This test pins the edge semantics probed in
   this lane so a later change cannot silently drift them;
   zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par546: " ^ name)

let () =
  (* autocomplete.tsx / autocomplete/mod.rs render(): the empty
     row's message per mode, a failed search reading as an
     error with a retry hint (only the reference failure is
     painted in the error role; the directory failure stays
     muted -- pinned at the render site in tui_app) *)
  check "empty command"
    (Tui_input.autocomplete_empty_message Tui_input.Command
     = "No matching commands");
  check "empty command failed still no matches"
    (Tui_input.autocomplete_empty_message ~failed:true
       Tui_input.Command
     = "No matching commands");
  check "empty reference"
    (Tui_input.autocomplete_empty_message Tui_input.Reference
     = "No matching files, agents, or references");
  check "empty reference failed"
    (Tui_input.autocomplete_empty_message ~failed:true
       Tui_input.Reference
     = "Could not search files. Keep typing to try again.");
  check "empty directory"
    (Tui_input.autocomplete_empty_message Tui_input.Directory
     = "No matching directories");
  check "empty directory failed"
    (Tui_input.autocomplete_empty_message ~failed:true
       Tui_input.Directory
     = "Could not search directories. Keep typing to try again.");

  (* autocomplete row description: split_whitespace().join(" ")
     collapses every whitespace run (JS \s, so U+FEFF counts
     and U+0085 does not) and trims both ends *)
  check "collapse runs"
    (Tui_input.collapse_whitespace "  a \t\n b  " = "a b");
  check "collapse feff is whitespace"
    (Tui_input.collapse_whitespace "a\xef\xbb\xbfb" = "a b");
  check "collapse nel is not whitespace"
    (Tui_input.collapse_whitespace "a\xc2\x85b" = "a\xc2\x85b");
  check "collapse whitespace only"
    (Tui_input.collapse_whitespace " \t " = "");

  (* prompt/paste.rs paste_input_text: ANSI sequences strip
     (ESC and C1 introducers) before CRLF/lone-CR normalize to
     LF in one pass *)
  check "strip csi"
    (Tui_input.strip_ansi "\x1b[31mred\x1b[0m" = "red");
  check "strip osc bel"
    (Tui_input.strip_ansi "\x1b]8;;http://x\x07link\x1b]8;;\x07"
     = "link");
  check "strip c1 csi"
    (Tui_input.strip_ansi "\xc2\x9b31mred" = "red");
  check "normalize crlf and lone cr"
    (Tui_input.normalize_newlines "a\r\nb\rc\n" = "a\nb\nc\n");
  check "normalize crcrlf"
    (Tui_input.normalize_newlines "a\r\r\nb" = "a\n\nb");

  (* paste.rs insert(): folding keys on the trimmed text --
     three lines or over 150 UTF-16 units -- while a plain
     paste inserts the normalized text untrimmed *)
  let pasted_text raw =
    let state = Tui_input.paste (Tui_input.of_text "") raw in
    (state.Tui_input.text, List.length state.Tui_input.pasted)
  in
  check "paste two lines plain"
    (pasted_text " a\nb " = (" a\nb ", 0));
  check "paste three lines folds"
    (pasted_text "a\nb\nc" = ("[Pasted ~3 lines] ", 1));
  check "paste trailing newline still two lines"
    (pasted_text "a\nb\n" = ("a\nb\n", 0));
  check "paste 150 units plain"
    (pasted_text (String.make 150 'x') = (String.make 150 'x', 0));
  check "paste 151 units folds"
    (pasted_text (String.make 151 'x') = ("[Pasted ~1 lines] ", 1));

  (* prompt_footer.rs compact()/short_money()/ring()/room():
     the indicator's figures at their thresholds *)
  check "compact below k" (Tui_util.compact_tokens 999. = "999");
  check "compact k" (Tui_util.compact_tokens 1000. = "1.0k");
  check "compact k whole from 9950"
    (Tui_util.compact_tokens 9950. = "10k");
  check "compact m from 999500"
    (Tui_util.compact_tokens 999500. = "1.0M");
  check "short money cents" (Tui_util.short_money 4.31 = "$4.31");
  check "short money dollars" (Tui_util.short_money 312. = "$312");
  check "short money k" (Tui_util.short_money 3100. = "$3.1k");
  check "short money k whole" (Tui_util.short_money 120000. = "$120k");
  check "ring quarters"
    (List.map Tui_util.context_ring [ 0; 12; 13; 50; 87; 88; 100 ]
     = [ "○"; "○"; "◔"; "◑"; "◕"; "●"; "●" ]);
  check "ring clamps"
    (Tui_util.context_ring (-5) = "○"
     && Tui_util.context_ring 500 = "●");
  check "footer room narrow" (Tui_util.prompt_footer_room 8 = 0);
  check "footer room mid" (Tui_util.prompt_footer_room 64 = 28);
  check "footer room wide caps the reserve"
    (Tui_util.prompt_footer_room 200 = 164);

  (* prompt_footer.rs fitted_in(): extras shed first (sub,
     cache, cost, tokens, percent+ring), cost gated on
     session.footer_cost and width >= 60, a cold cache hidden,
     the sidebar keeping only the ring *)
  let indicator ?cache_percent ?(cold_start = false) ?(cost = 0.)
      ?(subagent_cost = 0.) ?(show_cost = false)
      ?(sidebar_open = false) ~width ~room () =
    Tui_util.footer_indicator ~tokens:100100 ~percent:86
      ?cache_percent ~cold_start ~cost ~subagent_cost ~show_cost
      ~sidebar_open ~width ~room ()
    |> List.map fst |> String.concat ""
  in
  check "indicator full"
    (indicator ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45
       ~show_cost:true ~width:100 ~room:60 ()
     = "◕ 86% 100k $1.45  99.5% cache  $0.45 sub");
  check "indicator cold cache hidden, sub stays"
    (indicator ~cache_percent:"0" ~cold_start:true ~cost:1.45
       ~subagent_cost:0.45 ~show_cost:true ~width:100 ~room:60 ()
     = "◕ 86% 100k $1.45  $0.45 sub");
  check "indicator cost off drops both cost parts"
    (indicator ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45
       ~width:100 ~room:60 ()
     = "◕ 86% 100k  99.5% cache");
  check "indicator cost narrow drops both cost parts"
    (indicator ~cache_percent:"99.5" ~cost:1.45 ~subagent_cost:0.45
       ~show_cost:true ~width:59 ~room:60 ()
     = "◕ 86% 100k  99.5% cache");
  check "indicator sub needs a positive session cost"
    (indicator ~cost:0. ~subagent_cost:0.45 ~show_cost:true
       ~width:100 ~room:60 ()
     = "◕ 86% 100k");
  check "indicator sidebar ring only"
    (indicator ~cache_percent:"99.5" ~cost:1.45 ~show_cost:true
       ~sidebar_open:true ~width:100 ~room:60 ()
     = "◕");
  check "indicator sheds to ring then nothing"
    (indicator ~width:100 ~room:1 () = "◕"
     && indicator ~width:100 ~room:0 () = "");

  (* mini prompt/status.rs context_usage: Locale.number
     thresholds with the Rust {:.1} rounding the port mirrors *)
  check "mini usage plain" (Mini.context_usage_text 950 None = "950");
  check "mini usage k with percent"
    (Mini.context_usage_text 12345 (Some 6) = "12.3K (6%)");
  check "mini usage m threshold"
    (Mini.context_usage_text 999950 None = "1.0M");
  check "mini usage just under m"
    (Mini.context_usage_text 999949 None = "999.9K");

  print_endline "par546 ok"
