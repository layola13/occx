(* ocmini plugin server part: commands only, no prompt injection. *)
open Plugin_sdk

(* Prompt rewriting is forbidden: the free-model gateway judges
   prompt shape and rejects modified prompts with 429
   FreeUsageLimitError (2026-12-21). The dialogue-settings
   instruction layer is therefore NOT injected; settings tools
   are injected by the frontend part. Hook kept, unchanged. *)
let context_hook event = Ok event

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
