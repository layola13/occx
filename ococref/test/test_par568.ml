(* par568: transcript/message/tool part rendering rescan vs
   opencode v2.6.6 (source read as text only, never compiled or
   run: packages/tui/src/routes/session/{index,message-parts,
   group-view,rows,activity-summary,message-navigation,anchors,
   mount-budget,history,find,gallery,dialog-message,
   dialog-timeline}.tsx/ts, grouping/{session,tree}.ts,
   context/thinking.ts, component/{spinner,todo-item}.tsx,
   component/media/model.ts, ui/{border,file-path,link}.tsx,
   util/{collapse-tool-output,tool-display,locale,todo,
   path-format}.ts, packages/util/src/duration.ts).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   settled by earlier lanes -- turn-usage Hit column, subagent
   cost segment, mini [REDACTED] stripping, reasoning-group
   latest-title fold -- left as they stand; anchor/group keys
   are equality-only internally, so their spelling is not
   observable).  This test pins edge semantics probed in this
   lane that earlier lines did not pin; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par568: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let assistant ?time_completed content =
  Message.assistant ~agent:"build" ~model ?time_completed content

let tool name state : Message.assistant_content =
  Message.Tool
    {
      id = "call_" ^ name;
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = Some 1L;
    }

let completed ?(metadata = []) () =
  Message.Completed { input = []; content = []; metadata = Some metadata }

let running ?(metadata = []) () =
  Message.Running { input = []; metadata; data = None }

let entry message part : Tui_message.transcript_entry =
  {
    te_message = message;
    te_part_index = 0;
    te_part = part;
    te_footer = false;
    te_turn_usage = None;
  }

let part_entry part = entry (assistant [ part ]) (Some part)

(* --- activity-summary.ts busyLabel: canonical names map to
       command/code nouns, other tools keep their canonical
       name, streaming is Preparing, anything else Running --- *)

let () =
  let busy part = Tui_message.busy_label part in
  check "busy reasoning"
    (busy
       (Message.Reasoning
          { text = "x"; native = None; time_created = None; time_completed = None })
     = "Thinking\u{2026}");
  check "busy shell streaming prepares command"
    (busy (tool "bash" (Message.Streaming { input = "" }))
     = "Preparing command\u{2026}");
  check "busy shell running"
    (busy (tool "shell" (running ())) = "Running command\u{2026}");
  check "busy execute streaming prepares code"
    (busy (tool "execute" (Message.Streaming { input = "" }))
     = "Preparing code\u{2026}");
  check "busy task canonical subagent"
    (busy (tool "task" (running ())) = "Running subagent\u{2026}");
  check "busy apply_patch canonical patch"
    (busy (tool "apply_patch" (running ())) = "Running patch\u{2026}");
  check "busy other tool verbatim"
    (busy (tool "todowrite" (running ())) = "Running todowrite\u{2026}")

(* --- activity-summary.ts activitySummary: counts in
       command/edit/thought/read/tool/instruction order with
       singular/plural, distinct instruction files, redacted-only
       reasoning is not a thought, an active item with no
       finished counts falls back to its busy label, and a
       closed group counts its thoughts as finished --- *)

let () =
  let synthetic =
    Message.synthetic
      ~metadata:
        [
          ( "instruction",
            Message.Object
              [
                ( "paths",
                  Message.Array
                    [
                      Message.String "a.md";
                      Message.String "b.md";
                      Message.String "a.md";
                    ] );
              ] );
        ]
      ~description:"loaded" "loaded"
  in
  let reasoning =
    Message.Reasoning
      {
        text = "plan";
        native = None;
        time_created = Some 0L;
        time_completed = Some 5L;
      }
  in
  let entries =
    [
      part_entry (tool "shell" (completed ()));
      part_entry (tool "bash" (completed ()));
      part_entry (tool "write" (completed ()));
      part_entry reasoning;
      part_entry (tool "read" (completed ()));
      part_entry (tool "question" (completed ()));
      entry synthetic None;
    ]
  in
  check "activity label order and plurals"
    (Tui_message.activity_summary entries false
     = ( "2 commands, 1 edit, 1 thought, 1 read, 1 tool, \
          2 instructions",
         false ));
  let redacted =
    Message.Reasoning
      {
        text = "[REDACTED]";
        native = None;
        time_created = Some 0L;
        time_completed = Some 5L;
      }
  in
  check "activity redacted thought not counted"
    (Tui_message.activity_summary [ part_entry redacted ] false
     = ("", false));
  let active_reasoning =
    Message.Reasoning
      { text = "plan"; native = None; time_created = Some 0L; time_completed = None }
  in
  check "activity active thought busy label"
    (Tui_message.activity_summary [ part_entry active_reasoning ] false
     = ("Thinking\u{2026}", true));
  check "activity closed thought counts finished"
    (Tui_message.activity_summary [ part_entry active_reasoning ] true
     = ("1 thought", false));
  check "activity running tool busy fallback"
    (Tui_message.activity_summary
       [ part_entry (tool "grep" (running ())) ]
       false
     = ("Running grep\u{2026}", true))

