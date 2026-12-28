(* par365: sidebar/tabs/diff/form/mini rescan vs opencode
   v2.6.6 (cli-rs ui/form.rs validate + api-types js.rs
   parse_url, tui plugins/sidebar_context.rs usage, mini
   prompt/parts.rs + queue.rs + history.rs + prompt/mod.rs
   history(); read as text only). Tabs model/layout, the diff
   file tree/sources and the sidebar MCP/Todo/Limit sections
   rescanned: already match (par349/par357/par361).

   Gaps fixed:
   - form uri: a special-scheme host that is not ASCII after
     percent-decoding (incl. file://) is rejected with the
     punycode message naming the raw input, not accepted /
     "Expected a URL".
   - sidebar context: the token total is the raw float sum --
     non-finite hides it, the shown count rounds (not
     truncates) and the percent ratio uses the raw total.
   - mini: command/content checks trim with Rust str::trim
     (NBSP/NEL/ideographic space count, U+FEFF does not), so a
     NBSP-only prompt is ignored and NBSP-wrapped /new works.
   - mini: Up/Down on a multiline draft move by line keeping
     the display column, jumping to start/end only on the
     first/last line, instead of always jumping. *)

open Ocaml_opencode_lib

module S = Mini_service

let check name cond = if not cond then failwith ("par365: " ^ name)

(* --- form uri non-ASCII host (api-types js.rs parse_url) --- *)

let () =
  let uri = S.form_field ~key:"u" ~format:"uri" S.F_string in
  let v value = S.form_validate_value uri (Some (S.Str value)) in
  let ascii value =
    Some
      (value
       ^ ": a host name must be ASCII; write an international name \
          in its punycode (xn--) form")
  in
  check "uri ascii host ok" (v "https://example.com/x" = None);
  check "uri punycode ok" (v "https://xn--bcher-kva.example/" = None);
  check "uri non-ascii host"
    (v "https://bücher.example/" = ascii "https://bücher.example/");
  check "uri non-ascii host no dot"
    (v "https://bücher" = ascii "https://bücher");
  check "uri percent-encoded non-ascii host"
    (v "https://b%C3%BCcher.example/"
     = ascii "https://b%C3%BCcher.example/");
  check "uri percent-encoded ascii host ok"
    (v "https://%65xample.com/" = None);
  check "uri bad percent host still url-shaped"
    (v "https://%zz.example/" = None);
  check "uri file non-ascii host"
    (v "file://bücher/share" = ascii "file://bücher/share");
  check "uri file local path ok" (v "file:///tmp/bücher" = None);
  check "uri non-ascii userinfo ok"
    (v "https://bücher@example.com/" = None);
  check "uri non-ascii path ok" (v "https://example.com/bücher" = None);
  check "uri opaque non-ascii ok" (v "custom:bücher" = None);
  check "uri ascii error wins over bad port"
    (v "https://bücher.example:99999"
     = ascii "https://bücher.example:99999");
  check "uri raw input named"
    (v " https://bücher.example/ " = ascii " https://bücher.example/ ");
  check "uri plain invalid" (v "not a url" = Some "Expected a URL");
  (* the session/connect form surfaces share the message *)
  check "auth form uri message"
    (Auth_login.form_url_error "https://bücher.example/"
     = ascii "https://bücher.example/");
  check "form_valid_url rejects"
    (not (Auth_login.form_valid_url "https://bücher.example/"))

(* --- sidebar context fractional tokens (sidebar_context.rs) --- *)

let () =
  let model : Message.model_ref =
    { id = "m1"; providerID = "prov"; variant = None }
  in
  let assistant input =
    Message.assistant ~id:"msg_1" ~agent:"build" ~model
      ~tokens:
        {
          Message.input;
          output = 0.;
          reasoning = 0.;
          cache_read = 0.;
          cache_write = 0.;
        }
      []
  in
  (match Context_usage.of_messages [ assistant 100.6 ] with
   | Some usage ->
       check "tokens round not truncate" (usage.tokens = 101);
       check "raw tokens kept" (usage.raw_tokens = 100.6)
   | None -> check "fractional usage present" false);
  (match Context_usage.of_messages [ assistant 0.5 ] with
   | Some usage -> check "sub-one total shows rounded" (usage.tokens = 1)
   | None -> check "sub-one usage present" false);
  check "nan total hidden"
    (Context_usage.of_messages [ assistant Float.nan ] = None);
  check "infinite total hidden"
    (Context_usage.of_messages [ assistant Float.infinity ] = None);
  check "zero total hidden" (Context_usage.of_messages [ assistant 0. ] = None)

(* --- mini Rust trim (prompt/parts.rs, queue.rs, history.rs) --- *)

let () =
  check "nbsp wrapped new" (Mini.is_new_command "\u{a0}/NEW\u{a0}");
  check "nel wrapped compact" (Mini.is_compact_command "\u{85}/compact\u{85}");
  check "ideographic wrapped exit"
    (Mini.is_exit_command "\u{3000}/quit\u{3000}");
  check "feff is not rust whitespace"
    (not (Mini.is_new_command "\u{feff}/new"));
  check "nbsp only prompt ignored by queue"
    (S.submit_decision S.empty_queue (S.prompt "\u{a0}") = S.Ignore);
  check "nbsp only shell prompt ignored by queue"
    (S.submit_decision S.empty_queue (S.prompt ~shell:true "\u{a0}\u{3000}")
     = S.Ignore);
  check "nbsp prompt with file enqueues"
    (S.submit_decision S.empty_queue
       (S.prompt ~has_file:true "\u{a0}")
     = S.Enqueue);
  let session = Session.create "ses_par365" in
  let state = Mini.create session in
  let state = { state with Mini.input = "\u{a0}"; cursor = 1 } in
  let state, action = Mini.step state Mini.Enter in
  check "nbsp only submit ignored"
    (action = Mini.Status "empty prompt ignored" && state.Mini.input = "\u{a0}");
  let state = Mini.create (Session.create "ses_par365_new") in
  let state = { state with Mini.input = "\u{a0}/new\u{a0}"; cursor = 7 } in
  let _, action = Mini.step state Mini.Enter in
  check "nbsp wrapped /new submits as new" (action = Mini.New_session);
  let state = Mini.create (Session.create "ses_par365_hist") in
  let state = Mini.push_history state "\u{a0}" in
  check "nbsp only not in history" (state.Mini.history = []);
  let state = Mini.push_history state "hi" in
  check "real prompt in history" (state.Mini.history = [ "hi" ])

(* --- mini multiline Up/Down (prompt/mod.rs history()) --- *)

let () =
  let base = Mini.create (Session.create "ses_par365_lines") in
  let at input cursor = { base with Mini.input; cursor; history = [] } in
  (* "abcd\nef\nghij": offsets 0-3, 5-6, 8-11 *)
  let input = "abcd\nef\nghij" in
  let up state = (fst (Mini.step state Mini.Up)).Mini.cursor in
  let down state = (fst (Mini.step state Mini.Down)).Mini.cursor in
  check "up a line keeps column" (up (at input 10) = 7);
  check "up clamps to shorter line" (up (at input 11) = 7);
  check "up from second line" (up (at input 6) = 1);
  check "up on first line goes to start" (up (at input 3) = 0);
  check "down a line keeps column" (down (at input 1) = 6);
  check "down clamps to shorter line" (down (at input 3) = 7);
  check "down from second line" (down (at input 6) = 9);
  check "down on last line goes to end" (down (at input 9) = 12);
  check "single line up to start" (up (at "hello" 3) = 0);
  check "single line down to end" (down (at "hello" 3) = 5);
  (* wide chars: column is display cells, not codepoints *)
  let wide = "ab\n\u{4e16}\u{754c}x" in
  check "down onto wide line" (down (at wide 2) = 4);
  check "up from wide line" (up (at wide 5) = 2);
  (* history still wins at the edges *)
  let state =
    { base with Mini.input = "draft"; cursor = 0; history = [ "old" ] }
  in
  let state, _ = Mini.step state Mini.Up in
  check "up at start recalls history"
    (state.Mini.input = "old" && state.Mini.cursor = 0);
  let state = { state with Mini.cursor = 3 } in
  let state, _ = Mini.step state Mini.Down in
  check "down at end restores draft"
    (state.Mini.input = "draft" && state.Mini.cursor = 5)
