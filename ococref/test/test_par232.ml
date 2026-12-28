(* par232: TUI session transcript / tool part rendering parity.
   Original: packages/tui/src/routes/session/{index,message-parts,
   group-view,activity-summary}.tsx and util/{collapse-tool-output,
   tool-display}.ts (v2.6.6, read as text only). *)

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

let render part =
  join (Tui_message.tool_part_lines ~color:false ~width:80 part)

let str k v = (k, Message.String v)
let int k v = (k, Message.Int v)

(* ---------- collapse-shell-output.ts ---------- *)

let () =
  let input, output, overflow =
    Tui_util.collapse_shell_output "$ ls" "a\nb" 10 1000
  in
  check "collapse fits" (input = "$ ls" && output = "a\nb" && not overflow);
  (* output tail: command takes 1 line, budget 10-1-1=8 lines,
     label + last 7, earlier = 20-7 = 13 *)
  let many =
    List.init 20 (fun i -> "line" ^ string_of_int (i + 1))
    |> String.concat "\n"
  in
  let _input, output, overflow =
    Tui_util.collapse_shell_output "$ ls" many 10 10000
  in
  check "collapse tail label"
    (overflow && contains output "(13 earlier lines)"
    && contains output "line20" && not (contains output "line13\n"));
  (* no command: full 10-line budget, earlier = 20-9 = 11 *)
  let _input, output, _ =
    Tui_util.collapse_shell_output "" many 10 10000
  in
  check "collapse no command" (contains output "(11 earlier lines)");
  (* singular label *)
  let _input, output, _ =
    Tui_util.collapse_shell_output "" "a\nb\nc" 2 10000
  in
  check "collapse singular" (contains output "(2 earlier lines)");
  let _input, output, _ =
    Tui_util.collapse_shell_output "" "a\nb" 1 10000
  in
  check "collapse one line is label only" (output = "(2 earlier lines)");
  (* long command: 2 wrapped lines at lineChars, ellipsis *)
  let input, _output, overflow =
    Tui_util.collapse_shell_output
      ("$ " ^ String.make 100 'x') "" 10 200
  in
  check "collapse command ellipsis"
    (overflow && contains input "…" && String.length input < 60);
  (* multi-line command stops at 2 lines *)
  let input, _, overflow =
    Tui_util.collapse_shell_output "$ a\nb\nc\nd" "" 10 10000
  in
  check "collapse command lines" (overflow && input = "$ a\nb…");
  (* char budget truncates the kept tail from the front *)
  let _input, output, overflow =
    Tui_util.collapse_shell_output "" (String.make 500 'y') 10 100
  in
  check "collapse tail chars"
    (overflow && String.length output <= 100
    && contains output "(1 earlier line)")

(* ---------- shell tool ---------- *)

let () =
  (* empty command is still being written *)
  let text = render (tool "bash" (completed [ str "command" "" ])) in
  check "shell empty command" (contains text "Writing command…");
  (* ANSI stripped from output, tail collapse with budget *)
  let many =
    List.init 20 (fun i -> "out" ^ string_of_int (i + 1))
    |> String.concat "\n"
  in
  let text =
    render
      (tool "bash"
         (completed [ str "command" "ls" ]
            ~content:
              [ Message.ToolText { text = "\027[31m" ^ many ^ "\027[0m" } ]))
  in
  check "shell output tail+ansi"
    (contains text "(13 earlier lines)" && contains text "out20"
    && not (contains text "\027"));
  (* stopped call: output split from notice *)
  let notice = "Command interrupted by user" in
  let state =
    Message.Error
      {
        input = [ str "command" "sleep 9" ];
        content = None;
        metadata =
          Some
            [
              ("interrupted", Message.Bool true);
              str "notice" notice;
            ];
        error =
          {
            Message.type_ = "aborted";
            message = "partial output\n\n" ^ notice;
            status = None;
            retryAfterMs = None;
            response_body = None;
          };
      }
  in
  let text = render (tool "bash" state) in
  check "shell stopped split"
    (contains text "partial output" && contains text notice
    && not (contains text ("partial output\n\n" ^ notice)));
  (* background badge *)
  let text =
    render
      (tool "bash"
         (completed [ str "command" "sleep 9" ]
            ~metadata:(Some [ str "status" "running" ])))
  in
  check "shell background badge" (contains text " Background ")

(* ---------- read / glob / websearch ---------- *)

