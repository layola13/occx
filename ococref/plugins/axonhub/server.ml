(* axonhub server part: no model-surface change. The
   session/context hook returns the event unchanged -- prompt
   rewriting is forbidden (the free-model gateway judges prompt
   shape and rejects modified prompts with 429
   FreeUsageLimitError, measured 2026-12-21). Commands mirror
   the tui actions for serve/API callers: export writes the
   request export file; stats refreshes a snapshot file the
   dashboard can be checked against. *)
open Plugin_sdk

let context_hook event = Ok event

let export_command format =
  {
    name = "axonhub-export-" ^ format;
    description = Some ("Export axonhub requests to " ^ format);
    run =
      (fun _invocation ->
        match Axonhub_common.load () with
        | Error message -> Error message
        | Ok records ->
            ignore (Axonhub_common.write_export format records);
            Ok ());
  }

let () =
  serve_server
    {
      (default_server ~id:"axonhub") with
      hooks =
        [
          {
            domain = "session";
            name = "context";
            provider_id = None;
            run = context_hook;
          };
        ];
      commands =
        [
          export_command "csv";
          export_command "json";
          {
            name = "axonhub-stats";
            description =
              Some "Write axonhub overview snapshot to config dir";
            run =
              (fun _invocation ->
                match Axonhub_common.load () with
                | Error message -> Error message
                | Ok records ->
                    let dir = Axonhub_common.config_dir () in
                    Axonhub_common.mkdir_p dir;
                    let path = Filename.concat dir "axonhub-stats.txt" in
                    let channel = open_out path in
                    output_string channel
                      (String.concat "\n"
                         (Axonhub_common.overview_lines "all" records));
                    output_char channel '\n';
                    close_out channel;
                    Ok ());
          };
        ];
    }
