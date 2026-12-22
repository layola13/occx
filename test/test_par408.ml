(* par408: transcript/markdown/tool rescan vs opencode v2.6.6
   (TS TUI routes/session/{index,message-parts,group-view,
   dialog-execute}.tsx, routes/session/thinking-syntax.ts,
   util/{filetype,locale,tool-display,collapse-tool-output,
   diff,path-format,todo,error,media,presentation,
   string-width}.ts, ui/{inline-math,file-path,link}.ts(x),
   context/thinking.ts, prompt/attachment.ts,
   component/patch-diff.tsx; packages/util/src/{duration,
   session-turn,execute-output,session-title-fallback}.ts;
   original read as text only, never compiled or run).

   Gaps fixed:
   - Reasoning body colour (message-parts.tsx ReasoningBody +
     thinking-syntax.ts generateThinkingSyntax): every
     registered syntax style keeps its attributes but its
     foreground becomes text.muted, in rendered and source
     mode alike; only the table grid keeps
     tableOptions.borderColor (theme.border.base).  The
     replica muted only the base text, so headings, inline
     code, links and fenced-code tokens inside a thought kept
     their full markdown/syntax colours.  Both reasoning
     surfaces (the standalone part and the group-view
     ThoughtEntry) now recolour each body span's foreground
     to muted, sparing border.base and backgrounds.
   - util/filetype.ts filetype() looks the language up by
     Node path.extname(input); node:path is platform
     flavoured, so on Windows a backslash is a separator:
     `C:\a\b.ml\` has extname `.ml` and `C:\a.ml\b` has none.
     The replica read only `/` as a separator on every
     platform, so a Windows write block lost its syntax
     language (or gained one from a directory name).
   - Transcript export title (index.tsx
     formatSessionTranscript -> util/session-title-fallback.ts
     withTimestampedFallback): the New/Child word follows
     parentID truthiness, so an empty-string parentID is a
     root.  session_cmd kept a duplicate fallback that read
     Some `` as a child (par405 fixed the sidebar copy only);
     it now delegates to Session.with_timestamped_fallback.
     The stamp is new Date(created).toISOString(), whose
     millisecond field is the Euclidean remainder: a created
     time of -1 reads 1969-12-31T23:59:59.999Z, where the
     replica printed `.-01`.
   - DialogExecute status (dialog-execute.tsx): the duration
     suffix is [time.completed ? ... : ``], so a completed
     stamp of 0 is falsy and shows plain `Completed` /
     `Failed`; the replica treated Some 0 as a real stamp
     and showed a negative duration.

   Rescanned without a further provable gap: markdown blocks
   and inline (code spans, entities incl. invalid code
   points, escapes, hard breaks, link/image/reference/
   footnote forms, autolinks, strikethrough, tables, lists
   and task items, ATX/setext, fences, indented code,
   blockquotes, HTML, emphasis, math as literal text),
   reasoning content/summary, activity and exploration
   summaries, grouping paths, turn token usage and cache
   reuse, assistant footer gates, notice/compaction/revert/
   shell/user rows and chips, tool rows for every display
   kind (read/glob/grep/webfetch/websearch/skill/question/
   todo/subagent/generic/execute/edit/apply-patch/write/
   shell), execute output formatting, diff hunks and patch
   counts, diagnostics, collapse of tool/shell output,
   locale numbers, durations, path formatting and
   truncation, string width.  Left as known gaps:
   ui/session-link.ts session mentions in assistant markdown
   (par384), and markdown whitespace-run collapse / ordered
   marker preservation / source-mode blockquote and table
   rendering, whose OpenTUI behaviour could not be proven
   from the source text alone. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par408: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let fg_param (c : Tui_theme.color) =
  Printf.sprintf "38;2;%d;%d;%d" c.r c.g c.b

(* --- thinking-syntax: reasoning body is muted throughout --- *)
let () =
  let theme = Tui_theme.default in
  let muted = fg_param theme.Tui_theme.text_muted in
  let part =
    Message.Reasoning
      {
        text =
          "# Head\n\nthinking **bold** and `code` [link](/u)\n\n\
           ```ocaml\nlet x = \"hi\"\n```\n\n| a |\n| - |\n| 1 |";
        native = None;
        time_created = Some 0L;
        time_completed = Some 1000L;
      }
  in
  let lines =
    Tui_message.reasoning_part_lines ~color:true ~theme
      ~thinking:Tui_message.Show ~width:60 part
  in
  let body = String.concat "\n" (List.tl lines) in
  check "reasoning bold muted, attribute kept"
    (contains body ("\027[1;" ^ muted ^ "m"));
  check "reasoning heading colour gone"
    (not (contains body (fg_param theme.Tui_theme.markdown.heading)));
  check "reasoning strong colour gone"
    (not (contains body (fg_param theme.Tui_theme.markdown.strong)));
  check "reasoning inline code colour gone"
    (not (contains body (fg_param theme.Tui_theme.markdown.code)));
  check "reasoning link colour gone"
    (not (contains body (fg_param theme.Tui_theme.markdown.link)));
  check "reasoning fence keyword colour gone"
    (not (contains body (fg_param theme.Tui_theme.syntax.keyword)));
  check "reasoning table border keeps border.base"
    (contains body (fg_param theme.Tui_theme.border_base));
  (* the same markdown as an answer keeps its colours *)
  let answer =
    String.concat "\n"
      (Tui_message.text_part_lines ~color:true ~theme ~width:60
         "thinking **bold** and `code`")
  in
  check "answer bold keeps strong colour"
    (contains answer (fg_param theme.Tui_theme.markdown.strong));
  check "answer code keeps code colour"
    (contains answer (fg_param theme.Tui_theme.markdown.code));
  (* colour off: no escapes invented *)
  let plain =
    String.concat "\n"
      (Tui_message.reasoning_part_lines ~color:false ~theme
         ~thinking:Tui_message.Show ~width:60 part)
  in
  check "reasoning plain has no escapes" (not (contains plain "\027["))