let () =
  let text =
    render
      (tool "read"
         (completed [ str "path" "a.txt" ]
            ~metadata:
              (Some
                 [
                   ( "loaded",
                     Message.Array
                       [ Message.String "AGENTS.md"; Message.Int 3 ] );
                 ])))
  in
  check "read loaded" (contains text "↳ Loaded AGENTS.md");
  (* loaded only on completed *)
  let text =
    render
      (tool "read"
         (Message.Running
            {
              input = [ str "path" "a.txt" ];
              metadata =
                [ ("loaded", Message.Array [ Message.String "AGENTS.md" ]) ];
              data = None;
            }))
  in
  check "read loaded running hidden" (not (contains text "Loaded"));
  (* range presence: non-numeric offset still shows :1- *)
  let text =
    render
      (tool "read"
         (completed [ str "path" "a.txt"; str "offset" "x" ]))
  in
  check "read range presence" (contains text "Read a.txt:1-");
  let text =
    render
      (tool "read"
         (completed
            [ str "path" "a.txt"; int "offset" 5; int "limit" 10 ]))
  in
  check "read range" (contains text "Read a.txt:5-14");
  (* empty pattern stays pending *)
  let text = render (tool "glob" (completed [ str "pattern" "" ])) in
  check "glob empty pending" (contains text "Finding files…");
  (* provider display name *)
  let text =
    render
      (tool "websearch"
         (completed [ str "query" "q" ]
            ~metadata:(Some [ str "provider" "opencode" ])))
  in
  check "websearch opencode" (contains text "Web Search via OpenCode");
  let text =
    render
      (tool "websearch"
         (completed [ str "query" "q" ]
            ~metadata:(Some [ str "provider" "exa" ])))
  in
  check "websearch capitalize" (contains text "Web Search via Exa");
  check "provider name empty"
    (Tui_message.web_search_provider_name (Some "") = "")

(* ---------- write/edit diagnostics, patch tiers ---------- *)

let diagnostics =
  ( "diagnostics",
    Message.Object
      [
        ( "a.ml",
          Message.Array
            [
              Message.Object
                [
                  int "severity" 1;
                  ( "range",
                    Message.Object
                      [
                        ( "start",
                          Message.Object [ int "line" 0; int "character" 4 ]
                        );
                      ] );
                  str "message" "type error";
                ];
              Message.Object
                [
                  int "severity" 2;
                  ( "range",
                    Message.Object
                      [
                        ( "start",
                          Message.Object [ int "line" 1; int "character" 0 ]
                        );
                      ] );
                  str "message" "warning only";
                ];
            ] );
      ] )

let () =
  let text =
    render
      (tool "write"
         (completed
            [ str "path" "a.ml"; str "content" "let x = 1" ]
            ~metadata:(Some [ diagnostics ])))
  in
  check "write diagnostics"
    (contains text "Error [1:5] type error"
    && not (contains text "warning only"));
  (* patch: applied tier *)
  let text =
    render
      (tool "apply_patch"
         (completed [ str "patchText" "*** Add File: b.txt\n+hi" ]
            ~metadata:
              (Some
                 [
                   ( "applied",
                     Message.Array
                       [
                         Message.Object
                           [ str "type" "add"; str "resource" "b.txt" ];
                         Message.Object
                           [ str "type" "delete"; str "resource" "c.txt" ];
                       ] );
                 ])))
  in
  check "patch applied"
    (contains text "# Created b.txt" && contains text "# Deleted c.txt");
  (* patch: single target from patchText while running *)
  let text =
    render
      (tool "apply_patch"
         (Message.Running
            {
              input =
                [ str "patchText" "*** Update File: src/a.ml\n@@\n-x\n+y" ];
              metadata = [];
              data = None;
            }))
  in
  check "patch target" (contains text "Patching src/a.ml");
  (* patch: changed file labels + counts fallback for delete *)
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
  let text =
    render
      (tool "apply_patch"
         (completed [ str "patchText" "..." ]
            ~metadata:
              (Some
                 [
                   ( "files",
                     Message.Array
                       [
                         file "add" "new.txt" "@@ -0,0 +1 @@\n+hi" 1 0;
                         file "delete" "old.txt" "@@ -1 +0,0 @@\n-bye" 0 1;
                       ] );
                 ])))
  in
  check "patch file labels"
    (contains text "# Created new.txt" && contains text "# Deleted old.txt"
    && contains text "-1 line");
  (* strict parse: missing counts drops the file, falls to target *)
  let text =
    render
      (tool "apply_patch"
         (completed
            [ str "patchText" "*** Update File: src/a.ml\n@@\n-x" ]
            ~metadata:
              (Some
                 [
                   ( "files",
                     Message.Array
                       [
                         Message.Object
                           [
                             str "file" "src/a.ml";
                             str "patch" "@@\n-x";
                           ];
                       ] );
                 ])))
  in
  check "patch strict drop" (contains text "Patching src/a.ml");
  (* empty type/path are falsy in the original and drop the file *)
  let text =
    render
      (tool "apply_patch"
         (completed
            [ str "patchText" "*** Update File: src/a.ml\n@@\n-x" ]
            ~metadata:
              (Some
                 [
                   ( "files",
                     Message.Array
                       [
                         Message.Object
                           [
                             str "type" "";
                             str "file" "src/a.ml";
                             str "patch" "@@\n-x";
                             int "additions" 0;
                             int "deletions" 1;
                           ];
                       ] );
                 ])))
  in
  check "patch empty type drop" (contains text "Patching src/a.ml");
  (* target marker anywhere in a line (global regex) *)
  let text =
    render
      (tool "apply_patch"
         (Message.Running
            {
              input =
                [ str "patchText" "note *** Update File: src/b.ml" ];
              metadata = [];
              data = None;
            }))
  in
  check "patch target mid-line" (contains text "Patching src/b.ml")