(* --- activitySummary execute: finished nested calls count
       (read separately), running/unknown-status calls do not,
       a finished execute with no finished nested calls counts
       as one tool, and a running execute still counts its
       finished nested calls while staying active --- *)

let () =
  let calls items =
    [
      ( "toolCalls",
        Message.Array
          (List.map
             (fun (tool_name, status) ->
               Message.Object
                 [
                   ("tool", Message.String tool_name);
                   ("status", Message.String status);
                 ])
             items) );
    ]
  in
  let execute state = part_entry (tool "execute" state) in
  check "activity execute nested counts"
    (Tui_message.activity_summary
       [
         execute
           (completed
              ~metadata:
                (calls
                   [
                     ("read", "completed");
                     ("grep", "error");
                     ("read", "running");
                     ("read", "pending");
                   ])
              ());
       ]
       false
     = ("1 read, 1 tool", false));
  check "activity execute no finished calls counts itself"
    (Tui_message.activity_summary
       [ execute (completed ~metadata:(calls [ ("read", "running") ]) ()) ]
       false
     = ("1 tool", false));
  check "activity running execute counts finished nested"
    (Tui_message.activity_summary
       [
         execute
           (running ~metadata:(calls [ ("read", "completed") ]) ());
       ]
       false
     = ("1 read", true));
  check "activity streaming execute busy code"
    (Tui_message.activity_summary
       [ execute (Message.Streaming { input = "" }) ]
       false
     = ("Preparing code\u{2026}", true))

(* --- group-view.tsx exploration label: grep/glob/websearch
       collapse to search, webfetch to fetch, insertion order,
       search/fetch pluralize with -es --- *)

let () =
  let entries names =
    List.map (fun name -> part_entry (tool name (completed ()))) names
  in
  check "exploration label grouping and plurals"
    (Tui_message.exploration_label
       (entries [ "grep"; "glob"; "websearch"; "webfetch"; "read"; "read" ])
       true
     = "Explored: 3 searches, 1 fetch, 2 reads");
  check "exploration label singular exploring"
    (Tui_message.exploration_label (entries [ "grep" ]) false
     = "Exploring: 1 search");
  check "exploration label insertion order"
    (Tui_message.exploration_label (entries [ "read"; "webfetch" ]) true
     = "Explored: 1 read, 1 fetch")

(* --- find.ts: the pattern keeps a character whose lowercase
       expands (İ), ranges fold ß/ẞ and Σ/ς/σ but never expand
       ß to ss, occurrences do not overlap, a whitespace-only
       prompt is still a searchable part, and an empty text
       part still consumes its ordinal --- *)

let () =
  check "find pattern keeps dotted capital I"
    (Tui_find.pattern "  \u{130}  " = Some "\u{130}");
  check "find pattern empty query"
    (Tui_find.pattern " \u{00a0} " = None);
  let count text query =
    Tui_find.count_in text (Tui_find.pattern query)
  in
  check "find sharp s folds capital" (count "a\u{1e9e}b" "\u{df}" = 1);
  check "find sharp s is not ss" (count "assb" "\u{df}" = 0);
  check "find sigma folds final sigma"
    (count "\u{3c2}\u{3a3}" "\u{3c3}" = 2);
  check "find occurrences do not overlap" (count "aaa" "aa" = 1);
  let parts =
    Tui_find.parts_of_messages
      [
        Message.user "   ";
        assistant
          [
            Message.Text { text = "  "; native = None };
            Message.Text { text = " hit "; native = None };
          ];
      ]
  in
  check "find parts whitespace prompt and ordinal"
    (List.map
       (fun (part : Tui_find.part) -> (part.part_id, part.text))
       parts
     = [ ("message", "   "); ("text:1", "hit") ])