(* --- util/filetype.ts: Windows path.extname separators --- *)
let () =
  let win input = Tui_util.filetype ~windows:true (Some input) in
  let posix input = Tui_util.filetype ~windows:false (Some input) in
  check "win trailing backslash keeps ext"
    (win "C:\\a\\b.ml\\" = Some "ocaml");
  check "win nested ext" (win "C:\\a\\b.py" = Some "python");
  check "win dir ext is not file ext" (win "C:\\a.ml\\b" = None);
  check "win mixed separators" (win "C:/a\\b.rs/" = Some "rust");
  check "win dotfile only dot" (win "C:\\a\\.ml" = None);
  check "win bare makefile" (win "C:\\a\\makefile" = None);
  check "win suffixed makefile"
    (win "C:\\a\\x.makefile" = Some "makefile");
  check "posix backslash is a name char"
    (posix "C:\\a\\b.ml\\" = None);
  check "posix plain ext" (posix "a/b.ml" = Some "ocaml");
  check "none input" (Tui_util.filetype None = Some "none");
  check "empty input" (Tui_util.filetype (Some "") = Some "none")

(* --- transcript title: empty parentID root, ISO millis --- *)
let () =
  let empty_parent =
    Session.create ~parentID:"" ~time_created:(-1L) ~time_updated:0L
      "ses_par408_empty"
  in
  let transcript =
    Session_cmd.format_session_transcript empty_parent []
  in
  check "transcript empty parentID reads New, millis .999"
    (contains transcript
       "# New session - 1969-12-31T23:59:59.999Z\n");
  let child =
    Session.create ~parentID:"ses_par408_empty" ~time_created:(-1001L)
      "ses_par408_child"
  in
  check "child negative stamp"
    (Session.with_timestamped_fallback child
     = "Child session - 1969-12-31T23:59:58.999Z");
  let exact =
    Session.create
      ~title:"New session - 1969-12-31T23:59:59.999Z"
      ~time_created:(-1L) "ses_par408_exact"
  in
  check "exact root fallback negative stamp"
    (Session.is_exact_root_fallback exact);
  let root =
    Session.create ~time_created:1767225600123L "ses_par408_root"
  in
  check "positive stamp unchanged"
    (Session.with_timestamped_fallback root
     = "New session - 2026-01-01T00:00:00.123Z")

(* --- dialog-execute: completed stamp 0 shows no duration --- *)
let tool ?(time_ran = None) ?(time_completed = None) state =
  Message.Tool
    {
      id = "tool-1";
      name = "execute";
      executed = None;
      native = None;
      state;
      time_created = 1000L;
      time_ran;
      time_completed;
    }

let status_of part =
  match Tui_message.execute_view_of_part part with
  | Some view -> view.Tui_screens.execute_status
  | None -> failwith "par408: execute view missing"

let () =
  let completed =
    Message.Completed
      {
        input = [ ("code", Message.String "return 1") ];
        metadata = None;
        content = [ Message.ToolText { text = "1" } ];
      }
  in
  check "completed stamp 0 no duration"
    (status_of (tool ~time_completed:(Some 0L) completed)
     = "Completed");
  check "completed stamp real duration"
    (status_of
       (tool ~time_ran:(Some 2000L) ~time_completed:(Some 3500L)
          completed)
     = "Completed \xc2\xb7 1.5s");
  let errored =
    Message.Error
      {
        input = [ ("code", Message.String "x") ];
        metadata = None;
        content = None;
        error =
          {
            Message.type_ = "";
            message = "boom";
            status = None;
            response_body = None;
            retryAfterMs = None;
          };
      }
  in
  check "failed stamp 0 no duration"
    (status_of (tool ~time_completed:(Some 0L) errored) = "Failed")
