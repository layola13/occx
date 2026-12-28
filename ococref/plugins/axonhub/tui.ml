(* axonhub tui part: /axonhub-* slash commands. /axonhub enters
   the dashboard frontend (mode "axonhub", renderer beside this
   executable); the rest answer in place with statistics text.
   /opencode switches back to the original frontend, same
   session preserved. *)
open Plugin_sdk

let command ~key ~title ~description ~slash ?(arguments = false) ?run_mode
    ?run_layout run =
  {
    (default_tui_command ~key) with
    id = Some key;
    title = Some title;
    description = Some description;
    slash_name = Some slash;
    slash_arguments = arguments;
    run;
    run_mode = Option.value run_mode ~default:(fun _ -> None);
    run_layout = Option.value run_layout ~default:(fun _ -> None);
  }

let stats_command ~key ~title ~slash render =
  command ~key ~title ~description:title ~slash ~arguments:true
    (fun input -> Axonhub_common.with_records input render)

let () =
  serve_tui
    {
      id = "axonhub.tui";
      commands =
        [
          command ~key:"axonhub.enter" ~title:"AxonHub dashboard"
            ~description:"Request statistics dashboard"
            ~slash:"axonhub" ~arguments:true
            ~run_mode:(fun _ -> Some "axonhub")
            ~run_layout:(fun _ -> Some (frontend_layout_json ()))
            (fun input -> Axonhub_common.with_records_overview input);
          command ~key:"axonhub.leave" ~title:"Back to opencode"
            ~description:"Return to the original opencode frontend"
            ~slash:"opencode"
            ~run_mode:(fun _ -> Some "opencode")
            (fun _ -> Ok [ "opencode mode" ]);
          command ~key:"axonhub.stats" ~title:"AxonHub stats"
            ~description:"AxonHub stats" ~slash:"axonhub-stats"
            ~arguments:true
            (fun input -> Axonhub_common.with_records_overview input);
          stats_command ~key:"axonhub.models" ~title:"AxonHub by model"
            ~slash:"axonhub-models"
            (Axonhub_common.group_lines ~title:"by model"
               ~key:(fun r ->
                 if r.Axonhub_common.provider = "" then r.model
                 else r.provider ^ "/" ^ r.model));
          stats_command ~key:"axonhub.channels"
            ~title:"AxonHub by channel" ~slash:"axonhub-channels"
            (Axonhub_common.group_lines ~title:"by channel (provider)"
               ~key:(fun r -> r.Axonhub_common.provider));
          stats_command ~key:"axonhub.keys" ~title:"AxonHub by api key"
            ~slash:"axonhub-keys"
            (Axonhub_common.group_lines ~title:"by api key (credential)"
               ~key:(fun r ->
                 Axonhub_common.mask_credential r.Axonhub_common.credential));
          stats_command ~key:"axonhub.agents" ~title:"AxonHub by agent"
            ~slash:"axonhub-agents"
            (Axonhub_common.group_lines ~title:"by agent"
               ~key:(fun r -> r.Axonhub_common.agent));
          stats_command ~key:"axonhub.daily" ~title:"AxonHub daily"
            ~slash:"axonhub-daily" Axonhub_common.daily_lines;
          stats_command ~key:"axonhub.fastest" ~title:"AxonHub fastest"
            ~slash:"axonhub-fastest"
            (fun period records ->
              Axonhub_common.fastest_lines ~title:"models"
                ~key:(fun r ->
                  if r.Axonhub_common.provider = "" then r.model
                  else r.provider ^ "/" ^ r.model)
                period records
              @ [ "" ]
              @ Axonhub_common.fastest_lines ~title:"channels"
                  ~key:(fun r -> r.Axonhub_common.provider)
                  period records);
          stats_command ~key:"axonhub.success"
            ~title:"AxonHub channel success" ~slash:"axonhub-success"
            Axonhub_common.success_lines;
          command ~key:"axonhub.hourly" ~title:"AxonHub hourly"
            ~description:"Today's requests by hour" ~slash:"axonhub-hourly"
            (fun _input ->
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records ->
                  Ok
                    [
                      String.concat "\n"
                        (Axonhub_common.hourly_lines records);
                    ]);
          command ~key:"axonhub.performance"
            ~title:"AxonHub performance" ~description:"30d throughput/TTFT"
            ~slash:"axonhub-performance"
            (fun _input ->
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records ->
                  Ok
                    [
                      String.concat "\n"
                        (Axonhub_common.performance_lines records);
                    ]);
          command ~key:"axonhub.analytics" ~title:"AxonHub analytics"
            ~description:"Dimension shares table" ~slash:"axonhub-analytics"
            ~arguments:true
            (fun input ->
              let dimension =
                match String.trim (Option.value input ~default:"") with
                | "" -> "model"
                | value -> value
              in
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records ->
                  Ok
                    [
                      String.concat "\n"
                        (Axonhub_common.analytics_lines ~dimension "all"
                           records);
                    ]);
          stats_command ~key:"axonhub.errors" ~title:"AxonHub errors"
            ~slash:"axonhub-errors" Axonhub_common.errors_lines;
          stats_command ~key:"axonhub.sessions" ~title:"AxonHub sessions"
            ~slash:"axonhub-sessions" Axonhub_common.sessions_lines;
          stats_command ~key:"axonhub.projects" ~title:"AxonHub projects"
            ~slash:"axonhub-projects" Axonhub_common.projects_lines;
          command ~key:"axonhub.requests" ~title:"AxonHub requests"
            ~description:"Latest requests, optional count or filter"
            ~slash:"axonhub-requests" ~arguments:true
            (fun input ->
              let text = String.trim (Option.value input ~default:"") in
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records ->
                  let limit, scoped =
                    match int_of_string_opt text with
                    | Some count when count > 0 ->
                        (min count 100, records)
                    | _ -> (20, Axonhub_common.filter_text text records)
                  in
                  Ok
                    [
                      String.concat "\n"
                        (Axonhub_common.requests_lines ~limit scoped);
                    ]);
          command ~key:"axonhub.detail" ~title:"AxonHub request detail"
            ~description:"One request in full (#n or id prefix)"
            ~slash:"axonhub-detail" ~arguments:true
            (fun input ->
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records -> (
                  match
                    Axonhub_common.find_detail
                      (Option.value input ~default:"")
                      records
                  with
                  | Some record ->
                      Ok
                        [
                          String.concat "\n"
                            (Axonhub_common.detail_lines record);
                        ]
                  | None -> Ok [ "axonhub: no such request" ]));
          command ~key:"axonhub.export" ~title:"AxonHub export"
            ~description:"Export requests to csv/json"
            ~slash:"axonhub-export" ~arguments:true
            (fun input ->
              let format =
                match
                  String.trim
                    (String.lowercase_ascii (Option.value input ~default:""))
                with
                | "json" -> "json"
                | _ -> "csv"
              in
              match Axonhub_common.load () with
              | Error message -> Ok [ "axonhub: " ^ message ]
              | Ok records ->
                  let path = Axonhub_common.write_export format records in
                  Ok
                    [
                      Printf.sprintf "axonhub: exported %d requests to %s"
                        (List.length records) path;
                    ]);
          command ~key:"axonhub.help" ~title:"AxonHub help"
            ~description:"AxonHub commands" ~slash:"axonhub-help"
            (fun _ -> Ok [ Axonhub_common.help_text ]);
        ];
      toasts = [];
      slots = [ "append:sidebar.content" ];
      slot_texts =
        [
          ( "append",
            "sidebar.content",
            "axonhub · /axonhub dashboard · /axonhub-stats /axonhub-requests" );
        ];
      on_cleanup = (fun () -> ());
    }