(* --- media/model.ts mediaKind/mediaName: a generic mime
       sniffs the extension, a concrete mime wins over the
       name, and the display name is the basename in the
       name's own path flavor --- *)

let () =
  let kind mime name = Tui_screens.media_kind_of ~mime ?name () in
  check "media kind generic mime sniffs video"
    (kind "application/octet-stream" (Some "clip.MP4")
     = Tui_screens.Media_video);
  check "media kind concrete mime beats name"
    (kind "text/plain" (Some "pic.png") = Tui_screens.Media_other);
  check "media kind empty mime no name"
    (kind "" None = Tui_screens.Media_other);
  check "media kind image mime case-insensitive"
    (kind "IMAGE/PNG" None = Tui_screens.Media_image);
  let name_of name kind =
    Tui_screens.media_name
      (Tui_screens.media_make ~id:"x" ~kind ~mime:"" ?name "")
  in
  check "media name windows basename"
    (name_of (Some "C:\\shots\\pic.png") Tui_screens.Media_image
     = "pic.png");
  check "media name posix basename"
    (name_of (Some "shots/pic.png") Tui_screens.Media_image = "pic.png");
  check "media name backslash is posix name char"
    (name_of (Some "a\\b.png") Tui_screens.Media_image = "a\\b.png");
  check "media name falls back to kind"
    (name_of None Tui_screens.Media_video = "Video")

(* --- ui/link.tsx urlRanges: sentence punctuation strips, an
       unparseable href drops whole, JS whitespace (NBSP) ends
       the match --- *)

let () =
  check "url ranges strip sentence punctuation"
    (Tui_notty.url_ranges "see https://example.com/a)."
     = [ (4, 25, "https://example.com/a") ]);
  check "url ranges bad port dropped"
    (Tui_notty.url_ranges "https://example.com:99999/x" = []);
  check "url ranges nbsp ends match"
    (Tui_notty.url_ranges "https://example.com\u{00a0}word"
     = [ (0, 19, "https://example.com") ])

(* --- collapse-tool-output.ts: a zero line budget previews
       nothing but still overflows, and char budgets count
       code points, not bytes or UTF-16 units --- *)

let () =
  check "collapse zero lines overflows empty"
    (Tui_util.collapse_tool_output "a\nb" 0 100 = ("", true));
  check "collapse astral chars count once"
    (Tui_util.collapse_tool_output "\u{1f600}\u{1f600}" 5 1
     = ("\u{2026}", true));
  check "collapse exact budget no overflow"
    (Tui_util.collapse_tool_output "ab\ncd" 2 5 = ("ab\ncd", false))

(* --- group-view.tsx reasoning group: the latest title
       survives a following untitled streaming thought, and a
       completed group reports steps and summed duration --- *)

let () =
  let thought text created completed_at =
    Message.Reasoning
      {
        text;
        native = None;
        time_created = created;
        time_completed = completed_at;
      }
  in
  let lines =
    Tui_message.reasoning_group_lines ~color:false ~animations:false
      ~width:60
      [
        thought "**Inspecting**\n\nbody" (Some 0L) (Some 1500L);
        thought "more" (Some 1500L) None;
      ]
  in
  check "reasoning group streaming keeps latest title"
    (List.exists (fun line -> contains line "Thinking: Inspecting") lines);
  let lines =
    Tui_message.reasoning_group_lines ~color:false ~animations:false
      ~width:60
      [
        thought "**Inspecting**\n\nbody" (Some 0L) (Some 1500L);
        thought "more" (Some 1500L) (Some 2500L);
      ]
  in
  (* the last thought completed untitled, so the title drops:
     group-view latest reads the last thought, not any earlier *)
  check "reasoning group completed steps and duration"
    (List.exists
       (fun line -> contains line "Thought \u{00b7} 2 steps \u{00b7} 2.5s")
       lines)
