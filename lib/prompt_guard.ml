(* Prompt rewriting is forbidden (user rule, 2026-12-21):
   the free-model gateway judges the exact shape of the
   system prompt and tool descriptions; changing even a
   little is treated as a violation and returns
   429 FreeUsageLimitError (measured 2026-12-21: legacy
   codex-skin prompt state in HOME made 0.1.148-0.1.180
   free models fail on the user's machine while 0.1.147,
   which ignored the hook, and a fresh HOME both worked).
   The session/context hook interface is retained, but any
   plugin that uses it to rewrite the system prompt or a
   tool description is rejected with an error. Returning
   the event unchanged is allowed. *)

let error_message =
  "session/context hook must not rewrite the system prompt or tool \
   descriptions: the free-model gateway judges prompt shape and \
   rejects modified prompts with 429 FreeUsageLimitError"

let validate ~system ~tools edited =
  let edited_system =
    match Json.find "system" edited with
    | Some (Json.Array items) ->
        List.filter_map
          (function Json.String part -> Some part | _ -> None)
          items
        |> Option.some
    | _ -> None
  in
  let edited_tools =
    match Json.find "tools" edited with
    | Some (Json.Array items) ->
        List.filter_map
          (fun item ->
            match (Json.find "name" item, Json.find "description" item) with
            | Some (Json.String name), Some (Json.String description) ->
                Some (name, description)
            | _ -> None)
          items
        |> Option.some
    | _ -> None
  in
  if edited_system = Some system && edited_tools = Some tools then Ok ()
  else Error error_message
