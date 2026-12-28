(* Startup --continue/--session resolving flow (cli handlers/default.ts
   + tui app.tsx + context/args.tsx + routes/home.tsx +
   routes/session/index.tsx):

   - An explicit --session wins over --continue. An existing id opens
     that session; a missing id is NOT created up front -- it becomes
     newSessionID, taken by the first session the home composer
     creates (restored if that create fails).
   - --continue without --session resolves asynchronously: no route
     (and no tabs) mounts while resolving. It lists limit 1, order
     desc, parentID null, archived false, in the default location's
     directory. A match opens that session; no match (or a list/fork
     failure, after a toast) lands on home.
   - The startup prompt fills exactly one composer. Plain --prompt,
     --session (existing or new) and a matched --continue auto-submit
     it once model/agent are ready and the composer text is still the
     prompt. A --continue that resolves to home carries the prompt as
     the home route prompt: prefilled but NOT auto-submitted. *)

type prompt_mode = Auto_submit | Unsent | No_prompt

type target =
  | Existing_session of string
  | New_session_id of string
  | Continued_session of string
  | Home

type resolution = { target : target; prompt_mode : prompt_mode }

let should_continue ~continue_ ~session_id =
  continue_ && session_id = None

(* app.tsx: resolving starts true only for --continue without an
   explicit --session (root has no --fork; --fork --session is the
   run/mini surface). *)
let initially_resolving ~continue_ ~session_id =
  should_continue ~continue_ ~session_id

let resolve ~session_id ~session_exists ~continue_ ~continued_id ~prompt =
  let has_prompt = match prompt with Some text -> text <> "" | None -> false in
  let auto = if has_prompt then Auto_submit else No_prompt in
  match session_id with
  | Some id ->
      {
        target =
          (if session_exists then Existing_session id else New_session_id id);
        prompt_mode = auto;
      }
  | None ->
      if not continue_ then { target = Home; prompt_mode = auto }
      else
        match continued_id with
        | Some id -> { target = Continued_session id; prompt_mode = auto }
        | None ->
            {
              target = Home;
              prompt_mode = (if has_prompt then Unsent else No_prompt);
            }
