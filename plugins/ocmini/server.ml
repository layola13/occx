(* ocmini plugin server part: session/context hook that, while
   the waterfall frontend is on (shared state file written by
   the tui/frontend parts), appends the dialogue-settings
   instruction layer to every turn. The settings tools
   themselves are injected per-turn by the frontend part via
   the generic frontend context hook, because executing them
   needs the live frontend session; this server part owns the
   instruction layer so it also applies to turns driven
   through serve/attach on the same conversation. *)
open Plugin_sdk

let context_hook event =
  if not (Waterfall_actions.read_ocmini_on ()) then Ok event
  else
    let system =
      match Json.find "system" event with
      | Some (Json.Array parts) ->
          Json.Array (parts @ [ Json.String Ocmini_tools.instruction ])
      | _ -> Json.Array [ Json.String Ocmini_tools.instruction ]
    in
    Ok
      (Json.Object
         [
           ( "sessionID",
             Option.value (Json.find "sessionID" event) ~default:Json.Null );
           ( "agent",
             Option.value (Json.find "agent" event) ~default:Json.Null );
           ("system", system);
           ( "tools",
             Option.value (Json.find "tools" event)
               ~default:(Json.Array []) );
         ])

let () =
  serve_server
    {
      (default_server ~id:"ocmini") with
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
          {
            name = "mini-mode";
            description =
              Some "Mark the ocmini waterfall frontend active";
            run =
              (fun _invocation ->
                Waterfall_actions.enter_mode "mini";
                Ok ());
          };
          {
            name = "mini-off";
            description =
              Some "Mark the ocmini waterfall frontend inactive";
            run =
              (fun _invocation ->
                Waterfall_actions.write_ocmini_on false;
                Ok ());
          };
        ];
    }
