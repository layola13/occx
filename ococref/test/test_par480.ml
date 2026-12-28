(* par480: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/index.tsx AssistantFooter,
   component/usage.tsx useLimitNotice; original read as text
   only, never compiled or run).

   Gap fixed: the assistant footer (and the usage-limit notice
   title) took the currently selected model's display label,
   which the app passes as [model_name], so switching models
   relabeled every earlier footer in the transcript.  The
   original resolves the name from the message's own model in
   the catalog (ctx.models().find(providerID/id)?.name ??
   "providerID/id"; the limit notice falls back to the bare
   model id).  assistant_footer_lines now takes the catalog
   ([model_names], already threaded to the transcript for
   subagent/model-switch rows) and resolves per message;
   [model_name] only applies when no catalog is loaded
   (superseded by par484: no catalog also falls back to the
   message's own provider/id). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par480: " ^ name)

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

(* the catalog the app threads through the transcript *)
let names =
  [ ("anthropic", "sonnet", "Claude Sonnet");
    ("opencode", "ember", "Muse Ember") ]

let () =
  (* footer resolves the message's own model from the catalog,
     not the currently selected model's label *)
  let old =
    assistant ~id:"msg_old" ~provider:"anthropic" ~model_id:"sonnet" ()
  in
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember" ~model_names:names old)
  in
  check "footer uses message model catalog name"
    (contains rendered "Build · Claude Sonnet");
  check "footer not relabeled by current model"
    (not (contains rendered "Muse Ember"));
  (* unknown model in a loaded catalog: provider/id fallback *)
  let gone =
    assistant ~id:"msg_gone" ~provider:"removed" ~model_id:"gone" ()
  in
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember" ~model_names:names gone)
  in
  check "footer unknown model provider/id"
    (contains rendered "removed/gone");
  check "footer unknown not current label"
    (not (contains rendered "Muse Ember"));
  (* no catalog loaded: provider/id, not the caller's label
     (par484) *)
  let rendered =
    join
      (Tui_message.message_lines ~color:false ~width:80
         ~model_name:"Muse Ember" old)
  in
  check "footer no catalog provider/id"
    (contains rendered "anthropic/sonnet"
    && not (contains rendered "Muse Ember"));
  (* the usage-limit notice title names the message's model too *)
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
         ~model_name:"Muse Ember" ~model_names:names limited)
  in
  check "limit notice names message model"
    (contains rendered "Claude Sonnet usage limit reached");
  check "limit notice not current label"
    (not (contains rendered "Muse Ember"));
  (* markdown rescanned this line, locked as-is: nested
     emphasis, balanced-paren link destination, task marker
     case, ordered list interrupting a paragraph only at 1 *)
  let md text = join (Tui_message.markdown_lines ~color:false ~width:80 text) in
  check "nested emphasis" (md "***both*** and **a *b* c**" = "both and a b c");
  check "paren destination"
    (md "[x](http://e.com/a_(b)) end" = "x (http://e.com/a_(b)) end");
  check "task marker case" (md "- [X] done" = "- [x] done");
  check "ordered interrupt at 1" (md "para\n1. item" = "para\n1. item");
  check "ordered no interrupt at 2" (md "para\n2. item" = "para 2. item");
  print_endline "test_par480 ok"
