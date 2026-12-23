(* par563: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   packages/tui/src/component/dialog-{agent,config,debug,
   experiments,highlights,image-preview,integration,mcp,model,
   model-free,open,session-list,session-rename,skill,stash,
   status,theme-list,update,variant,workspaces}.tsx,
   command-palette.tsx, model-options.tsx, ui/dialog{,-alert,
   -confirm,-export-options,-export-result,-help,-prompt,
   -select}.tsx, routes/session/dialog-{execute,fork,message,
   timeline}.tsx, model-preference.ts, util/form.ts, and
   packages/cli-rs/crates/tui/src/dialogs/*.rs incl.
   integration/{mod,form}.rs and automations/).

   Two provable gaps, both cli-rs readings the TS dialogs do
   not share (the reference settled by earlier lanes):
   - dialogs/integration Command::poll trims the pending
     command message (Rust str::trim) before showing it; the
     TS dialog kept it raw and ococ did too.
   - dialogs/execute Shown::new strips ANSI from a completed
     tool's joined text and only then trims (Rust trim), so
     whitespace the codes wrapped goes too; the TS dialog
     trimmed first (JS trim) and ococ did too.
   Everything else rechecked in this lane matched. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par563: " ^ name)

(* --- connect command pending output (integration/mod.rs
       Command::poll: pending.message.unwrap_or_default()
       .trim()) --- *)

let () =
  check "command output none is empty"
    (Connect.command_output_text None = "");
  check "command output trimmed"
    (Connect.command_output_text (Some "  opening browser\n")
     = "opening browser");
  check "command output inner space kept"
    (Connect.command_output_text (Some "\n a  b \t") = "a  b");
  (* Rust trim: U+0085 NEL is whitespace, U+FEFF is not (JS
     trim reads both the other way) *)
  check "command output NEL trims"
    (Connect.command_output_text (Some "\xc2\x85hi\xc2\x85") = "hi");
  check "command output FEFF stays"
    (Connect.command_output_text (Some "\xef\xbb\xbfhi\xef\xbb\xbf")
     = "\xef\xbb\xbfhi\xef\xbb\xbf");
  check "command output all whitespace is empty"
    (Connect.command_output_text (Some " \n\t ") = "")

(* --- execute dialog output (dialogs/execute.rs Shown::new:
       Completed joins text content, strip_ansi, then trim;
       Error strips ANSI only) --- *)

let tool state =
  Message.Tool
    {
      id = "tool-1";
      name = "execute";
      executed = None;
      native = None;
      state;
      time_created = 1000L;
      time_ran = None;
      time_completed = None;
    }

let output_of part =
  match Tui_message.execute_view_of_part part with
  | Some view -> view.Tui_screens.execute_output
  | None -> failwith "par563: execute view missing"

let completed texts =
  Message.Completed
    {
      input = [ ("code", Message.String "return 1") ];
      metadata = None;
      content =
        List.map (fun text -> Message.ToolText { text }) texts;
    }

let () =
  check "execute ansi-wrapped spaces trim"
    (output_of (tool (completed [ "\x1b[31m  hi  \x1b[0m" ]))
     = Some "hi");
  check "execute joined then trimmed"
    (output_of (tool (completed [ ""; " hi "; "" ])) = Some "hi");
  check "execute NEL trims"
    (output_of (tool (completed [ "\xc2\x85hi\xc2\x85" ]))
     = Some "hi");
  check "execute FEFF stays"
    (output_of
       (tool (completed [ "\xef\xbb\xbfhi\xef\xbb\xbf" ]))
     = Some "\xef\xbb\xbfhi\xef\xbb\xbf");
  check "execute whitespace only is no output"
    (output_of (tool (completed [ " \n " ])) = None);
  check "execute ansi only is no output"
    (output_of (tool (completed [ "\x1b[31m\x1b[0m" ])) = None);
  let errored =
    Message.Error
      {
        input = [ ("code", Message.String "x") ];
        metadata = None;
        content = None;
        error =
          {
            Message.type_ = "";
            message = "\x1b[31m  boom  \x1b[0m";
            status = None;
            response_body = None;
            retryAfterMs = None;
          };
      }
  in
  check "execute error stripped not trimmed"
    (output_of (tool errored) = Some "  boom  ")
