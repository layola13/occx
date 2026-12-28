(* cxu-permission tui part: /cxu-permission-* slash
   commands. Switching persists cli.json
   session.permissions (in the common core) and returns a
   generic permission-mode request so the host applies it
   to the live session immediately. *)
open Plugin_sdk

(* Toggle must be resolved once, before [exec] persists the
   new mode; recomputing it in run_permission would flip
   back. *)
let pending : string option ref = ref None

let () =
  serve_tui
    {
      id = "cxu-permission";
      commands =
        List.map
          (fun (name, description) ->
            {
              (default_tui_command ~key:name) with
              id = Some name;
              title = Some ("/" ^ name);
              description = Some description;
              slash_name = Some name;
              slash_arguments = true;
              run =
                (fun input ->
                  pending :=
                    Option.map
                      Cxu_permission_common.string_of_mode
                      (Cxu_permission_common.requested_mode name
                         (Option.value input ~default:""));
                  match
                    Cxu_permission_common.exec name
                      (Option.value input ~default:"")
                  with
                  | Ok lines -> Ok lines
                  | Error message -> Error message);
              run_permission = (fun _input -> !pending);
            })
          Cxu_permission_common.command_names;
      toasts = [];
      slots = [];
      slot_texts = [];
      on_cleanup = (fun () -> ());
    }
