(* par234: transcript/message 渲染查漏 (upstream 2.6.6).
   Original: routes/session/{index,message-parts,group-view}.tsx,
   rows.ts, ui/file-path.tsx, util/{error,locale}.ts,
   parsers-config.ts, component/spinner-frames.ts. *)

open Ocaml_opencode_lib

let failures = ref 0

let check name condition =
  if condition then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let join lines = String.concat "\n" lines

let error message : Message.error =
  {
    type_ = "unknown";
    message;
    status = None;
    retryAfterMs = None;
    response_body = None;
  }

(* --- RevertMessage (index.tsx) + rows.ts boundary --- *)
let () =
  let lines =
    Tui_message.revert_message_lines ~color:false ~width:60 ~count:2
      ~files:
        [
          ("src/main.ml", "modified", 3, 1);
          ("new.txt", "added", 5, 0);
          ("old.txt", "deleted", 0, 2);
        ]
      ()
  in
  let text = join lines in
  check "revert marginTop blank" (List.hd lines = "");
  check "revert count plural" (contains text "2 messages reverted");
  check "revert file modified" (contains text "M src/main.ml +3 -1");
  check "revert file added" (contains text "A new.txt +5");
  check "revert file deleted" (contains text "D old.txt -2");
  check "revert redo hint"
    (contains text "ctrl+x r or /redo to restore");
  let one =
    join
      (Tui_message.revert_message_lines ~color:false ~width:60 ~count:1
         ~files:[] ())
  in
  check "revert count singular" (contains one "1 message reverted");
  check "revert no files no file block"
    (not (contains one "src/main.ml"))

(* --- errors.rs message(): empty message shows the structured
   error as pretty JSON (par268) --- *)
let () =
  let idle =
    Message.idle ~error:(error "") "error"
    |> Tui_message.message_lines_flat ~color:false ~width:60
    |> join
  in
  check "idle error fallback" (contains idle "\"type\": \"unknown\"");
  let assistant =
    Message.assistant ~agent:"build"
      ~model:{ Message.providerID = "p"; id = "m"; variant = None }
      ~finish:"stop" ~error:(error "") []
    |> Tui_message.message_lines_flat ~color:false ~width:60
    |> join
  in
  check "footer error fallback" (contains assistant "\"type\": \"unknown\"")

(* --- SessionNoticeMessageV2: empty synthetic still a row;
   completion suffix is unconditional truncateWidth --- *)
let () =
  let empty =
    Message.synthetic ""
    |> Tui_message.message_lines_flat ~color:false ~width:60
    |> join
  in
  check "synthetic empty notice row" (contains empty "◈");
  let meta =
    [
      ("source", Message.String "shell");
      ("state", Message.String "completed");
    ]
  in
  let done_ =
    Message.synthetic ~metadata:meta ~description:"" ""
    |> Tui_message.message_lines_flat ~color:false ~width:60
    |> join
  in
  check "shell finished suffix" (contains done_ "↳ Shell finished · ");
  let long =
    Message.synthetic ~metadata:meta
      ~description:"a very long command that overflows the row width" ""
    |> Tui_message.message_lines_flat ~color:false ~width:30
    |> join
  in
  check "notice suffix ellipsis" (contains long "…");
  check "notice suffix fits"
    (List.for_all (fun line -> Tui.text_width line <= 30)
       (String.split_on_char '\n' long))

(* --- CompactionMessage: running spinner, markdownMode --- *)
let compaction status =
  Message.Compaction
    { base = Message.base (); reason = "manual"; status }

let () =
  let running =
    compaction (Message.Compaction_running { summary = "so far" })
    |> Tui_message.message_lines_flat ~color:false ~width:60 ~frame:1
         ~animations:true
    |> join
  in
  check "compaction running spinner" (contains running "⠙ Compaction");
  let still =
    compaction (Message.Compaction_running { summary = "so far" })
    |> Tui_message.message_lines_flat ~color:false ~width:60
         ~animations:false
    |> join
  in
  check "compaction running no-anim" (contains still "⋯ Compaction");
  let completed =
    Message.Compaction_completed
      {
        model = None;
        credentialID = None;
        native_messages = None;
        native_extra = [];
        summary = "**bold** summary";
        cost = None;
        tokens = None;
      }
  in
  let rendered =
    compaction completed
    |> Tui_message.message_lines_flat ~color:false ~width:60
         ~markdown:Tui_message.Rendered
    |> join
  in
  check "compaction summary rendered conceals"
    (contains rendered "bold summary" && not (contains rendered "**"));
  let source =
    compaction completed
    |> Tui_message.message_lines_flat ~color:false ~width:60
         ~markdown:Tui_message.Source
    |> join
  in
  check "compaction summary source keeps markers"
    (contains source "**bold** summary")

(* --- group-view reasoning: expanded drops title --- *)
let () =
  let part =
    Message.Reasoning
      {
        text = "**Plan**\n\nbody";
        native = None;
        time_created = Some 1000L;
        time_completed = Some 2500L;
      }
  in
  let collapsed =
    Tui_message.reasoning_group_lines ~color:false ~width:60 [ part ]
    |> join
  in
  check "reasoning group collapsed title"
    (contains collapsed "+ Thought: Plan · 1.5s");
  let expanded =
    Tui_message.reasoning_group_lines ~color:false ~width:60
      ~expanded:true [ part ]
    |> join
  in
  check "reasoning group expanded no title"
    (contains expanded "+ Thought · 1.5s"
    && not (contains expanded "Plan"))

(* --- parsers-config filetypes highlight (hcl/clojure/nix/
   fsharp/agda were plain code-block text) --- *)
let () =
  let md lang code =
    Tui_message.markdown_lines ~color:true ~width:60
      ("```" ^ lang ^ "\n" ^ code ^ "\n```")
    |> join
  in
  let plain code =
    Tui_message.markdown_lines ~color:true ~width:60
      ("```\n" ^ code ^ "\n```")
    |> join
  in
  List.iter
    (fun (lang, code) ->
      check ("syntax " ^ lang) (md lang code <> plain code))
    [
      ("hcl", "resource \"aws_instance\" \"web\" {} # comment");
      ("clojure", "(defn foo [x] (+ x 1)) ; comment");
      ("nix", "let x = 1; in x # comment");
      ("fsharp", "let x = 1 // comment");
      ("agda", "data Bool : Set where -- comment");
    ]

let () =
  if !failures > 0 then begin
    Printf.printf "%d failures\n%!" !failures;
    exit 1
  end
  else Printf.printf "all par234 checks passed\n%!"
