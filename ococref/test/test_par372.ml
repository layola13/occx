(* par372: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,find-view}.tsx and ui/link.tsx,
   cross-checked against cli-rs routes/session; read as text
   only).  Markdown follows the CommonMark/GFM engine OpenTUI
   ships; a two-round probe of ~110 cases (task lists, loose
   lists, lazy blockquotes, tables, reference links, entities,
   rule-of-3 emphasis, GFM autolink trailing punctuation and
   preceding-character set, fence indent/close rules, ...) found
   no further provable markdown gap.

   Gaps fixed:
   - PatchedFiles change counts rendered in text.base whole;
     the original spans "+N" in diff.text.added, "-N" in
     diff.text.removed, and the space/unit in the plain <text>
     (no fg: OpenTUI default white).  Applies to apply_patch
     files and execute script changes alike.
   - The user prompt's http(s) URLs were plain text; FindText
     over ui/link.tsx urlRanges renders them markdown.link +
     underline (lowercase scheme only, trailing [),.;:!?\\]]
     stripped, URL.canParse rejects dropped whole).
   - TurnTokenToolCalls summary text is muted + DIM; only the
     muted fg was applied.
   - Execute error output preview wrapped at width - 5 with a
     hanging indent; the original box is paddingLeft 3 and each
     <text> (prefix + line) word-wraps at width - 3, flush.
   - FreeLimitNotice rows never wrapped; its paddingLeft 3
     column word-wraps at width - 3. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par372: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"

let str k v = (k, Message.String v)
let int k v = (k, Message.Int v)

let tool name state =
  Message.Tool
    {
      id = "tool-1";
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed ?(metadata = None) ?(content = []) input =
  Message.Completed { input; content; metadata }

let render ?(color = false) ?(width = 80) part =
  Tui_message.tool_part_lines ~color ~width part |> join

(* --- change counts span colors --- *)
let () =
  let file type_ path patch additions deletions =
    Message.Object
      [
        str "type" type_;
        str "file" path;
        str "patch" patch;
        int "additions" additions;
        int "deletions" deletions;
      ]
  in
  let patch =
    tool "apply_patch"
      (completed [ str "patchText" "..." ]
         ~metadata:
           (Some
              [
                ( "files",
                  Message.Array
                    [ file "update" "a.ml" "no hunk" 3 1 ] );
              ]))
  in
  let plain = render patch in
  check "counts visible text" (contains plain "+3 -1 lines");
  let colored = render ~color:true patch in
  check "counts additions diff color"
    (contains colored "\027[38;2;79;214;190m+3\027[0m");
  check "counts deletions diff color"
    (contains colored "\027[38;2;197;59;83m-1\027[0m");
  check "counts unit plain white"
    (contains colored "\027[38;2;255;255;255m lines\027[0m");
  (* execute script changes share PatchedFiles *)
  let execute =
    tool "execute"
      (completed []
         ~metadata:
           (Some
              [
                ( "files",
                  Message.Array
                    [
                      Message.Object
                        [
                          str "file" "b.ml";
                          str "status" "modified";
                          str "patch" "no hunk";
                          int "additions" 1;
                          int "deletions" 0;
                        ];
                    ] );
              ]))
  in
  check "execute counts visible" (contains (render execute) "+1 line");
  let colored = render ~color:true execute in
  check "execute counts additions diff color"
    (contains colored "\027[38;2;79;214;190m+1\027[0m");
  check "execute counts unit plain white"
    (contains colored "\027[38;2;255;255;255m line\027[0m")

(* --- user prompt URL links (FindText + urlRanges) --- *)
let () =
  let user ?(color = true) text =
    Tui_message.user_lines ~color ~width:80 (Message.user text) |> join
  in
  let link_sgr = "\027[4;38;2;250;178;131;" in
  let colored = user "see https://example.com/a. end" in
  check "user url linked underlined"
    (contains colored (link_sgr ^ "48;2;")
    && contains colored "mhttps://example.com/a\027[0m");
  check "user url trailing period plain"
    (not (contains colored "example.com/a.\027[0m"));
  check "user url visible text kept"
    (contains (user ~color:false "see https://example.com/a. end")
       "see https://example.com/a. end");
  check "user uppercase scheme not linked"
    (not (contains (user "see HTTPS://example.com/a end") link_sgr));
  check "user invalid url not linked"
    (not (contains (user "see https://example.com:99999/a end") link_sgr));
  check "user bracketed url strips closer"
    (contains (user "(https://example.com/a) end")
       "mhttps://example.com/a\027[0m");
  check "user plain text unlinked"
    (not (contains (user "no links here") link_sgr))

(* --- TurnTokenToolCalls summary DIM --- *)
let () =
  let model : Message.model_ref =
    { providerID = "p"; id = "m"; variant = None }
  in
  let tokens =
    {
      Message.input = 10.;
      output = 5.;
      reasoning = 0.;
      cache_read = 0.;
      cache_write = 0.;
    }
  in
  let step =
    Message.assistant ~agent:"build" ~model ~tokens ~finish:"tool-calls"
      [ tool "read" (completed [ str "path" "a.ml" ]) ]
  in
  let colored =
    Tui_message.turn_usage_lines ~color:true ~width:100 ~expanded:true
      ~verbose:true ~steps:[ step ] ~previous_cache:None ()
    |> join
  in
  check "turn tool summary dim" (contains colored "\027[2;38;2;");
  let plain =
    Tui_message.turn_usage_lines ~color:false ~width:100 ~expanded:true
      ~verbose:true ~steps:[ step ] ~previous_cache:None ()
    |> join
  in
  check "turn tool summary visible" (contains plain "read")

(* --- execute error preview wrap --- *)
let () =
  let long =
    "alpha beta gamma delta epsilon zeta eta theta iota kappa"
  in
  let execute =
    tool "execute"
      (Message.Error
         {
           input = [];
           error =
             {
               Message.type_ = "unknown";
               message = "boom";
               status = None;
               retryAfterMs = None;
               response_body = None;
             };
           content = Some [ Message.ToolText { text = long } ];
           metadata = None;
         })
  in
  (* width 42: preview text wraps at 39, so the first row holds
     "↳ alpha beta gamma delta epsilon zeta" (37 cols; the old
     width - 5 wrap stopped at epsilon) and the continuation is
     flush at the 3-space padding *)
  let text = render ~width:42 execute in
  check "execute preview first row full width"
    (contains text "   \u{21b3} alpha beta gamma delta epsilon zeta\n");
  check "execute preview continuation flush"
    (contains text "\n   eta theta iota kappa")

(* --- FreeLimitNotice wrap --- *)
let () =
  let model : Message.model_ref =
    { providerID = "opencode"; id = "m"; variant = None }
  in
  let error =
    {
      Message.type_ = "provider.free-limit";
      message = "free limit";
      status = Some 429;
      retryAfterMs = None;
      response_body = None;
    }
  in
  let message =
    Message.assistant ~agent:"build" ~model ~error
      [ Message.Text { text = "hi"; native = None } ]
  in
  let wide =
    Tui_message.message_lines ~color:false ~width:80 message |> join
  in
  check "free limit wide one row"
    (contains wide
       "   Upgrade to OpenCode Go \u{2192} /connect \u{00b7} Switch model \
        \u{2192} /models");
  let narrow =
    Tui_message.message_lines ~color:false ~width:40 message |> join
  in
  check "free limit narrow wraps"
    (contains narrow
       "   Upgrade to OpenCode Go \u{2192} /connect \u{00b7}\n"
    && contains narrow "   Switch model \u{2192} /models")
