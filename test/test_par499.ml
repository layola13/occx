(* par499: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (read as text only: cli-rs dialogs/{mod,mcp,status,
   shell_output,execute,error_details,palette,model,
   free_models}.rs, dialogs/integration/{mod,form}.rs,
   ui/{form,scroll}.rs, local cli_config.rs scroll speed
   decode; tui util/{scroll,error-details}.ts).

   No provable semantic difference found in this pass: the
   areas above were rechecked against the Rust dialogs (the
   replica's reference where TS and Rust differ) and matched,
   including MCP status/toggle wording, shell-output and
   execute dialog height caps, error-details copy/investigate
   text, connect boolean option order and rename trimming,
   and execute-output JSON/Warnings/Logs splitting. Zero
   library changes; the probes below pin edge semantics
   verified during the rescan so a later line does not
   regress them. Avoids par475 dialogs probes, par479
   experiments, par491 go-upsell, and par495 model.json
   patch sanitization. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par499: " ^ name)

(* --- dialogs/mcp.rs status_label/toggle_title --- *)

let server name status : Tui_dialogs.mcp_server =
  { name; status; error = None; integration_id = None }

let () =
  check "mcp loading wins over connected"
    (Tui_dialogs.mcp_status_label ~loading:true (server "a" "connected")
    = "Connecting \u{2026}");
  check "mcp pending reads connecting"
    (Tui_dialogs.mcp_status_label ~loading:false (server "a" "pending")
    = "Connecting \u{2026}");
  check "mcp unknown status reads disabled"
    (Tui_dialogs.mcp_status_label ~loading:false (server "a" "starting")
    = "Disabled \u{25cb}");
  check "mcp toggle titles"
    (Tui_dialogs.mcp_toggle_title (Some (server "a" "connected"))
     = "disconnect"
    && Tui_dialogs.mcp_toggle_title (Some (server "a" "failed")) = "retry"
    && Tui_dialogs.mcp_toggle_title (Some (server "a" "needs_auth"))
       = "sign in"
    && Tui_dialogs.mcp_toggle_title (Some (server "a" "pending"))
       = "connect"
    && Tui_dialogs.mcp_toggle_title None = "connect")

(* --- dialogs/status.rs describe/header --- *)

let () =
  check "status header singular and plural"
    (Tui_dialogs.status_header [ server "a" "connected" ] = "1 MCP server"
    && Tui_dialogs.status_header
         [ server "a" "connected"; server "b" "disabled" ]
       = "2 MCP servers");
  check "status detail disabled and pending"
    (Tui_dialogs.status_detail (server "a" "disabled")
     = "Disabled in configuration"
    && Tui_dialogs.status_detail (server "a" "pending") = "pending"
    && Tui_dialogs.status_detail (server "a" "starting") = "starting")

(* --- dialogs/shell_output.rs + execute.rs height caps --- *)

let () =
  (* shell: max(3, h * 6 / 10 - 6), integer division *)
  check "shell height floor"
    (Tui_screens.shell_height ~terminal_height:10 = 3
    && Tui_screens.shell_height ~terminal_height:15 = 3);
  check "shell height steps"
    (Tui_screens.shell_height ~terminal_height:20 = 6
    && Tui_screens.shell_height ~terminal_height:24 = 8
    && Tui_screens.shell_height ~terminal_height:25 = 9);
  (* execute: max(3, h * 7 / 10 - 6) *)
  check "execute height floor and steps"
    (Tui_screens.execute_max_height ~terminal_height:10 = 3
    && Tui_screens.execute_max_height ~terminal_height:20 = 8
    && Tui_screens.execute_max_height ~terminal_height:24 = 10
    && Tui_screens.execute_max_height ~terminal_height:30 = 15)

(* --- dialogs/error_details.rs details() --- *)

let () =
  let details : Tui_screens.error_details =
    {
      error_title = "MCP server: x";
      source = None;
      error = "boom";
      context = Some "Status: failed\nConfiguration: mcp.servers.x";
      diagnostic_ref = Some "ref-1";
    }
  in
  check "error details text"
    (Tui_screens.error_details_text details
    = "MCP server: x\nStatus: failed\nConfiguration: mcp.servers.x\n\
       Error: boom\nReference: ref-1");
  check "error details prompt"
    (Tui_screens.error_details_prompt details
    = "Investigate why this OpenCode component failed in the current \
       project.\n\n\
       MCP server: x\nStatus: failed\nConfiguration: mcp.servers.x\n\
       Error: boom\nReference: ref-1\n\n\
       Find the server log entry matching reference ref-1 and inspect \
       its original cause. If the server logs are not accessible from \
       this session, say so and ask for the matching log entry; do not \
       infer the cause from the reference alone.\n\n\
       Inspect the relevant project and global OpenCode configuration, \
       startup or loading behavior, required environment variables or \
       credentials, dependencies, and logs. Identify the root cause \
       and recommend a fix. Do not expose credentials.")

(* --- dialogs/integration/form.rs boolean order, rename trim --- *)

let () =
  check "boolean default false lists No first"
    (Connect.boolean_options ~default:(Some (Json.Bool false))
    = [ ("No", false); ("Yes", true) ]);
  check "boolean other defaults list Yes first"
    (Connect.boolean_options ~default:(Some (Json.Bool true))
     = [ ("Yes", true); ("No", false) ]
    && Connect.boolean_options ~default:None
       = [ ("Yes", true); ("No", false) ]
    && Connect.boolean_options ~default:(Some (Json.String "false"))
       = [ ("Yes", true); ("No", false) ]);
  (* Rust str::trim: U+0085 is whitespace, U+FEFF is not *)
  check "rename label rust trim"
    (Connect.rename_label "\u{85}  work  \u{85}" = Some "work"
    && Connect.rename_label " \u{85} " = None
    && Connect.rename_label "\u{feff}work" = Some "\u{feff}work")

(* --- dialogs/execute.rs highlighted(): earliest marker wins --- *)

let () =
  check "execute output logs before warnings"
    (Tui_screens.format_execute_output
       "{\"a\":1}\n\nLogs:\nlog line\n\nWarnings:\nwarn line"
    = ( Some "{\n  \"a\": 1\n}",
        Some "Logs:\nlog line\n\nWarnings:\nwarn line" ));
  check "execute output warnings before logs"
    (Tui_screens.format_execute_output
       "[1,2]\n\nWarnings:\nwarn line\n\nLogs:\nlog line"
    = (Some "[\n  1,\n  2\n]", Some "Warnings:\nwarn line\n\nLogs:\nlog line"));
  check "execute output marker without blank line is plain"
    (Tui_screens.format_execute_output "{\"a\":1}\nLogs:\nlog line"
    = (None, None))