(* ---------- execute / question / todo / generic ---------- *)

let () =
  (* execute runtime error previews output *)
  let text =
    render
      (tool "execute"
         (completed [ str "code" "boom()" ]
            ~content:
              [ Message.ToolText { text = "line1\nline2\nline3\nline4\nline5" } ]
            ~metadata:(Some [ ("error", Message.Bool true) ])))
  in
  check "execute error preview"
    (contains text "↳ line1" && contains text "line4…"
    && not (contains text "line5"));
  let text =
    render
      (tool "execute"
         (completed [ str "code" "ok()" ]
            ~content:[ Message.ToolText { text = "fine" } ]))
  in
  check "execute no preview on success" (not (contains text "↳ fine"));
  (* question strict parse *)
  let text =
    render
      (tool "question"
         (completed
            [
              ( "questions",
                Message.Array
                  [
                    Message.Object [ str "question" "Pick?" ];
                    Message.Object [ str "question" "" ];
                    Message.Object [];
                  ] );
            ]
            ~metadata:
              (Some
                 [
                   ( "answers",
                     Message.Array
                       [ Message.Array [ Message.String "yes" ] ] );
                 ])))
  in
  check "question strict"
    (contains text "Pick?" && contains text "yes");
  (* non-array answer is no answer *)
  let text =
    render
      (tool "question"
         (completed
            [
              ( "questions",
                Message.Array
                  [ Message.Object [ str "question" "Pick?" ] ] );
            ]
            ~metadata:
              (Some
                 [ ("answers", Message.Array [ Message.String "yes" ]) ])))
  in
  check "question answer strict" (contains text "(no answer)");
  (* todo strict parse *)
  let text =
    render
      (tool "todowrite"
         (completed
            [
              ( "todos",
                Message.Array
                  [
                    Message.Object
                      [ str "content" "task"; str "status" "bogus" ];
                    Message.Object [ str "content" "" ];
                  ] );
            ]))
  in
  check "todo strict" (contains text "[ ] task");
  (* generic summary collapses all whitespace *)
  let text =
    render
      (tool "custom"
         (completed [ str "q" "a\t b\n\nc" ]))
  in
  check "generic whitespace" (contains text "custom [q=a b c]");
  (* skill empty name stays pending *)
  let text = render (tool "skill" (completed [ str "id" "" ])) in
  check "skill empty pending" (contains text "Loading skill…")

(* ---------- footer / synthetic / compaction ---------- *)

let assistant ?error ?retry () =
  Message.assistant ~agent:"build" ~finish:"stop"
    ~model:{ Message.id = "m1"; providerID = "p1"; variant = None }
    ?error ?retry
    [ Message.Text { text = "hi"; native = None } ]

let () =
  let error =
    {
      Message.type_ = "provider.free-limit";
      message = "free limit";
      status = Some 429;
      retryAfterMs = Some 3600000;
      response_body = None;
    }
  in
  let text =
    join
      (Tui_message.message_lines ~color:false ~width:80
         (assistant ~error ()))
  in
  check "free limit no reset"
    (contains text "You've used today's free messages."
    && not (contains text "reset at"));
  (* retry present: no free-limit notice, ceil seconds *)
  let retry =
    {
      Message.attempt = 2;
      at = Int64.add (Message.now_ms ()) 1500L;
      error;
    }
  in
  let text =
    join
      (Tui_message.message_lines ~color:false ~width:80
         (assistant ~error ~retry ()))
  in
  check "retry ceil + no notice"
    (contains text "Retrying in 2s"
    && not (contains text "free messages"));
  (* synthetic completion without state: "! Actor finished" *)
  let message =
    Message.synthetic
      ~metadata:[ str "source" "shell" ]
      ~description:"ls   -la\n  /tmp"
      "ignored"
  in
  let text =
    join (Tui_message.message_lines ~color:false ~width:80 message)
  in
  check "synthetic heading"
    (contains text "! Shell finished · ls -la /tmp");
  (* compaction usage uses Locale.number *)
  let tokens =
    {
      Message.input = 1200.;
      output = 300.;
      reasoning = 0.;
      cache_read = 0.;
      cache_write = 0.;
    }
  in
  let message =
    Message.Compaction
      {
        base = Message.base ();
        reason = "manual";
        status =
          Message.Compaction_completed
            {
              model = None;
              credentialID = None;
              native_messages = None;
              native_extra = [];
              summary = "summary";
              cost = None;
              tokens = Some tokens;
            };
      }
  in
  let text =
    join (Tui_message.message_lines ~color:false ~width:80 message)
  in
  check "compaction usage number" (contains text "1.2K in · 300 out")

let () =
  if !failures > 0 then begin
    Printf.printf "%d failures\n%!" !failures;
    exit 1
  end
  else Printf.printf "all ok\n%!"
