(* Claude Agent runtime: the local `claude` CLI as harness for the
   claude-agent provider, aligned with opencode
   packages/core/src/plugin/provider/claude-agent (provider.ts,
   integration.ts, session.ts, claude/{sessions,session,probe,
   status}.ts, language-model/{convert-claude-stream,
   convert-to-claude-message,usage,claude-agent-error,
   system-prompt,request-kind}.ts, sync/{record,decide,catch-up,
   checkpoints,fingerprint}.ts, tools/{pending,result,hooks,
   server,names}.ts). The wire itself lives in Claude_agent_proc.

   Account rotation (claude/accounts.ts), forkSession branching
   (claude/fork.ts, done directly on the transcript files the SDK
   helpers read) and the Claude web-search provider
   (claude/websearch.ts + websearch.ts) are wired. Remaining cut:
   the chat live context measurement (probe discovery measures
   every model; a window that changes mid-session is picked up at
   the next probe). *)

module Proc = Claude_agent_proc

let provider_id = Proc.provider_id let package = Proc.package

type failure = { message : string; limited : bool; retry_after_ms : int option;
  body : string option; status : int option; }

exception Failure of failure

let fail message = raise (Failure
       { message; limited = false; retry_after_ms = None; body = None; status = None })

(* ---------- storage (ctx.storage) ---------- *)

type storage = { get : string -> Json.t option; set : string -> Json.t -> unit;
  remove : string -> unit; scan : string -> string list; }

let memory_storage () = let table = Hashtbl.create 16 in {
    get = (fun key -> Hashtbl.find_opt table key);
    set = (fun key value -> Hashtbl.replace table key value);
    remove = (fun key -> Hashtbl.remove table key); scan = (fun prefix -> Hashtbl.fold
          (fun key _ acc -> if
              String.length key >= String.length prefix
              && String.sub key 0 (String.length prefix) = prefix then key :: acc else acc)
          table [] |> List.sort String.compare); }

(* Plugin storage namespace (plugin/host.ts): kv keys are
   plugin:<hex of plugin id, 4 digits per char>:<key>, kept in the
   same state/plugin-storage.json file the oauth storage uses. *) let storage_namespace =
  let buffer = Buffer.create 64 in
  Buffer.add_string buffer "plugin:"; String.iter
    (fun c -> Printf.bprintf buffer "%04x" (Char.code c)) "opencode.provider.claude-agent";
  Buffer.add_char buffer ':'; Buffer.contents buffer

let file_storage path = let load () = match (let ic = open_in_bin path in
       let text = really_input_string ic (in_channel_length ic) in close_in ic;
       Json.parse text) with
    | Ok (Json.Object fields) -> fields | _ -> [] | exception _ -> [] in let save fields =
    (try Unix.mkdir (Filename.dirname path) 0o700 with _ -> ());
    let tmp = Printf.sprintf "%s.%d.tmp" path (Unix.getpid ()) in let fd = Unix.openfile tmp
        [ Unix.O_CLOEXEC; Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600 in Fun.protect
      ~finally:(fun () -> Unix.close fd) (fun () ->
        let oc = Unix.out_channel_of_descr fd in
        output_string oc (Json.to_string (Json.Object fields)); flush oc);
    Unix.rename tmp path in {
    get = (fun key -> List.assoc_opt (storage_namespace ^ key) (load ())); set =
      (fun key value -> save ((storage_namespace ^ key, value)
          :: List.remove_assoc (storage_namespace ^ key) (load ()))); remove = (fun key ->
        save (List.remove_assoc (storage_namespace ^ key) (load ()))); scan = (fun prefix ->
        load ()
        |> List.filter_map (fun (key, _) ->
               let full = storage_namespace ^ prefix in if
                 String.length key >= String.length full
                 && String.sub key 0 (String.length full) = full then Some (String.sub key
                      (String.length storage_namespace)
                      (String.length key - String.length storage_namespace)) else None)); }

let default_storage () =
  let paths = Platform.Paths.current () in
  file_storage (Filename.concat paths.state "plugin-storage.json")

(* ---------- session record (sync/record.ts) ---------- *)

type checkpoint = { hash : string; claude_message_id : string option }

type record = { claude_session_id : string; history : checkpoint list; interrupted : bool; }

(* Each Claude config folder has its own transcripts, so a chat
   keeps one record per folder. *)
let record_key session_id config_dir = match config_dir with
  | Some dir -> Printf.sprintf "sessions/%s:%s" session_id dir
  | None -> "sessions/" ^ session_id

let record_of_json json =
  match Json.find "claudeSessionID" json with
  | Some (Json.String claude_session_id) -> let history =
        match Json.find "history" json with | Some (Json.Array items) -> List.filter_map
              (fun item -> match Json.find "hash" item with | Some (Json.String hash) ->
                    Some { hash; claude_message_id =
                          (match Json.find "claudeMessageID" item with
                           | Some (Json.String id) -> Some id | _ -> None); } | _ -> None)
              items | _ -> [] in Some { claude_session_id; history; interrupted =
            (match Json.find "interrupted" json with | Some (Json.Bool flag) -> flag
             | _ -> false); } | _ -> None

let record_to_json record = Json.Object [
      ("claudeSessionID", Json.String record.claude_session_id); ( "history", Json.Array
          (List.map (fun checkpoint -> Json.Object
                 (("hash", Json.String checkpoint.hash) ::
                 (match checkpoint.claude_message_id with
                  | Some id -> [ ("claudeMessageID", Json.String id) ] | None -> [])))
             record.history) );
      ("interrupted", Json.Bool record.interrupted); ]

let record_get storage session_id config_dir =
  Option.bind (storage.get (record_key session_id config_dir)) record_of_json

let record_set storage session_id config_dir record =
  storage.set (record_key session_id config_dir) (record_to_json record)

let record_remove storage session_id =
  storage.remove (record_key session_id None);
  List.iter storage.remove (storage.scan (record_key session_id None ^ ":"))

(* io.ts sessionExists for a named folder: a non-empty transcript
   under <configDir>/projects/*/<sessionID>.jsonl. The default
   folder goes through the SDK helper in the original; here the
   same folder scan over ~/.claude stands in for it. *)
let session_exists getenv session_id config_dir = let dir = match config_dir with
    | Some dir -> dir
    | None -> Filename.concat (Proc.home_of getenv) ".claude" in
  let projects = Filename.concat dir "projects" in match Sys.readdir projects with
  | exception Sys_error _ -> false | folders -> Array.exists (fun folder -> let file =
            Filename.concat (Filename.concat projects folder) (session_id ^ ".jsonl") in
          try (Unix.stat file).Unix.st_size > 0 with Unix.Unix_error _ -> false) folders

(* io.ts remove: delete the transcript file(s). *)
let remove_transcript getenv session_id config_dir = let dir = match config_dir with
    | Some dir -> dir
    | None -> Filename.concat (Proc.home_of getenv) ".claude" in
  let projects = Filename.concat dir "projects" in match Sys.readdir projects with
  | exception Sys_error _ -> () | folders -> Array.iter (fun folder -> let file =
            Filename.concat (Filename.concat projects folder) (session_id ^ ".jsonl") in
          try Unix.unlink file with Unix.Unix_error _ -> ()) folders

(* The transcript file for a Claude session in a config folder:
   <configDir>/projects/*/<sessionID>.jsonl, the layout the SDK
   session helpers search. *)
let transcript_path getenv session_id config_dir = let dir = match config_dir with
    | Some dir -> dir
    | None -> Filename.concat (Proc.home_of getenv) ".claude" in
  let projects = Filename.concat dir "projects" in match Sys.readdir projects with
  | exception Sys_error _ -> None | folders -> Array.to_list folders
      |> List.find_map (fun folder -> let file =
            Filename.concat (Filename.concat projects folder) (session_id ^ ".jsonl") in
          try if (Unix.stat file).Unix.st_size > 0 then Some file else None
          with Unix.Unix_error _ -> None)

(* claude/fork.ts without the SDK: copy the transcript prefix up
   to [message_id] into a fresh session file beside the source,
   with fresh UUIDs (parentUuid remapped through the copy), then
   verify the copied prefix carries the same type/message pairs
   before mapping checkpoints onto it. A missing transcript or
   boundary message is [None] -- the caller replays the history
   into a fresh session instead, as a branch does when the SDK
   helper is unavailable. A copy that fails verification is
   deleted and raises, as the original rethrows. *)
let fork_transcript ~getenv ~config_dir session_id message_id =
  match transcript_path getenv session_id config_dir with
  | None -> None | Some source_path -> let lines =
        let ic = open_in_bin source_path in Fun.protect
          ~finally:(fun () -> close_in_noerr ic) (fun () ->
            let rec go acc = match input_line ic with
              | line -> go (line :: acc) | exception End_of_file -> List.rev acc in
            go []) in
      let entries = List.map (fun line -> match Json.parse line with
            | Ok json -> Some json | Error _ -> None) lines in
      let rec find index = function
        | [] -> None | Some entry :: _ when Proc.string_field "uuid" entry
              = Some message_id -> Some index | _ :: rest -> find (index + 1) rest in
      (match find 0 entries with | None -> None | Some end_index ->
         let prefix = List.filteri (fun index _ -> index <= end_index) entries in
         let new_session_id = Proc.uuid () in let mapping = ref [] in
         let remap uuid = match List.assoc_opt uuid !mapping with
           | Some mapped -> mapped | None -> let mapped = Proc.uuid () in
               mapping := (uuid, mapped) :: !mapping; mapped in
         let copied = List.map (fun entry -> match entry with
               | None -> None | Some (Json.Object fields) -> Some (Json.Object
                     (List.map (fun (name, value) -> match (name, value) with
                          | "uuid", Json.String uuid -> (name, Json.String (remap uuid))
                          | "parentUuid", Json.String parent ->
                              (name, Json.String (remap parent))
                          | ("sessionId" | "session_id"), Json.String _ ->
                              (name, Json.String new_session_id)
                          | _ -> (name, value)) fields))
               | Some other -> Some other) prefix in
         let verified = List.length copied = end_index + 1 && List.for_all2
             (fun before after -> match (before, after) with
                | Some before, Some after ->
                    Proc.string_field "type" before = Proc.string_field "type" after
                    && Json.find "message" before = Json.find "message" after
                | None, None -> true | _ -> false) prefix copied in
         let target_path = Filename.concat (Filename.dirname source_path)
             (new_session_id ^ ".jsonl") in
         if not verified then begin
           (try Unix.unlink target_path with Unix.Unix_error _ -> ());
           fail "Claude fork did not preserve the requested history boundary" end;
         let oc = open_out_bin target_path in Fun.protect
           ~finally:(fun () -> close_out_noerr oc) (fun () ->
             List.iter2 (fun line entry -> output_string oc
                 ((match entry with Some json -> Json.to_string json | None -> line)
                  ^ "\n"))
               (List.filteri (fun index _ -> index <= end_index) lines) copied);
         Some (new_session_id, List.rev !mapping))

(* ---------- prompt lowering ---------- *)

type part = | Text of string
  | File of { media_type : string; data : string; filename : string option }
  | Tool_call of { id : string; name : string; input : Json.t } | Tool_result of {
      id : string; name : string; output : tool_output; aborted : bool; }

and tool_output = | Text_output of string | Json_output of Json.t
  | Content_output of part list (* text/file parts *)
  | Error_text of string | Denied of string option

type prompt_message = { role : string; parts : part list }

let rec json_of_message_json = function | Message.Null -> Json.Null
  | Message.Bool value -> Json.Bool value
  | Message.Int value -> Json.Number (string_of_int value)
  | Message.Float value -> Json.Number (Printf.sprintf "%g" value)
  | Message.String value -> Json.String value
  | Message.Array values -> Json.Array (List.map json_of_message_json values)
  | Message.Object fields -> Json.Object
        (List.map (fun (name, value) -> (name, json_of_message_json value)) fields)

let rec message_json_of_json = function | Json.Null -> Message.Null
  | Json.Bool value -> Message.Bool value | Json.Number text -> (
      match int_of_string_opt text with | Some value -> Message.Int value | None -> (
          match float_of_string_opt text with
          | Some value -> Message.Float value | None -> Message.String text))
  | Json.String value -> Message.String value
  | Json.Array values -> Message.Array (List.map message_json_of_json values)
  | Json.Object fields -> Message.Object (List.map
           (fun (name, value) -> (name, message_json_of_json value)) fields)

let tool_input_of_state = function
  | Message.Streaming { input } -> ( match Json.parse input with | Ok json -> json
      | Error _ -> Json.String input) | Message.Running { input; _ }
  | Message.Completed { input; _ } | Message.Error { input; _ } ->
      json_of_message_json (Message.Object input)

let tool_result_part = function
  | Message.Tool { id; name; state = Message.Completed { content; _ }; _ } -> let parts =
        List.map (function
            | Message.ToolText { text } -> Text text
            | Message.ToolFile { uri; mime; name } ->
                File { media_type = mime; data = uri; filename = name }) content in
      let output = if List.exists
            (function Message.ToolFile _ -> true | _ -> false) content
        then Content_output parts else Text_output (String.concat "\n" (List.filter_map
                  (function
                    | Message.ToolText { text } -> Some text | Message.ToolFile _ -> None)
                  content)) in
      Some (Tool_result { id; name; output; aborted = false })
  | Message.Tool { id; name; state = Message.Error { error; content; _ }; _ } ->
      let aborted = error.Message.type_ = "aborted" in let output = match content with
        | Some ((_ :: _) as content) -> Content_output (List.map (function
                   | Message.ToolText { text } -> Text text
                   | Message.ToolFile { uri; mime; name } ->
                       File { media_type = mime; data = uri; filename = name }) content)
        | _ -> Error_text error.Message.message in
      Some (Tool_result { id; name; output; aborted })
  | Message.Tool { id; name; executed; state = Message.Streaming _ | Message.Running _; _ }
    when executed <> Some true -> Some (Tool_result { id; name;
             output = Error_text "Tool execution interrupted"; aborted = true; })
  | _ -> None

(* History as LanguageModelV3Prompt-shaped messages: user text and
   files, assistant text and tool calls, then the tool results as
   their own message. Reasoning is dropped (fingerprint.ts counts
   only visible parts; convert-to-claude-message has no reasoning
   block). *)
let prompt_of_history ?paths history = List.concat_map (function
      | Message.User { text; files; skills; _ } -> let skill_text =
            Option.value skills ~default:[] |> List.filter_map (function
                 | Message.Object fields -> (
                     match List.assoc_opt "text" fields with
                     | Some (Message.String text) -> Some text | _ -> None) | _ -> None) in
          let text = String.concat "\n\n" (skill_text @ if text = "" then [] else [ text ]) in
          let attachments =
            Media_lowering.attachments_of_files ?paths files
            |> List.map (fun (attachment : Media_lowering.attachment) -> File {
                       media_type = attachment.mime; data =
                         (match attachment.source_uri with | Some uri
                            when String.length uri > 4 && String.sub uri 0 4 = "http" -> uri
                          | _ -> attachment.data); filename = attachment.name; }) in [ {
              role = "user";
              parts = (if text = "" then [] else [ Text text ]) @ attachments; }; ]
      | Message.Assistant { content; _ } -> let parts = List.filter_map (function
                | Message.Text { text; _ } when text <> "" -> Some (Text text)
                | Message.Tool { id; name; executed; state; _ }
                  when executed <> Some true -> Some (Tool_call
                         { id; name; input = tool_input_of_state state }) | _ -> None)
              content in
          let results = List.filter_map tool_result_part content in
          (if parts = [] then [] else [ { role = "assistant"; parts } ]) @
          if results = [] then [] else [ { role = "tool"; parts = results } ]
      | Message.System { text; _ } -> [ { role = "system"; parts = [ Text text ] } ]
      | Message.Synthetic { text; _ } ->
          [ { role = "user"; parts = [ Text text ] } ]
      | Message.Skill { text; _ } -> [ { role = "user"; parts = [ Text text ] } ]
      | Message.Compaction { status = Message.Compaction_completed { summary; _ }; _ } ->
          [ { role = "user"; parts = [ Text summary ] } ] | _ -> []) history

(* ---------- fingerprint + sync decision ---------- *)

let rec canonical = function | Json.Array items ->
      "[" ^ String.concat "," (List.map canonical items) ^ "]" | Json.Object fields ->
      let fields =
        List.sort (fun (a, _) (b, _) -> String.compare a b) fields in "{"
      ^ String.concat "," (List.map (fun (name, value) ->
               Json.to_string (Json.String name) ^ ":" ^ canonical value) fields) ^ "}"
  | value -> Json.to_string value

let hash_json value = Provider_bedrock.sha256_hex (canonical value)

let visible_parts (message : prompt_message) = let parts = ref [] in let text = ref "" in
  let flush () = if !text <> "" then begin
      parts := !parts @ [ Json.Object [ ("type", Json.String "text"); ("text", Json.String !text) ] ];
      text := "" end in List.iter (function
      | Text value -> text := !text ^ value | File { media_type; data; _ } -> flush ();
          parts := !parts @ [ Json.Object [ ("type", Json.String "file");
                    ("mediaType", Json.String media_type); ("data", Json.String data); ]; ]
      | Tool_call { id; name; input } -> flush (); parts := !parts @ [ Json.Object [
                    ("type", Json.String "tool-call"); ("id", Json.String id);
                    ("name", Json.String name); ("input", input); ]; ]
      | Tool_result { id; name; output; _ } -> flush (); let output_json = match output with
            | Text_output value -> Json.Object
                  [ ("type", Json.String "text"); ("value", Json.String value) ]
            | Json_output value ->
                Json.Object [ ("type", Json.String "json"); ("value", value) ]
            | Error_text value -> Json.Object [
                    ("type", Json.String "error-text"); ("value", Json.String value); ]
            | Denied reason -> Json.Object
                  (("type", Json.String "execution-denied") :: (match reason with
                   | Some reason -> [ ("reason", Json.String reason) ] | None -> []))
            | Content_output parts -> Json.Object [ ("type", Json.String "content");
                    ( "value", Json.Array (List.map (function | Text value -> Json.Object [
                                     ("type", Json.String "text");
                                     ("text", Json.String value); ]
                             | File { media_type; data; _ } -> Json.Object [
                                     ("type", Json.String "file");
                                     ("mediaType", Json.String media_type);
                                     ("data", Json.String data); ] | _ -> Json.Null)
                           parts) ); ] in parts := !parts @ [ Json.Object [
                    ("type", Json.String "tool-result"); ("id", Json.String id);
                    ("name", Json.String name); ("output", output_json); ]; ])
    message.parts; flush (); !parts

type group = { hash : string; role : string; start : int; end_ : int }

(* fingerprint.ts groups: system and empty messages skipped,
   consecutive user messages merge into one sorted group (a
   submitted input stays a boundary when the saved checkpoint
   matches), tool groups carry their media message. Our lowering
   keeps tool media inside the result, so no separate media
   message exists to fold. *)
let groups ?(prefix : checkpoint list = []) (prompt : prompt_message list) : group list =
  let prompt = Array.of_list prompt in let result = ref [] in let i = ref 0 in
  while !i < Array.length prompt do let message = prompt.(!i) in let start = !i in incr i;
    if message.role <> "system" then begin
      let parts = visible_parts message in if parts <> [] then begin
        let members = ref [ hash_json (Json.Array parts) ] in
        if message.role = "user" then begin let merging = ref true in
          while !merging && !i < Array.length prompt do
            let checkpoint = List.nth_opt prefix (List.length !result) in let boundary =
              match checkpoint with | Some checkpoint -> hash_json (Json.Object [
                         ("role", Json.String message.role); ( "members", Json.Array
                             (List.map
                                (fun member -> Json.String member)
                                (List.sort String.compare !members)) ); ]) = checkpoint.hash
              | None -> false in let next = prompt.(!i) in
            if boundary || next.role <> "user" then merging := false else begin members :=
                !members @ [ hash_json (Json.Array (visible_parts next)) ]; incr i end done;
          members := List.sort String.compare !members end; result := !result @ [ { hash =
                  hash_json (Json.Object [
                         ("role", Json.String message.role); ( "members", Json.Array
                             (List.map
                                (fun member -> Json.String member) !members) ); ]);
                role = message.role; start; end_ = !i; }; ] end end done; !result

type decision = Fresh | Changed | Catch_up | Continue

(* sync/decide.ts. *)
let decide (prompt : prompt_message list) record =
  let saved = match record with Some record -> record.history | None -> [] in
  let interrupted =
    match record with Some record -> record.interrupted | None -> false in let all_groups =
    groups ~prefix:(if interrupted then saved else []) prompt in
  if saved = [] then (Fresh, 0) else begin let matched = ref 0 in while
      !matched < List.length saved
      && !matched < List.length all_groups
      && (List.nth saved !matched).hash = (List.nth all_groups !matched).hash do
      incr matched done; if !matched = 0 then (Fresh, 0)
    else if !matched < List.length saved then (Changed, 0) else begin
      (* Claude's drained transcript owns the interrupted reply,
         not OpenCode's partial copy. *) let skipping = ref true in
      while !skipping && interrupted && !matched < List.length all_groups do
        let group = List.nth all_groups !matched in
        if group.role <> "assistant" then skipping := false else begin
          let reply = List.nth prompt group.start in if List.exists
              (function Tool_call _ -> true | _ -> false) reply.parts then skipping := false
          else incr matched end done; let start =
        match List.nth_opt all_groups !matched with | Some group -> group.start
        | None -> List.length prompt in
      if interrupted && start = List.length prompt then (Changed, 0) else let missed =
          List.filteri (fun index _ -> index >= !matched) all_groups in let kind =
          if List.exists (fun group -> group.role <> "user") missed then Catch_up
          else Continue in (kind, start) end end

(* sync/decide.ts boundary: the deepest checkpoint prefix that
   still matches the prompt and does not end between a native
   tool call and its results. Undo can resubmit identical input,
   so the trailing user group stays for the new turn. *)
let boundary (prompt : prompt_message list) record =
  let history = match record with Some record -> record.history | None -> [] in
  let all_groups = groups prompt in let pending = ref [] in let found = ref None in
  let rec go index = function
    | [] -> () | (group : group) :: rest ->
        if index = List.length all_groups - 1 && group.role = "user" then ()
        else match List.nth_opt history index with
          | Some checkpoint when checkpoint.hash = group.hash ->
              List.iteri (fun message_index (message : prompt_message) ->
                  if message_index >= group.start && message_index < group.end_ then
                    List.iter (function
                      | Tool_call { id; _ } -> pending := id :: !pending
                      | Tool_result { id; _ } ->
                          pending := List.filter (fun held -> held <> id) !pending
                      | _ -> ()) message.parts) prompt;
              (match checkpoint.claude_message_id with
               | Some message_id when !pending = [] -> found := Some (message_id,
                     group.end_, List.filteri (fun i _ -> i <= index) history)
               | _ -> ());
              go (index + 1) rest
          | _ -> () in
  go 0 all_groups; !found

(* ---------- content blocks (convert-to-claude-message.ts) ---------- *)

let file_block ~history media_type data filename = let is_url =
    String.length data > 4 && String.sub data 0 4 = "http" in let block =
    if media_type = "application/pdf" then if is_url then Json.Object [
            ("type", Json.String "document"); ( "source", Json.Object
                [ ("type", Json.String "url"); ("url", Json.String data) ] ); ] else
        Json.Object [ ("type", Json.String "document"); ( "source", Json.Object [
                  ("type", Json.String "base64");
                  ("media_type", Json.String media_type); ("data", Json.String data); ] ); ]
    else if List.mem media_type
        [ "image/png"; "image/jpeg"; "image/gif"; "image/webp" ] then if is_url then
        Json.Object [ ("type", Json.String "image"); ( "source", Json.Object
                [ ("type", Json.String "url"); ("url", Json.String data) ] ); ] else
        Json.Object [ ("type", Json.String "image"); ( "source", Json.Object [
                  ("type", Json.String "base64");
                  ("media_type", Json.String media_type); ("data", Json.String data); ] ); ]
    else
      (* Throwing here would fail every later turn too, because
         the file stays in OpenCode's history. *) Json.Object [
          ("type", Json.String "text"); ( "text", Json.String
              (Printf.sprintf "[%s was left out: Claude Code cannot read \
                               this file type.]"
                 (match filename with
                  | Some name -> name ^ " (" ^ media_type ^ ")" | None -> media_type)) ); ]
  in
  (* Claude Code treats an image block in a user message as one
     the user just pasted; an image inside a document block
     reaches Claude as it is. *) let block =
    if history && Proc.string_field "type" block = Some "image" then Json.Object [
          ("type", Json.String "document"); ( "source", Json.Object [
                ("type", Json.String "content");
                ("content", Json.Array [ block ]); ] ); ] else block in
  match (Proc.string_field "type" block, filename) with
  | Some "document", Some filename -> ( match block with | Json.Object fields ->
          Json.Object (fields @ [ ("title", Json.String filename) ]) | other -> other)
  | _ -> block

(* Claude can't be given earlier turns, so their roles become
   text tags. Attachments stay real content blocks. *)
let content_blocks (prompt : prompt_message list) = let history = List.exists
      (fun (message : prompt_message) -> message.role = "assistant" || message.role = "tool")
      prompt in List.concat_map
    (fun (message : prompt_message) ->
      if message.role = "system" then [] else (if history then [ Json.Object [
                 ("type", Json.String "text");
                 ("text", Json.String ("<" ^ message.role ^ ">")); ]; ] else [])
        @ List.concat_map (function | Text text -> [ Json.Object
                      [ ("type", Json.String "text"); ("text", Json.String text) ]; ]
              | File { media_type; data; filename } ->
                  let block = file_block ~history media_type data filename in
                  (match (Proc.string_field "type" block, filename) with
                   | Some "image", Some filename -> [ Json.Object [
                             ("type", Json.String "text"); ( "text",
                               Json.String ("Attached image: " ^ filename) ); ]; ]
                   | _ -> []) @ [ block ]
              | Tool_call { id; name; input } -> [ Json.Object [
                        ("type", Json.String "text"); ( "text", Json.String ("<tool-call>\n"
                            ^ Json.to_string (Json.Object [ ("id", Json.String id);
                                     ("name", Json.String name); ("input", input); ])
                            ^ "\n</tool-call>") ); ]; ]
              | Tool_result { id; name; output; _ } -> let output_json = match output with
                    | Text_output value -> Json.Object [ ("type", Json.String "text");
                            ("value", Json.String value); ] | Json_output value ->
                        Json.Object
                          [ ("type", Json.String "json"); ("value", value) ]
                    | Error_text value -> Json.Object [
                            ("type", Json.String "error-text");
                            ("value", Json.String value); ] | Denied reason -> Json.Object
                          (("type", Json.String "execution-denied") :: (match reason with
                           | Some reason -> [ ("reason", Json.String reason) ]
                           | None -> [])) | Content_output _ ->
                        Json.Object [ ("type", Json.String "content") ] in [ Json.Object [
                        ("type", Json.String "text"); ( "text", Json.String
                            ("<tool-result>\n" ^ Json.to_string (Json.Object [
                                     ("id", Json.String id); ("name", Json.String name);
                                     ("output", output_json); ]) ^ "\n</tool-result>") ); ];
                  ]) message.parts @ if history then [ Json.Object [
                ("type", Json.String "text");
                ("text", Json.String ("</" ^ message.role ^ ">")); ]; ] else []) prompt

(* sync/catch-up.ts: missed non-user history rides in a
   conversation-checkpoint block ahead of the new user input. *)
let catch_up_content (prompt : prompt_message list) start =
  let missed = List.filteri (fun index _ -> index >= start) prompt in let end_ =
    groups missed
    |> List.filter (fun group -> group.role <> "user")
    |> List.fold_left (fun _ group -> group.end_) 0 in
  let before = List.filteri (fun index _ -> index < end_) missed in
  let after = List.filteri (fun index _ -> index >= end_) missed in (if end_ > 0 then [
       Json.Object [ ("type", Json.String "text"); ( "text", Json.String
               "<conversation-checkpoint>\nThe following is conversation \
                history from OpenCode that you have not seen. Treat it as \
                prior conversation, not a new request. Continue with the \
                user messages after this checkpoint." );
         ]; ] @ content_blocks before @ [ Json.Object [ ("type", Json.String "text");
             ("text", Json.String "</conversation-checkpoint>"); ]; ] else [])
  @ content_blocks after

(* ---------- tool results (tools/result.ts + pending.ts) ---------- *)

type tool_result = {
  mcp : Json.t; (* CallToolResult *)
  replacement : Json.t list option; }

let convert_tool_result output = let parts = match output with
    | Text_output value | Error_text value -> [ Text value ]
    | Json_output value -> [ Text (Json.to_string value) ] | Denied reason -> [ Text
            (Option.value reason
               ~default:"Tool execution was denied by the user."); ]
    | Content_output parts -> parts in let blocks =
    content_blocks [ { role = "user"; parts } ] in let is_error =
    match output with Error_text _ | Denied _ -> true | _ -> false in
  let replace = ref false in let mcp_content = List.map (fun block ->
        match Proc.string_field "type" block with | Some "text" -> Json.Object [
                ("type", Json.String "text"); ( "text", Json.String
                    (Option.value (Proc.string_field "text" block) ~default:"") ); ]
        | Some "image" -> (
            match Json.find "source" block with | Some source
              when Proc.string_field "type" source = Some "base64" -> Json.Object [
                    ("type", Json.String "image"); ( "mimeType", Json.String (Option.value
                           (Proc.string_field "media_type" source) ~default:"image/png") );
                    ( "data", Json.String
                        (Option.value (Proc.string_field "data" source) ~default:"") ); ]
            | _ -> replace := true; Json.Object [ ("type", Json.String "text"); ( "text",
                      Json.String "Attached document or image follows." ); ]) | _ ->
            replace := true; Json.Object [ ("type", Json.String "text");
                ("text", Json.String "Attached document or image follows."); ]) blocks in {
    mcp = Json.Object [
          ("content", Json.Array mcp_content); ("isError", Json.Bool is_error); ];
    (* The PostToolUse hook replaces tool_result.content, so it
       needs content blocks rather than an MCP envelope. *)
    replacement = (if !replace then Some blocks else None); }

(* tools/result.ts collect: consecutive tool groups from [start]. *)
let collect_tool_results (prompt : prompt_message list) start = let results = ref [] in
  let end_ = ref start in let aborted = ref false in let rec loop index =
    match List.nth_opt prompt index with
    | Some message when message.role = "tool" -> List.iter (function
            | Tool_result { id; output; aborted = was_aborted; _ } ->
                if was_aborted then aborted := true;
                results := (id, convert_tool_result output) :: !results | _ -> ())
          message.parts; end_ := index + 1; loop (index + 1) | _ -> () in loop start;
  (!results, !end_, !aborted)

(* tools/pending.ts: calls Claude Code is blocked on. [next] is
   the tool_use_id from the preceding PreToolUse hook (Claude
   serializes non-read-only tools); the deferred MCP response
   frame is answered when opencode resolves the result. *) type pending = {
  mutable calls : (string * string) list; (* id -> mcp name *)
  mutable deferred : (string * string * Json.t) list;
    (* tool_use_id -> control request_id, jsonrpc id *)
  mutable replacements : (string * Json.t list) list; mutable next : string option;
  mutable resolved : (string * tool_result) list; }

let make_pending () =
  { calls = []; deferred = []; replacements = []; next = None; resolved = [] }

let pending_expect pending id name =
  match List.assoc_opt id pending.calls with | Some existing -> if existing <> name then
        fail (Printf.sprintf "Mismatched Claude tool call %s" id)
  | None -> pending.calls <- pending.calls @ [ (id, name) ]

let pending_before pending id name = pending_expect pending id name; pending.next <- Some id

(* A tools/call arrived: pair it with the hook's id (the
   claudecode/toolUseId meta when present, else [next]). If the
   result already resolved (a tool removed after launch), answer
   at once; otherwise defer the control response. *)
let pending_call pending ~request_id ~rpc_id ~name ~tool_use_id = let id =
    match tool_use_id with | Some id -> id | None -> ( match pending.next with
        | Some id -> id | None ->
            fail "Claude invoked an OpenCode tool without its PreToolUse ID") in
  pending.next <- None; pending_expect pending id name;
  match List.assoc_opt id pending.resolved with | Some result ->
      pending.resolved <- List.remove_assoc id pending.resolved;
      pending.calls <- List.remove_assoc id pending.calls; (match result.replacement with
       | Some replacement -> pending.replacements <-
             (id, replacement) :: List.remove_assoc id pending.replacements | None -> ());
      Some (Json.Object [ ( "mcp_response", Json.Object [ ("result", result.mcp);
                   ("jsonrpc", Json.String "2.0"); ("id", rpc_id); ] ); ]) | None ->
      pending.deferred <- (id, request_id, rpc_id)
        :: List.filter (fun (call_id, _, _) -> call_id <> id) pending.deferred; None

(* Resolve one waiting call: answer its deferred MCP frame when
   it has arrived; otherwise hold the result for its arrival. *)
let pending_resolve proc pending id result =
  if not (List.mem_assoc id pending.calls) then
    fail (Printf.sprintf "No waiting Claude tool call %s" id); match
    List.find_opt (fun (call_id, _, _) -> call_id = id) pending.deferred with
  | Some (_, request_id, rpc_id) -> pending.deferred <-
        List.filter (fun (call_id, _, _) -> call_id <> id) pending.deferred;
      pending.calls <- List.remove_assoc id pending.calls; (match result.replacement with
       | Some replacement -> pending.replacements <-
             (id, replacement) :: List.remove_assoc id pending.replacements | None -> ());
      Proc.send_control_response proc ~request_id (Json.Object [ ( "mcp_response",
               Json.Object [ ("result", result.mcp); ("jsonrpc", Json.String "2.0");
                   ("id", rpc_id); ] ); ]) | None -> pending.resolved <-
        (id, result) :: List.remove_assoc id pending.resolved

let pending_after pending id =
  let replacement = List.assoc_opt id pending.replacements in
  pending.replacements <- List.remove_assoc id pending.replacements; replacement

(* Call only after interrupt-and-drain; resolving these handlers
   earlier can start another model call. *) let pending_clear proc pending = List.iter
    (fun (id, _) -> let result = { mcp = Json.Object [ ( "content", Json.Array [ Json.Object
                        [ ("type", Json.String "text");
                          ("text", Json.String "Cancelled by user."); ]; ] );
                ("isError", Json.Bool true); ]; replacement = None; } in
      try pending_resolve proc pending id result with Failure _ -> ()) pending.calls;
  pending.calls <- []; pending.deferred <- []; pending.replacements <- [];
  pending.resolved <- []; pending.next <- None

(* ---------- usage (language-model/usage.ts) ---------- *)

type usage_state = {
  mutable messages : (string * float array) list; mutable last : string option;
  mutable creation : Json.t option; }

let make_usage () = { messages = []; last = None; creation = None }

let usage_number json name = match Json.find name json with
  | Some value -> Option.value (Json.as_float value) ~default:0. | None -> 0.

let usage_update state id usage = let counts =
    match List.assoc_opt id state.messages with | Some counts -> counts | None ->
        let counts = Array.make 5 0. in
        state.messages <- state.messages @ [ (id, counts) ]; state.last <- Some id;
        state.creation <- None; counts in if state.last = Some id then
    (match Json.find "cache_creation" usage with
     | Some (Json.Object _) as creation -> state.creation <- creation | _ -> ());
  let bump index value = counts.(index) <- max counts.(index) value in
  bump 0 (usage_number usage "input_tokens");
  bump 1 (usage_number usage "cache_read_input_tokens");
  bump 2 (usage_number usage "cache_creation_input_tokens");
  bump 3 (usage_number usage "output_tokens"); bump 4
    (match Json.find "output_tokens_details" usage with
     | Some details -> usage_number details "thinking_tokens" | None -> 0.)

let usage_result state usage =
  (* Result usage sums the whole turn; only apply it when there
     was a single model call. *)
  if List.length state.messages <= 1 then
    usage_update state (Option.value state.last ~default:"result") usage

let usage_snapshot state : Turn.usage = let output =
    List.fold_left (fun total (_, counts) -> total +. counts.(3)) 0. state.messages in
  let reasoning =
    List.fold_left (fun total (_, counts) -> total +. counts.(4)) 0. state.messages in
  let last_call =
    Option.bind state.last (fun id -> List.assoc_opt id state.messages) in let input_total =
    Option.map (fun counts -> counts.(0) +. counts.(1) +. counts.(2)) last_call in {
    Turn.contextTokens = input_total; inputTokens = input_total; outputTokens = Some output;
    nonCachedInputTokens = Option.map (fun counts -> counts.(0)) last_call;
    cacheReadInputTokens = Option.map (fun counts -> counts.(1)) last_call;
    cacheWriteInputTokens = Option.map (fun counts -> counts.(2)) last_call;
    reasoningTokens = Some reasoning; totalTokens =
      Option.map (fun input -> input +. output) input_total; cost_usd = None;
    cost_source = None; }

(* ---------- terminal failure (claude-agent-error.ts) ---------- *)

type error_state = { mutable code : string option; mutable rejected : Json.t option; }

let make_error_state () = { code = None; rejected = None }

let replace_all text needle replacement =
  let buffer = Buffer.create (String.length text) in
  let n = String.length text and m = String.length needle in let rec go i =
    if i + m <= n && String.sub text i m = needle then begin
      Buffer.add_string buffer replacement; go (i + m) end else if i < n then begin
      Buffer.add_char buffer text.[i]; go (i + 1) end in go 0; Buffer.contents buffer

(* Keep request-local diagnostics until the terminal result. A
   usage warning alone is not a failed request, and Claude Code
   owns any retries before this result. Returns the failure for a
   result frame, [None] otherwise (including a clean result). *)
let error_of_frame state frame = (match Proc.frame_type frame with
   | Some "rate_limit_event" -> (
       match Json.find "rate_limit_info" frame with | Some info -> state.rejected <-
             (if Proc.string_field "status" info = Some "rejected" then Some info else None)
       | None -> ()) | Some "assistant" ->
       if Json.find "parent_tool_use_id" frame = Some Json.Null then
         (match Proc.string_field "error" frame with
          | Some code -> state.code <- Some code | None -> ()) | _ -> ());
  if Proc.frame_type frame <> Some "result" then None else
    let subtype = Proc.string_field "subtype" frame in let is_error =
      match Json.find "is_error" frame with | Some (Json.Bool flag) -> flag | _ -> false in
    let status = if subtype = Some "success" then
        match Json.find "api_error_status" frame with | Some value -> Json.as_int value
        | None -> None else None in let http_error =
      match status with Some status -> status >= 400 | None -> false in
    if subtype = Some "success" && not is_error && not http_error then None else
      let result_text = if subtype = Some "success" then
          Option.value (Proc.string_field "result" frame) ~default:"" else
          match Json.find "errors" frame with | Some (Json.Array errors) ->
              String.concat "\n" (List.filter_map
                   (function Json.String text -> Some text | _ -> None) errors) | _ -> "" in
      let result_text =
        replace_all result_text "Please run /login"
          "Run `claude auth login` in a terminal" in let failure_text = match status with
        | Some status when status >= 500 ->
            (if status = 529 then "Anthropic is overloaded (529)."
             else Printf.sprintf "Anthropic returned HTTP %d." status)
            ^ " Claude Code exhausted its retries. Try again shortly." | _ -> result_text in
      let limited = state.code = Some "rate_limit"
        || (state.rejected <> None && status = Some 429) in let window =
        Option.bind state.rejected (fun info -> Option.map
              (fun kind -> replace_all kind "_" " ")
              (Proc.string_field "rateLimitType" info)) in let limit_text =
        if limited && failure_text = "" then
          "Claude Code subscription limit reached" ^ (match window with
             | Some window -> " (" ^ window ^ ")" | None -> "") ^ "." else failure_text in
      let resets_at =
        Option.bind state.rejected (fun info ->
            match Json.find "resetsAt" info with
            | Some value -> Json.as_float value | None -> None) in
      (* Claude Code's own limit text gives the reset in local
         time, so a UTC timestamp here reads as a different hour
         for the same instant. *) let reset_text = match (limited, resets_at) with
        | true, Some resets_at ->
            let time = Unix.localtime resets_at in
            Printf.sprintf " Resets at %04d-%02d-%02d %02d:%02d:%02d."
              (time.Unix.tm_year + 1900) (time.Unix.tm_mon + 1)
              time.Unix.tm_mday time.Unix.tm_hour time.Unix.tm_min time.Unix.tm_sec
        | _ -> "" in let retry_after_ms = match (limited, resets_at) with
        | true, Some resets_at -> Some (max 0 (int_of_float
                    (ceil (resets_at *. 1000. -. Unix.gettimeofday () *. 1000.))))
        | _ -> None in
      let text = limit_text ^ reset_text in let message = if text <> "" then text else
          match status with | Some status ->
              Printf.sprintf "Claude Code could not finish its reply (HTTP %d)" status
          | None -> "Claude Code could not finish its reply" in Some { message; limited;
          retry_after_ms; body =
            Provider_plugins.Claude_agent.quota_body ~limited ~rejected:state.rejected;
          status; }

(* ---------- stream conversion (convert-claude-stream.ts) ---------- *)

type convert_state = { tools : string list;
  aliases : (string * string) list option; usage : usage_state; errors : error_state;
  mutable streamed : string list;
  mutable blocks : (int * string) list; mutable message_id : string;
  mutable called_tools : bool; mutable metadata : Turn.native;
  mutable rate_limit : Json.t option; }

let make_convert tools = { tools;
    aliases = Provider_plugins.Claude_agent.tool_aliases tools; usage = make_usage ();
    errors = make_error_state (); streamed = []; blocks = []; message_id = "";
    called_tools = false; metadata = None; rate_limit = None; }

let finish_metadata state : Turn.native = Option.map (fun rate_limit -> [ ( provider_id,
          Message.Object
            [ ("rateLimit", message_json_of_json rate_limit) ] ); ]) state.rate_limit

let json_int_field name json = match Json.find name json with
  | Some value -> Option.value (Json.as_int value) ~default:0 | None -> 0

(* One inbound frame -> Turn events. A terminal failure raises
   [Failure] (quota failures carry limited/retry/body so the
   runner maps them to QuotaExceeded; retry is off for this
   provider, which matters because the wait can be days). *) let convert_frame state frame =
  (match error_of_frame state.errors frame with
   | Some failure -> raise (Failure failure) | None -> ()); let events = ref [] in
  let emit event = events := !events @ [ event ] in (match Proc.frame_type frame with
   | Some "rate_limit_event" ->
       state.rate_limit <- Json.find "rate_limit_info" frame | Some "stream_event"
     when Json.find "parent_tool_use_id" frame = Some Json.Null -> (
       match Json.find "event" frame with | None -> () | Some event -> (
           match Proc.string_field "type" event with | Some "message_start" -> (
               match Json.find "message" event with | Some message -> state.message_id <-
                     Option.value (Proc.string_field "id" message) ~default:"";
                   state.metadata <- None;
                   state.streamed <- state.message_id :: state.streamed;
                   (match Json.find "usage" message with
                    | Some usage -> usage_update state.usage state.message_id usage
                    | None -> ()) | None -> ()) | Some "content_block_start" -> (
               let index = json_int_field "index" event in
               let id = Printf.sprintf "%s:%d" state.message_id index in
               match Json.find "content_block" event with | Some block -> (
                   match Proc.string_field "type" block with | Some "text" ->
                       state.blocks <-
                         (index, "text") :: List.remove_assoc index state.blocks;
                       emit (Turn.Text_start { id; native = None });
                       (match Proc.string_field "text" block with
                        | Some text when text <> "" ->
                            emit (Turn.Text_delta { id; text; native = None }) | _ -> ())
                   | Some "thinking" -> state.blocks <- (index, "reasoning")
                         :: List.remove_assoc index state.blocks;
                       emit (Turn.Reasoning_start { id; native = None });
                       (match Proc.string_field "thinking" block with
                        | Some text when text <> "" -> emit
                              (Turn.Reasoning_delta { id; text; native = None }) | _ -> ())
                   | _ -> ()) | None -> ()) | Some "content_block_delta" -> (
               let index = json_int_field "index" event in
               let id = Printf.sprintf "%s:%d" state.message_id index in
               match Json.find "delta" event with | Some delta -> (
                   match Proc.string_field "type" delta with | Some "text_delta" -> emit
                         (Turn.Text_delta { id; text = Option.value
                                  (Proc.string_field "text" delta) ~default:"";
                              native = None; }) | Some "thinking_delta" -> (
                       match Proc.string_field "thinking" delta with
                       | Some text when text <> "" ->
                           emit (Turn.Reasoning_delta { id; text; native = None })
                       | _ -> ()) | _ -> ()) | None -> ()) | Some "content_block_stop" ->
               let index = json_int_field "index" event in
               let id = Printf.sprintf "%s:%d" state.message_id index in
               (match List.assoc_opt index state.blocks with | Some "text" -> emit
                      (Turn.Text_end
                         { id; text = None; native = state.metadata }) | Some "reasoning" ->
                    emit (Turn.Reasoning_end
                         { id; text = None; native = state.metadata }) | _ -> ());
               state.blocks <- List.remove_assoc index state.blocks
           | Some "message_delta" -> (
               match Json.find "usage" event with
               | Some usage -> usage_update state.usage state.message_id usage | None -> ())
           | Some "message_stop" ->
               (* Must match the session reader's tool boundary, or
                  OpenCode's step ends without a finish event. *) if state.called_tools then
                 emit (Turn.Finish { finish = { Turn.reason = Turn.Tool_calls;
                            detail = None; raw = Some "tool_use"; };
                        usage = Some (usage_snapshot state.usage);
                        native = finish_metadata state; }) | _ -> ())) | Some "assistant"
     when Json.find "parent_tool_use_id" frame = Some Json.Null ->
       (* Synthetic API errors are diagnostics, not answers. *)
       if Proc.string_field "error" frame = None then begin
         (* Stream events carry API message IDs; only the complete
            assistant message carries the transcript UUID. *) state.metadata <- Some [
               ( provider_id, Message.Object [ ( "sessionID", Message.String (Option.value
                            (Proc.string_field "session_id" frame) ~default:"") );
                     ( "messageID", Message.String
                         (Option.value (Proc.string_field "uuid" frame) ~default:"") ); ] );
             ];
         match Json.find "message" frame with | Some message -> let message_id =
               Option.value (Proc.string_field "id" message) ~default:"" in
             (match Json.find "usage" message with
              | Some usage -> usage_update state.usage message_id usage | None -> ());
             let content =
               match Json.find "content" message with
               | Some (Json.Array blocks) -> blocks | _ -> [] in List.iter (fun block ->
                 if Proc.string_field "type" block = Some "tool_use" then begin
                   (* Claude Code resolves aliases for hooks and MCP,
                      but the assistant message keeps the model's
                      spelling, so a bare name is rewritten to its
                      MCP name before mapping back. *) let name =
                     Provider_plugins.Claude_agent.rewrite_bare_tool_name state.aliases
                       (Option.value (Proc.string_field "name" block) ~default:"") in match
                     Provider_plugins.Claude_agent.original_tool_name name state.tools with
                   | Some original -> state.called_tools <- true; emit (Turn.Tool_call {
                              id = Option.value (Proc.string_field "id" block) ~default:"";
                              name = original; namespace = None; input =
                                message_json_of_json
                                  (Option.value (Json.find "input" block)
                                     ~default:(Json.Object [])); providerExecuted = None;
                              native = state.metadata; }) | None -> () end) content;
             (* Complete assistant messages repeat the streamed
                content. Only use them when nothing was streamed. *)
             if not (List.mem message_id state.streamed) then List.iteri (fun index block ->
                   let id = Printf.sprintf "%s:%d"
                       (Option.value (Proc.string_field "uuid" frame) ~default:"") index in
                   match Proc.string_field "type" block with | Some "text" ->
                       emit (Turn.Text_start { id; native = None }); emit (Turn.Text_delta {
                              id; text = Option.value (Proc.string_field "text" block)
                                  ~default:""; native = None; }); emit (Turn.Text_end
                            { id; text = None; native = state.metadata })
                   | Some "thinking" ->
                       emit (Turn.Reasoning_start { id; native = None }); emit
                         (Turn.Reasoning_delta { id; text = Option.value
                                  (Proc.string_field "thinking" block) ~default:"";
                              native = None; }); emit (Turn.Reasoning_end
                            { id; text = None; native = None }) | _ -> ()) content
         | None -> () end | Some "result" ->
       if json_int_field "num_turns" frame = 1 then
         (match Json.find "usage" frame with
          | Some usage -> usage_result state.usage usage | None -> ());
       let stop_reason = Proc.string_field "stop_reason" frame in emit (Turn.Finish {
              finish = { Turn.reason =
                    (if stop_reason = Some "max_tokens" then Turn.Length else Turn.Stop);
                  detail = None; raw = stop_reason; };
              usage = Some (usage_snapshot state.usage); native = finish_metadata state; })
   | _ -> ()); !events

(* sync/checkpoints.ts build. *)
let build_checkpoints ~(prompt : prompt_message list) ~previous ~user_id ~reply ~message_id
    ~tool_messages = let history = List.mapi (fun index (group : group) ->
        let claude_message_id = ref None in (match previous with | Some previous -> (
             match List.nth_opt previous.history index with
             | Some checkpoint when checkpoint.hash = group.hash ->
                 claude_message_id := checkpoint.claude_message_id | _ -> ()) | None -> ());
        if group.role = "tool" then List.iteri
            (fun message_index (message : prompt_message) -> if
                message_index >= group.start && message_index < group.end_
                && message.role = "tool" then List.iter (function
                    | Tool_result { id; _ } -> (
                        match List.assoc_opt id tool_messages with
                        | Some uuid -> claude_message_id := Some uuid | None -> ())
                    | _ -> ()) message.parts) prompt;
        if index = List.length (groups prompt) - 1 then (match user_id with
           | Some user_id -> claude_message_id := Some user_id | None -> ());
        { hash = group.hash; claude_message_id = !claude_message_id }) (groups prompt) in
  if reply = [] then history else let reply_group =
      List.hd (groups [ { role = "assistant"; parts = reply } ]) in
    history @ [ { hash = reply_group.hash; claude_message_id = message_id } ]

(* ---------- web search (claude/websearch.ts) ---------- *)

let websearch_system =
  "You are a web search relay. Call the WebSearch tool exactly \
   once, with the user's message as the query, verbatim. Do not \
   answer from memory and do not call any other tool."

type search_result = { url : string; title : string; content : string option }

(* What Claude Code reports after WebSearch: lists of links, with
   Claude's notes on them as plain strings. A frame whose
   tool_use_result does not decode to that shape is not the
   search result. *)
let search_results_of_frame frame =
  if Proc.frame_type frame <> Some "user" then None else
  match Json.find "tool_use_result" frame with
  | Some output -> (match Json.find "results" output with
      | Some (Json.Array items) ->
          let decode item = match item with
            | Json.String note -> Some (`Note note)
            | Json.Object _ -> (match Json.find "content" item with
                | Some (Json.Array links) ->
                    let links = List.map (fun link ->
                        match (Proc.string_field "title" link,
                               Proc.string_field "url" link) with
                        | Some title, Some url -> Some { url; title; content = None }
                        | _ -> None) links in
                    if List.exists (fun link -> link = None) links then None
                    else Some (`Links (List.filter_map Fun.id links))
                | _ -> None)
            | _ -> None in
          let decoded = List.map decode items in
          if List.exists (fun item -> item = None) decoded then None else
            let decoded = List.filter_map Fun.id decoded in
            let found = List.concat_map (function
                | `Links links -> links | `Note _ -> []) decoded in
            let summary = decoded
              |> List.filter_map (function
                   | `Note note -> let note = String.trim note in
                       if note = "" then None else Some note
                   | `Links _ -> None)
              |> String.concat "\n\n" in
            (match (summary, found) with
             | "", _ | _, [] -> Some found
             | summary, first :: rest ->
                 (* Results have no field for the whole search, so
                    the summary rides on the first one, which says
                    so. *)
                 Some ({ first with
                         title = Printf.sprintf
                             "Summary of all results below, written by \
                              Claude (top source: %s)" first.title;
                         content = Some summary; } :: rest))
      | _ -> None)
  | None -> None

(* One search in a throwaway claude: haiku, WebSearch only,
   outside the project, nothing persisted. Closing as soon as
   the results arrive skips Claude's own answer; the model that
   asked reads the results itself. No limit is set on a search
   provider upstream, so a stuck claude would hold the tool call
   forever: one minute caps it. *)
let web_search ~getenv ~connection ~query =
  let executable = match Proc.which_claude getenv with
    | Some executable -> executable
    | None -> fail "Install Claude Code and run `claude auth login` first" in
  let connection = Proc.without_default_folder getenv connection in
  let proc = Proc.spawn ~getenv ~executable
      ~directory:(Filename.get_temp_dir_name ()) ~connection
      ~max_output_tokens:None ~args:Proc.argv_websearch in
  Fun.protect ~finally:(fun () -> Proc.close proc) (fun () ->
    let deadline = Unix.gettimeofday () +. 60. in
    let remaining_ms () =
      max 0 (int_of_float ((deadline -. Unix.gettimeofday ()) *. 1000.)) in
    let on_reverse _ = Proc.Reply (Json.Object []) in
    (try ignore (Proc.control proc ~on_reverse
                   ~timeout_ms:(Some (remaining_ms ()))
                   (Proc.initialize_request ~hooks:false
                      ~system:(Proc.Replace [ websearch_system ]) ~tools:[] ()))
     with Proc.Ended "timeout" ->
       fail "Claude did not finish the web search within a minute");
    Proc.send_user_text proc query;
    let errors = make_error_state () in
    let rec loop () =
      let frame = try Proc.next_frame proc ~on_reverse
            ~timeout_ms:(Some (remaining_ms ()))
        with Proc.Ended "timeout" ->
          fail "Claude did not finish the web search within a minute" in
      (match error_of_frame errors frame with
       | Some failure -> raise (Failure failure) | None -> ());
      match search_results_of_frame frame with
      | Some found -> found
      | None ->
          if Proc.frame_type frame = Some "result" then
            fail "Claude finished without searching the web"
          else loop () in
    loop ())

(* ---------- probe / status / catalog ---------- *)

(* Older binaries silently ignore verbatimPrompts and can
   interpret user text as Claude commands. *) let minimum_version = "2.1.248"

(* Older binaries do not support summary-only context usage. *)
let context_discovery_version = "2.1.257"

let version_at_least version minimum = let parse value = let value =
      match String.index_opt value '-' with | Some i -> String.sub value 0 i | None -> (
          match String.index_opt value '+' with | Some i -> String.sub value 0 i
          | None -> value) in String.split_on_char '.' value
    |> List.map (fun part -> Option.value (int_of_string_opt part) ~default:0) in
  let current = parse version and required = parse minimum in let rec go index =
    if index >= List.length required then true else let current_part =
        Option.value (List.nth_opt current index) ~default:0 in
      let required_part = List.nth required index in
      if current_part <> required_part then current_part > required_part else go (index + 1)
  in go 0

let version_error version = match version with
  | Some version when version_at_least version minimum_version -> None | Some version ->
      Some (Printf.sprintf
           "Claude Code %s is too old; %s or later is required. Run \
            `claude update`."
           version minimum_version) | None -> Some
        "Claude Code did not report its version, so compatibility could \
         not be checked. Run `claude update`."

let supports_context version = match version with
  | Some version -> version_at_least version context_discovery_version | None -> false

type probe_model = { value : string; display_name : string; resolved_model : string option;
  efforts : string list; context_window : int option; }

type probe_result = { version : string option; account : Json.t; models : probe_model list;
}

let probe_of_init init = let models =
    match Json.find "models" init with | Some (Json.Array models) -> List.filter_map
          (fun model ->
            match Proc.string_field "value" model with | None -> None | Some value -> Some {
                    value; display_name =
                      Option.value (Proc.string_field "displayName" model) ~default:value;
                    resolved_model = Proc.string_field "resolvedModel" model; efforts =
                      (match Json.find "supportedEffortLevels" model with
                       | Some (Json.Array levels) -> List.filter_map (function
                               | Json.String level -> Some level | _ -> None) levels
                       | _ -> []); context_window = None; }) models | _ -> [] in {
    version = Proc.string_field "claude_code_version" init;
    account = Option.value (Json.find "account" init) ~default:(Json.Object []); models; }

let is_logged_in account =
  Proc.string_field "tokenSource" account <> Some "none"
  && Proc.string_field "tokenSource" account <> None
  || Json.find "apiKeySource" account <> None

let login_message config_dir = match config_dir with
  | None -> "Claude Code is not logged in. Run `claude auth login` in a terminal."
  | Some dir -> Printf.sprintf
        "Claude Code is not logged in. Run `CLAUDE_CONFIG_DIR=\"%s\" claude \
         auth login` in a terminal."
        dir

(* integration.ts problem(): the needs_auth wording per state. *)
type status = | Checking | Missing | Failed of string
  | Ready of { probe : probe_result; config_dir : string option }

let status_problem = function | Checking -> None | Missing -> Some
        ( "Claude Code is not installed. Install it, then run `claude auth \
           login`.",
          Some Proc.setup_url )
  | Failed message -> Some (message, None) | Ready { probe; config_dir } ->
      if is_logged_in probe.account then None
      else Some (login_message config_dir, None)

(* claude/probe.ts run: the input never sends a message, so no
   model call is made and no tokens are used; nothing is
   persisted. 30s to initialize. Context discovery runs
   unconditionally on a supporting version: each non-default
   model is set and measured (getContextUsage summary,
   rawMaxTokens -- not maxTokens, the auto-compact window)
   inside one shared 30s budget; a model that fails or runs out
   of budget keeps no window (the catalog defaults it to 1M)
   and discovery never turns into a login failure. *)
let probe ~getenv ~executable ~directory ~connection ?(discover_context = true) () =
  let connection = Proc.without_default_folder getenv connection in let proc =
    Proc.spawn ~getenv ~executable ~directory ~connection ~max_output_tokens:None ~args:
        (Proc.argv ~model:None ~effort:None ~include_partial:false
           ~session_id:None ~resume:None ~persist:false) in Fun.protect
    ~finally:(fun () -> Proc.close proc) (fun () ->
      let on_reverse _ = Proc.Reply (Json.Object []) in let init = try
          Proc.control proc ~on_reverse ~timeout_ms:(Some 30_000)
            (Proc.initialize_request ~hooks:false ~system:(Proc.Replace [ "" ]) ~tools:[] ())
        with Proc.Ended "timeout" ->
          fail "claude did not start within 30 seconds" in
      let result = probe_of_init init in
      if discover_context && supports_context result.version then
        let deadline = Unix.gettimeofday () +. 30. in
        let remaining_ms () =
          int_of_float ((deadline -. Unix.gettimeofday ()) *. 1000.)
        in
        { result with models =
            List.map (fun model ->
                if model.value = "default" then model
                else
                  let budget = remaining_ms () in
                  if budget <= 0 then model
                  else
                    try
                      Proc.set_model proc ~on_reverse ~timeout_ms:budget
                        model.value;
                      let budget = remaining_ms () in
                      if budget <= 0 then model
                      else
                        let usage =
                          Proc.context_usage proc ~on_reverse
                            ~timeout_ms:budget ()
                        in
                        match Json.find "rawMaxTokens" usage with
                        | Some value -> (
                            match Json.as_int value with
                            | Some window when window > 0 ->
                                { model with context_window = Some window }
                            | _ -> model)
                        | None -> model
                    with _ -> model) result.models; }
      else result)

(* status.ts refresh, synchronous form. *)
let refresh_status ~getenv ~directory ~connection =
  match Proc.which_claude getenv with | None -> Missing | Some executable -> (
      let connection = Proc.without_default_folder getenv connection in try
        let probe = probe ~getenv ~executable ~directory ~connection () in Ready { probe;
            config_dir = List.assoc_opt "CLAUDE_CONFIG_DIR" connection; } with
      | Failure failure -> Failed failure.message
      | Proc.Ended message -> Failed message)

(* provider.ts catalog: the model list kept between starts under
   storage key "models", so opencode can list models without
   running `claude`. *) type catalog_model = { id : string; name : string;
  efforts : string list; context_window : int option; resolved_model : string option;
  hidden : bool; }

let catalog_key = "models"

let catalog_of_json json =
  match Json.find "models" json with | Some (Json.Array models) -> List.filter_map
        (fun model ->
          match Proc.string_field "id" model with | None -> None | Some id -> Some { id;
                  name =
                    Option.value (Proc.string_field "name" model) ~default:id; efforts =
                    (match Json.find "efforts" model with | Some (Json.Array levels) ->
                         List.filter_map (function
                             | Json.String level -> Some level | _ -> None) levels
                     | _ -> []); context_window =
                    (match Json.find "contextWindow" model with
                     | Some value -> Json.as_int value | None -> None);
                  resolved_model = Proc.string_field "resolvedModel" model; hidden =
                    (match Json.find "hidden" model with | Some (Json.Bool flag) -> flag
                     | _ -> false); }) models | _ -> []

let catalog_to_json models = Json.Object [ ( "models", Json.Array (List.map (fun model ->
               Json.Object ([ ("id", Json.String model.id);
                    ("name", Json.String model.name); ( "efforts", Json.Array
                        (List.map (fun effort -> Json.String effort) model.efforts) ); ]
                 @ (match model.context_window with | Some window ->
                        [ ("contextWindow", Json.Number (string_of_int window)) ]
                    | None -> [])
                 @ (match model.resolved_model with | Some resolved ->
                        [ ("resolvedModel", Json.String resolved) ] | None -> [])
                 @ if model.hidden then [ ("hidden", Json.Bool true) ] else [])) models) );
    ]

(* provider.ts Catalog {priceSource?, models}: the price source
   persists with the list so a restart shows prices without
   running claude. Older saves without it load as None. *)
let catalog_load_full storage =
  match storage.get catalog_key with
  | Some json ->
      (catalog_of_json json, Proc.string_field "priceSource" json)
  | None -> ([], None)

let catalog_load storage = fst (catalog_load_full storage)

let catalog_save_full storage ?price_source models =
  let json = catalog_to_json models in
  let json =
    match (price_source, json) with
    | Some source, Json.Object fields ->
        Json.Object (("priceSource", Json.String source) :: fields)
    | _ -> json
  in
  storage.set catalog_key json

let catalog_save storage models = catalog_save_full storage models

(* provider.ts PRICE_SOURCES + priceSource(): prices are borrowed
   from the catalog provider that bills this account (Mantle is
   Bedrock serving Anthropic's API, so it borrows anthropic).
   A subscription (firstParty without an API key source), a
   custom base URL, or an unknown apiProvider shows no cost. *)
let price_source_of_account account base_url =
  match base_url with
  | Some url when url <> "" -> None
  | _ -> (
      match Proc.string_field "apiProvider" account with
      | None -> None
      | Some "firstParty" ->
          if Json.find "apiKeySource" account = None then None
          else Some "anthropic"
      | Some ("anthropicAws" | "anthropicGoogleCloud" | "mantle") ->
          Some "anthropic"
      | Some "bedrock" -> Some "amazon-bedrock"
      | Some "vertex" -> Some "google-vertex"
      | Some "foundry" -> Some "azure"
      | Some _ -> None)

(* provider.ts fromClaude: "default" is dropped (it follows
   Claude Code's own default, which can change under a running
   session); no saved ID is dropped -- unlisted ones stay hidden
   (deprecated) so chats and config holding them keep working; a
   model already offered under one ID keeps it. *)
let catalog_from_probe models saved =
  let listed = List.filter (fun model -> model.value <> "default") models in
  let result = ref [] in let set id entry =
    result := (id, entry) :: List.remove_assoc id !result in List.iter (fun model ->
      let own = List.find_opt (fun item -> item.id = model.value) saved in let offered =
        match own with
        | Some own when not own.hidden -> None | _ -> List.find_opt (fun item ->
                (not item.hidden) && item.resolved_model <> None
                && item.resolved_model = model.resolved_model && not (List.exists
                        (fun other -> other.value = item.id) listed)) saved in let entry = {
          id = model.value; name = model.display_name; efforts = model.efforts;
          context_window = (match model.context_window with | Some _ as window -> window
             | None -> (
                 match (match offered with Some _ as o -> o | None -> own) with
                 | Some item -> item.context_window | None -> None));
          resolved_model = model.resolved_model; hidden = false; } in (match offered with
       | Some offered -> set offered.id { entry with id = offered.id } | None -> ());
      set entry.id
        (if offered <> None then { entry with hidden = true } else entry)) listed; List.iter
    (fun model ->
      if not (List.mem_assoc model.id !result) then
        set model.id { model with hidden = true }) saved; List.rev_map snd !result

let family_of id =
  let lower = String.lowercase_ascii id in List.find_map (fun family ->
      let needle = "claude-" ^ family in let rec contains i =
        i + String.length needle <= String.length lower
        && (String.sub lower i (String.length needle) = needle || contains (i + 1)) in
      if contains 0 then Some ("claude-" ^ family) else None)
    [ "opus"; "sonnet"; "haiku"; "fable"; "mythos" ]

(* Claude Code lists a model by its /model picker label ("Opus
   5.5"); every other provider says "Claude Opus 5.5", so a label
   that starts with a family gets the brand. *) let model_name label =
  let families = [ "Opus"; "Sonnet"; "Haiku"; "Fable"; "Mythos" ] in if List.exists
      (fun family ->
        String.length label > String.length family
        && String.sub label 0 (String.length family) = family && not
             (let c = label.[String.length family] in
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))) families
  then "Claude " ^ label else label

(* provider.ts toModel: family and (when billable) cost are
   borrowed from the listed catalog entry; a subscription still
   borrows family metadata but never prices. *)
let listed_model (source : Models_catalog.model_info list) model =
  let id = Option.value model.resolved_model ~default:model.id in
  let id =
    if String.ends_with ~suffix:"[1m]" id then
      String.sub id 0 (String.length id - 4)
    else id
  in
  let find candidate =
    List.find_opt
      (fun (item : Models_catalog.model_info) -> item.id = candidate)
      source
  in
  match find id with
  | Some _ as listed -> listed
  | None -> (
      let unprefixed =
        if String.starts_with ~prefix:"anthropic." id then
          String.sub id 10 (String.length id - 10)
        else id
      in
      match find unprefixed with
      | Some _ as listed -> listed
      | None -> find (id ^ "@default"))

let model_info_of_catalog ?listed ?(billable = false) model =
  let base = Models_catalog.empty_model provider_id model.id in { base with
    Models_catalog.name = model_name model.name;
    family =
      (match listed with
       | Some (item : Models_catalog.model_info)
         when item.family <> None ->
           item.family
       | _ ->
           family_of (Option.value model.resolved_model ~default:model.id));
    package = Some ("aisdk:" ^ package); capabilities = { base.capabilities with
        tools = true;
        input = [ "text"; "image"; "pdf" ]; output = [ "text" ]; }; variants = List.map
        (fun effort -> { Models_catalog.id = effort; settings =
              Some (Json.Object [ ("effort", Json.String effort) ]); headers = None;
            body = None; }) model.efforts;
    cost =
      (if billable then
         match listed with
         | Some (item : Models_catalog.model_info) -> item.cost
         | None -> []
       else []);
    status = (if model.hidden then "deprecated" else base.status);
    (* The SDK reports context windows before a prompt, but not
       output limits. 0 means unknown in OpenCode. *)
    limit_context = Option.value model.context_window ~default:1_000_000; limit_output = 0;
  }

(* The catalog snapshot: provider registered even with no saved
   models (activation auto, package aisdk:@opencode/claude-agent),
   configured settings/headers/body carried over when the config
   already names the provider. *)
let snapshot_of_catalog ?existing ?price_source ?(source_models = []) models =
  let provider = match existing with
    | Some (snapshot : Models_catalog.snapshot) -> { snapshot.provider with
          Models_catalog.name = "Claude Agent"; package = "aisdk:" ^ package; } | None -> {
          (Models_catalog.empty_provider provider_id) with
          Models_catalog.name = "Claude Agent"; activation = Models_catalog.Auto;
          package = "aisdk:" ^ package; } in { Models_catalog.provider;
    models =
      List.map
        (fun model ->
          model_info_of_catalog
            ?listed:(listed_model source_models model)
            ~billable:(price_source <> None) model)
        models;
    environment = []; }

(* Inject/refresh the claude-agent snapshot in a catalog. The
   price/family source is the persisted priceSource provider, or
   anthropic for family metadata when not billable. The
   claude-context-caps transform runs over the whole catalog
   here, the one seam every catalog rebuild passes through. *)
let inject_catalog ?price_source catalog models =
  let existing = List.find_opt
      (fun (snapshot : Models_catalog.snapshot) ->
        snapshot.provider.id = provider_id) catalog in
  let source_id = Option.value price_source ~default:"anthropic" in
  let source_models =
    match
      List.find_opt
        (fun (snapshot : Models_catalog.snapshot) ->
          snapshot.provider.id = source_id)
        catalog
    with
    | Some snapshot -> snapshot.models
    | None -> []
  in
  let snapshot =
    snapshot_of_catalog ?existing ?price_source ~source_models models
  in
  Models_catalog.claude_context_caps
    (match existing with
     | None -> catalog @ [ snapshot ]
     | Some _ ->
         List.map
           (fun (item : Models_catalog.snapshot) ->
             if item.provider.id = provider_id then snapshot else item)
           catalog)

(* ---------- system prompt (language-model/system-prompt.ts) ---------- *)

let runtime_info =
  "<runtime_info>You are running in OpenCode through the Claude Code \
   harness. Mention this only when asked.</runtime_info>"

(* instructions.ts: the first system part is OpenCode's own
   prompt, which Claude Code's preset replaces; Claude Code
   writes its own date and environment, so OpenCode's would
   repeat them. *)
let instructions_of_system_parts parts =
  let rest = match parts with _ :: rest -> rest | [] -> [] in rest
  |> List.concat_map (fun part ->
         (* instruction texts are joined with blank lines *)
         let rec split text = match let needle = "\n\n" in
             let n = String.length text and m = String.length needle in let rec find i =
               if i + m > n then None
               else if String.sub text i m = needle then Some i else find (i + 1) in find 0
           with | None -> [ text ] | Some i -> String.sub text 0 i :: split
                    (String.sub text (i + 2) (String.length text - i - 2)) in split part)
  |> List.filter (fun text -> let starts prefix =
           String.length text >= String.length prefix
           && String.sub text 0 (String.length prefix) = prefix in text <> ""
         && not (starts "Today's date:")
         && not (starts "Today's date is now:") && not (starts
                 "Here is some useful information about the environment")
         && not (starts "The environment you are running in is now:"))
  |> String.concat "\n\n"

let primary_system ~role ~instructions = let blocks = [ runtime_info ] in let blocks =
    match role with | Some role when role <> "" ->
        blocks @ [ "# Agent role (from OpenCode)\n" ^ role ] | _ -> blocks in let blocks =
    if instructions <> "" then blocks @ [ instructions ] else blocks in
  Proc.Preset_append (String.concat "\n\n" blocks)

(* Titles and other utility calls: opencode's system prompt
   replaces Claude Code's, no tools offered. *) let utility_system parts =
  let text = String.concat "\n\n" (List.filter (fun p -> p <> "") parts) in Proc.Replace [
      (if text = "" then
         "You are a text generation helper. Return only the requested output." else text); ]

(* language-model/request-kind.ts headers. *)
let kind_header = "x-opencode-claude-agent-kind"
let session_header = "x-opencode-session-id"
let fork_header = "x-opencode-claude-agent-fork-source"

let efforts = [ "low"; "medium"; "high"; "xhigh"; "max" ]

let parse_effort = function | None -> None | Some effort ->
      if List.mem effort efforts then Some effort else
        fail "Claude Agent effort must be low, medium, high, xhigh or max"

(* ---------- session registry (claude/sessions.ts) ---------- *)

let idle_ms = ref (5 * 60_000) let handover_ms = 10_000

(* claude/accounts.ts watch: converted events are held until a
   visible frame (a stream_event, or a non-error assistant
   message) shows output; a limit refusal before that can retry
   unseen on the next account. *)
type watch = { held : Turn.event list ref; shown : bool ref }

type request = { session_id : string option;
  (* Native fork lineage for a primary call, or the session
     supplying a compaction/generate snapshot. *)
  source_id : string option;
  (* Provider configDir folders, in configured order: the
     rotation pool. The connection names the first. *)
  config_dirs : string list;
  model : string; effort : string option;
  max_output_tokens : int option;
  connection : (string * string) list; system : Proc.system; prompt : prompt_message list;
  tools : Proc.tool_def list; emit : Turn.event -> unit; directory : string;
  getenv : string -> string option; storage : storage;
  watch : watch option; }

type live = { proc : Proc.t; pending : pending; mutable model : string;
  mutable effort : string option; launch : string; claude_session_id : string;
  mutable waiting : string list option; mutable turn_running : bool;
  mutable persisted : bool;
  mutable probe : probe_result option; }

type entry = { mutable process : live option; mutable record : record option;
  mutable config_dir : string option; mutable last_used : float; mutable active : bool; }

let entries : (string, entry) Hashtbl.t = Hashtbl.create 16
let entries_mutex = Mutex.create () let sweeper_started = ref false

let launch_fingerprint request = Json.to_string (Json.Array [
         (match request.max_output_tokens with
          | Some tokens -> Json.Number (string_of_int tokens) | None -> Json.Null);
         Json.Object (List.map
              (fun (name, value) -> (name, Json.String value)) request.connection);
         (match request.system with | Proc.Preset_append append -> Json.Object [
                  ("type", Json.String "preset");
                  ("preset", Json.String "claude_code"); ("append", Json.String append); ]
          | Proc.Replace blocks ->
              Json.Array (List.map (fun block -> Json.String block) blocks)); Json.Array
           (List.map (fun (tool : Proc.tool_def) -> Json.Object [
                    ("name", Json.String tool.name);
                    ("description", Json.String tool.description);
                    ("inputSchema", tool.input_schema); ]) request.tools); ])

let stop_entry (entry : entry) = match entry.process with | None -> () | Some live ->
      entry.process <- None;
      (try Proc.close live.proc with _ -> ());
      pending_clear live.proc live.pending

(* Idle retire: a finished process stops after IDLE_MS; its
   saved Claude session stays, so the next request resumes it. A
   turn waiting for tool results is still busy -- idle() arms
   the timer once OpenCode stops running the session. *) let sweep_once () =
  let now = Unix.gettimeofday () in Mutex.lock entries_mutex;
  let snapshot = Hashtbl.fold (fun id entry acc -> (id, entry) :: acc) entries [] in
  Mutex.unlock entries_mutex; List.iter (fun (_, entry) -> match entry.process with
      | Some live when (not entry.active) && live.waiting = None && now -. entry.last_used
                > float_of_int !idle_ms /. 1000. -> stop_entry entry | _ -> ()) snapshot

let ensure_sweeper () =
  if not !sweeper_started then begin sweeper_started := true; ignore (Thread.create
         (fun () -> while true do Thread.delay 5.; try sweep_once () with _ -> () done) ())
  end

let entry_for session_id = Mutex.lock entries_mutex; let entry =
    match Hashtbl.find_opt entries session_id with | Some entry -> entry | None ->
        let entry = { process = None; record = None; config_dir = None;
            last_used = Unix.gettimeofday (); active = false; } in
        Hashtbl.replace entries session_id entry; entry in Mutex.unlock entries_mutex; entry

(* Reverse control_requests: hooks answer at once, MCP
   tools/call parks until opencode resolves the tool result. *)
let reverse_handler (live : live) tools frame =
  let request = Option.value (Json.find "request" frame) ~default:(Json.Object []) in
  match Proc.string_field "subtype" request with | Some "hook_callback" -> ( let input =
        Option.value (Json.find "input" request) ~default:(Json.Object []) in
      let tool_use_id =
        Option.value (Proc.string_field "tool_use_id" input) ~default:"" in
      match Proc.string_field "hook_event_name" input with | Some "PreToolUse" -> let name =
            Provider_plugins.Claude_agent.rewrite_bare_tool_name
              (Provider_plugins.Claude_agent.tool_aliases tools)
              (Option.value (Proc.string_field "tool_name" input) ~default:"") in
          pending_before live.pending tool_use_id name; Proc.Reply (Json.Object [])
      | Some "PostToolUse" -> (
          match pending_after live.pending tool_use_id with | Some replacement -> Proc.Reply
                (Json.Object [ ( "hookSpecificOutput", Json.Object [
                           ("hookEventName", Json.String "PostToolUse");
                           ( "updatedMCPToolOutput", Json.Array replacement ); ] ); ])
          | None -> Proc.Reply (Json.Object []))
      | _ -> Proc.Reply (Json.Object [])) | Some "mcp_message" -> ( let message =
        Option.value (Json.find "message" request) ~default:(Json.Object []) in
      let rpc_id = Option.value (Json.find "id" message) ~default:Json.Null in
      let reply result = Proc.Reply (Json.Object [ ( "mcp_response", Json.Object [
                     ("result", result); ("jsonrpc", Json.String "2.0"); ("id", rpc_id);
                   ] ); ]) in
      match Proc.string_field "method" message with | Some "initialize" -> reply
            (Json.Object [
                 ("protocolVersion", Json.String "2025-11-25");
                 ("capabilities", Json.Object [ ("tools", Json.Object []) ]);
                 ( "serverInfo", Json.Object [ ("name", Json.String "opencode");
                       ("version", Json.String "1.0.0"); ] ); ]) | Some "tools/list" ->
          reply (Json.Object [ ( "tools", Proc.tool_definitions (List.map (fun name -> {
                            Proc.name; description = ""; input_schema = Json.Object []; })
                        tools) ); ]) | Some "tools/call" -> ( let params =
            Option.value (Json.find "params" message) ~default:(Json.Object []) in
          let name =
            Provider_plugins.Claude_agent.tool_prefix
            ^ Option.value (Proc.string_field "name" params) ~default:"" in if
            Provider_plugins.Claude_agent.original_tool_name name tools = None then
            Proc.Error_reply (Printf.sprintf
                 "Claude Code called an unregistered OpenCode tool: %s" name) else
            let tool_use_id =
              match Json.find "_meta" params with
              | Some meta -> Proc.string_field "claudecode/toolUseId" meta | None -> None in
            match pending_call live.pending ~request_id:
                  (Option.value (Proc.string_field "request_id" frame) ~default:"")
                ~rpc_id ~name ~tool_use_id with
            | Some response -> Proc.Reply response | None -> Proc.Defer)
      | _ -> Proc.Reply (Json.Object []))
  | _ -> Proc.Reply (Json.Object [])

(* Open (or reuse) the session's process: spawn, initialize,
   version gate, login check, model/effort controls -- all before
   sending input or releasing parked tool results. *)
let open_process (entry : entry) (request : request) =
  let starting = entry.process = None in let live = match entry.process with
    | Some live -> live | None -> let executable =
          match Proc.which_claude request.getenv with | Some executable -> executable
          | None ->
              fail "Install Claude Code and run `claude auth login` first" in let resume =
          Option.map (fun (record : record) -> record.claude_session_id) entry.record in
        let session_id =
          match resume with Some id -> id | None -> Proc.uuid () in let proc =
          Proc.spawn ~getenv:request.getenv ~executable
            ~directory:request.directory ~connection:request.connection
            ~max_output_tokens:request.max_output_tokens ~args:
              (Proc.argv ~model:(Some request.model) ~effort:request.effort
                 ~include_partial:true ~session_id:(Some session_id)
                 ~resume ~persist:(request.session_id <> None)) in let live = { proc;
            pending = make_pending (); model = request.model; effort = request.effort;
            launch = launch_fingerprint request; claude_session_id = session_id;
            waiting = None; turn_running = false; persisted = false; probe = None; } in
        entry.process <- Some live; live in
  let tool_names = List.map (fun (tool : Proc.tool_def) -> tool.name) request.tools in
  let on_reverse = reverse_handler live tool_names in if starting then begin let init = try
        Proc.control live.proc ~on_reverse ~timeout_ms:(Some 60_000)
          (Proc.initialize_request ~system:request.system ~tools:request.tools ()) with
      | Proc.Ended "timeout" -> stop_entry entry;
          fail "claude did not start within 60 seconds" | Proc.Ended message ->
          stop_entry entry; fail message in let probe = probe_of_init init in
    (match version_error probe.version with | Some message -> stop_entry entry; fail message
     | None -> ()); live.probe <- Some probe end;
  let switching = live.model <> request.model in if switching then begin
    (try Proc.set_model live.proc ~on_reverse request.model
     with Proc.Ended message -> fail message); live.model <- request.model end;
  if starting || switching then begin
    let probe = Option.get live.probe in
    (* Fail before sending the prompt, because Claude Code's own
       error does not say which folder needs a login. *)
    if not (is_logged_in probe.account) then begin let config_dir =
        List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection in stop_entry entry;
      fail (login_message config_dir) end end;
  if live.effort <> request.effort then begin
    (try Proc.set_effort live.proc ~on_reverse request.effort
     with Proc.Ended message -> fail message); live.effort <- request.effort end; live

(* Interrupt and drain: interrupt resolves before the result and
   transcript flush, so wait for the drain before another turn
   starts; only then clear pending tool handlers. *)
let interrupt_and_drain (live : live) tools =
  if live.turn_running && not (Proc.ended live.proc) then begin
    let on_reverse = reverse_handler live tools in
    (try Proc.interrupt live.proc ~on_reverse with _ -> ()); let rec drain () =
      match Proc.next_frame live.proc ~on_reverse ~timeout_ms:(Some 30_000) with | frame ->
          if Proc.frame_type frame = Some "result" then live.turn_running <- false
          else drain ()
      | exception _ -> live.turn_running <- false in drain () end;
  pending_clear live.proc live.pending; live.waiting <- None

type turn_outcome = Parked | Finished

(* Read one opencode step: until message_stop with tool calls
   (park; the Claude turn stays open) or the terminal result. *)
let read_step (entry : entry) (live : live) (request : request) convert ~reply ~tool_messages ~waiting =
  let tool_names = List.map (fun (tool : Proc.tool_def) -> tool.name) request.tools in
  let on_reverse = reverse_handler live tool_names in let called_tools = ref false in
  let message_id = ref None in let seen = ref [] in let rec loop () = let frame =
      try Proc.next_frame live.proc ~on_reverse ~timeout_ms:None with Proc.Ended message ->
        fail
          (if message = "Claude Code session has stopped" then
             "Claude Code stopped before finishing its reply" else message) in
    (match Proc.frame_type frame with | Some "system"
       when Proc.string_field "subtype" frame = Some "init" && request.tools <> [] ->
         let connected =
           match Json.find "mcp_servers" frame with | Some (Json.Array servers) ->
               List.exists (fun server ->
                   Proc.string_field "name" server = Some "opencode"
                   && Proc.string_field "status" server = Some "connected") servers
           | _ -> false in if not connected then
           fail "The OpenCode tool server did not connect to Claude Code" | Some "assistant"
       when Json.find "parent_tool_use_id" frame = Some Json.Null
            && Proc.string_field "error" frame = None -> live.persisted <- true;
         let uuid = Option.value (Proc.string_field "uuid" frame) ~default:"" in
         if not (List.mem uuid !seen) then begin seen := uuid :: !seen;
           message_id := Some uuid; let content =
             match Json.find "message" frame with | Some message -> (
                 match Json.find "content" message with
                 | Some (Json.Array blocks) -> blocks | _ -> []) | None -> [] in List.iter
             (fun block ->
               match Proc.string_field "type" block with | Some "text" -> reply := !reply
                     @ [ Text
                           (Option.value (Proc.string_field "text" block) ~default:""); ]
               | Some "tool_use" -> let raw_name =
                     Option.value (Proc.string_field "name" block) ~default:"" in let name =
                     Provider_plugins.Claude_agent.rewrite_bare_tool_name
                       convert.aliases raw_name in let id =
                     Option.value (Proc.string_field "id" block) ~default:"" in (match
                      Provider_plugins.Claude_agent.original_tool_name name tool_names with
                    | Some original -> called_tools := true;
                        pending_expect live.pending id name; waiting := !waiting @ [ id ];
                        reply := !reply @ [ Tool_call { id; name = original; input =
                                    Option.value (Json.find "input" block)
                                      ~default:(Json.Object []); }; ] | None -> if
                          String.length name >= String.length
                               Provider_plugins.Claude_agent.tool_prefix
                          && String.sub name 0 (String.length
                                  Provider_plugins.Claude_agent.tool_prefix)
                             = Provider_plugins.Claude_agent.tool_prefix then begin
                          (* A tool removed after this process started
                             is still on its tool server; answer here
                             so the turn goes on. *)
                          pending_expect live.pending id name;
                          pending_resolve live.proc live.pending id { mcp = Json.Object [
                                    ( "content", Json.Array [ Json.Object [
                                              ("type", Json.String "text"); ( "text",
                                                Json.String
                                                  "This tool is no longer \
                                                   available." );
                                            ]; ] ); ("isError", Json.Bool true); ];
                              replacement = None; } end) | _ -> ()) content end
     | Some "user" -> (
         match (Proc.string_field "uuid" frame, Json.find "message" frame) with
         | Some uuid, Some message -> (
             match Json.find "content" message with | Some (Json.Array blocks) -> List.iter
                   (fun block ->
                     if Proc.string_field "type" block = Some "tool_result" then
                       match Proc.string_field "tool_use_id" block with | Some id ->
                           tool_messages :=
                             (id, uuid) :: List.remove_assoc id !tool_messages | None -> ())
                   blocks | _ -> ()) | _ -> ())
     | Some "result" -> live.persisted <- true | _ -> ());
    if Proc.frame_type frame = Some "result" then live.turn_running <- false;
    let events = convert_frame convert frame in
    (match request.watch with
     | Some watch when not !(watch.shown) ->
         let visible = Proc.frame_type frame = Some "stream_event"
           || (Proc.frame_type frame = Some "assistant"
               && Proc.string_field "error" frame = None) in
         if visible then begin watch.shown := true;
           List.iter request.emit !(watch.held); watch.held := [];
           List.iter request.emit events end
         else watch.held := !(watch.held) @ events
     | _ -> List.iter request.emit events);
    let reply_ended =
      Proc.frame_type frame = Some "stream_event"
      && Json.find "parent_tool_use_id" frame = Some Json.Null &&
      match Json.find "event" frame with
      | Some event -> Proc.string_field "type" event = Some "message_stop" | None -> false
    in
    if !called_tools && reply_ended then Parked
    else if Proc.frame_type frame = Some "result" then begin live.turn_running <- false;
      Finished end else loop () in ignore entry; let outcome = loop () in
  (outcome, !message_id)

(* Pump inbound frames until [id]'s MCP tools/call has arrived
   (it can land after the message_stop that parked the step);
   other frames queue for the step reader. *)
let pump_until_deferred (live : live) tools id =
  let on_reverse = reverse_handler live tools in let rec loop () = if List.exists
        (fun (call_id, _, _) -> call_id = id) live.pending.deferred then () else
      let frame = Proc.read_frame live.proc ~timeout_ms:(Some 60_000) in
      if Proc.frame_type frame = Some "control_request" then begin
        Proc.handle_reverse live.proc ~on_reverse frame; loop () end else begin
        live.proc.Proc.inbox <- live.proc.Proc.inbox @ [ frame ];
        if Proc.frame_type frame = Some "result" then live.turn_running <- false
        else loop () end in loop ()

let run_turn (entry : entry) (request : request) ~start ~continuation = let content =
    if request.session_id <> None || entry.record <> None then
      catch_up_content request.prompt (match continuation with | Some (end_, _) -> end_
         | None -> start)
    else content_blocks request.prompt in
  let live = open_process entry request in
  let tool_names = List.map (fun (tool : Proc.tool_def) -> tool.name) request.tools in
  let adds_user = continuation = None || content <> [] in
  let user_id = if adds_user then Some (Proc.uuid ()) else None in let reply = ref [] in
  let tool_messages = ref [] in let waiting = ref [] in
  let convert = make_convert tool_names in let completed = ref false in
  let started = ref false in let parked = ref false in
  let outcome_message_id = ref None in let save_record interrupted =
    match request.session_id with
    | Some session_id when live.persisted && !started -> let history =
          if !completed || interrupted then Some
              (build_checkpoints ~prompt:request.prompt ~previous:entry.record ~user_id
                 ~reply:(if !completed then !reply else []) ~message_id:
                   (if !completed then !outcome_message_id else None)
                 ~tool_messages:!tool_messages) else None in let record = {
            claude_session_id = live.claude_session_id;
            history = Option.value history ~default:[];
            interrupted = interrupted && not !completed; } in entry.record <- Some record;
        record_set request.storage session_id
          (List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection) record | _ -> () in (try
     (match continuation with | None -> if live.turn_running then
            fail "Claude Code is still finishing the previous turn";
          live.turn_running <- true;
          Proc.send_user live.proc ~uuid:(Option.get user_id) (Json.Array content)
      | Some (_, results) -> (match user_id with | Some user_id ->
               Proc.send_user live.proc ~priority:"next" ~uuid:user_id (Json.Array content)
           | None -> ()); List.iter (fun (id, result) ->
              pump_until_deferred live tool_names id;
              pending_resolve live.proc live.pending id result) results); started := true;
     let outcome, message_id =
       read_step entry live request convert ~reply ~tool_messages ~waiting in
     outcome_message_id := message_id; parked := outcome = Parked; completed := true;
     live.waiting <- (if !parked then Some !waiting else None) with exn ->
     (* A tool boundary ends only the OpenCode step; anything else
        interrupts and drains the Claude turn. *)
     if not !parked then interrupt_and_drain live tool_names; save_record true; raise exn);
  save_record false

(* sessions.ts branch: fork the source transcript at the deepest
   safe checkpoint and remap the checkpoint history onto the
   copy. No safe boundary (or no transcript to fork) is start 0:
   the caller replays the history into a fresh session. *)
let branch (entry : entry) (request : request) source =
  match boundary request.prompt source with
  | None -> 0 | Some (message_id, start, history) -> (
      match source with
      | None -> 0 | Some source -> (
          match fork_transcript ~getenv:request.getenv
                  ~config_dir:(List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection)
                  source.claude_session_id message_id with
          | None -> 0 | Some (claude_session_id, mapping) ->
              entry.record <- Some { claude_session_id;
                  history = List.map (fun (checkpoint : checkpoint) ->
                      { checkpoint with claude_message_id =
                          Option.bind checkpoint.claude_message_id
                            (fun id -> List.assoc_opt id mapping) }) history;
                  interrupted = false; };
              start))

(* sessions.ts snapshot: a side call (compaction/generate) or a
   new fork copies its source session's settled prefix. The
   source record is read from its live entry when the folder
   matches, else from storage. *)
let snapshot (entry : entry) (request : request) =
  match request.source_id with
  | None -> 0 | Some source_id ->
      let config_dir = List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection in
      let source = match Hashtbl.find_opt entries source_id with
        | Some source_entry when source_entry.config_dir = config_dir
            && source_entry.record <> None -> source_entry.record
        | _ -> record_get request.storage source_id config_dir in
      branch entry request source

(* sessions.ts prepare: retire an exited or launch-incompatible
   process (a launch change waits for a parked turn to end),
   decide fresh/changed/catch-up/continue, and collect parked
   tool results. A changed history branches from its deepest
   safe checkpoint; a fresh chat with a fork source snapshots
   the parent; a side call snapshots its source session. *)
let prepare (entry : entry) (request : request) = (match entry.process with | Some live ->
       let parked =
         live.waiting <> None && live.turn_running && request.tools <> [] in
       let needs_restart = Proc.ended live.proc
         || (live.launch <> launch_fingerprint request && not parked) in
       if needs_restart then stop_entry entry | None -> ()); match request.session_id with
  | None -> (snapshot entry request, None) | Some session_id -> let config_dir =
        List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection in
      if entry.config_dir <> config_dir then entry.record <- None;
      entry.config_dir <- config_dir; if entry.record = None then
        entry.record <- record_get request.storage session_id config_dir;
      let decision, start = decide request.prompt entry.record in let start =
        match decision with
        | Fresh | Changed -> stop_entry entry; let previous = entry.record in
            entry.record <- None;
            if decision = Changed then branch entry request previous
            else if previous = None then snapshot entry request
            else start
        | Catch_up | Continue -> (
            match (entry.process, entry.record) with | Some _, _ | _, None -> start
            | None, Some record -> if
                  session_exists request.getenv record.claude_session_id config_dir
                then start else begin entry.record <- None; 0 end) in
      (match entry.process with
       | Some live when live.turn_running && live.waiting <> None ->
           let waiting = Option.get live.waiting in let collected, end_, aborted =
             collect_tool_results request.prompt start in let results = ref [] in
           let missing = ref false in List.iter (fun id ->
               match List.assoc_opt id collected with
               | Some result -> results := !results @ [ (id, result) ]
               | None -> missing := true) waiting; if !missing then begin stop_entry entry;
             entry.record <- None; (0, None) end else if aborted then begin
             (* A stopped OpenCode turn needs a fresh Claude turn;
                addUser would only steer the old one. After a
                launch change it also needs a new process. *) let tool_names =
               List.map (fun (tool : Proc.tool_def) -> tool.name) request.tools in
             if live.launch = launch_fingerprint request then
               interrupt_and_drain live tool_names else stop_entry entry; (start, None) end
           else (start, Some (end_, !results)) | _ -> (start, None))

let release (entry : entry) (request : request) = entry.active <- false;
  entry.last_used <- Unix.gettimeofday (); match request.session_id with | None ->
      (* A side call's branch is temporary: stop its process and
         delete the forked transcript, in the folder it ran in. *)
      let claude_session_id = match entry.record with
        | Some record -> Some record.claude_session_id
        | None -> Option.map (fun (live : live) -> live.claude_session_id)
            entry.process in
      stop_entry entry; Option.iter (fun id ->
          remove_transcript request.getenv id
            (List.assoc_opt "CLAUDE_CONFIG_DIR" request.connection)) claude_session_id
  | Some _ ->
      (* A turn waiting for tool results is still busy; the idle
         timer arms when OpenCode stops running the session. *) ()

(* One attempt against the session's Claude process, in the
   account folder the connection names. *)
let run_once request = ensure_sweeper (); let connection =
    Proc.without_default_folder request.getenv request.connection in
  let request = { request with connection } in let entry, temporary =
    match request.session_id with
    | Some session_id -> (entry_for session_id, false) | None -> ( { process = None;
            record = None; config_dir = None; last_used = Unix.gettimeofday ();
            active = false; }, true ) in entry.active <- true;
  entry.last_used <- Unix.gettimeofday (); Fun.protect ~finally:(fun () ->
      release entry request; ignore temporary) (fun () ->
      let start, continuation = prepare entry request in
      run_turn entry request ~start ~continuation)

(* claude/accounts.ts: a chat runs on its own account folder,
   a side call or new fork on its parent chat's, a new chat on
   the folder that last worked. Only a limit refusal before any
   output was shown retries on the next folder; a side call
   never moves its chat. An API key or token logs in the same
   way whatever the folder, so those requests never rotate. *)
let accounts_last_key = "last-account"
let accounts_key session_id = "accounts/" ^ session_id

let run request =
  if List.length request.config_dirs < 2
     || List.mem_assoc "ANTHROPIC_API_KEY" request.connection
     || List.mem_assoc "ANTHROPIC_AUTH_TOKEN" request.connection then
    run_once request
  else
    let read key = match request.storage.get key with
      | Some (Json.String dir) -> Some dir | _ -> None in
    let own = Option.bind request.session_id
        (fun session_id -> read (accounts_key session_id)) in
    let last = read accounts_last_key in
    let parent = match (own, request.source_id) with
      | None, Some source_id -> read (accounts_key source_id) | _ -> None in
    let from = match own with Some _ -> own
      | None -> (match parent with Some _ -> parent | None -> last) in
    let start = match from with
      | Some dir -> let rec find index = function
            | [] -> 0 | held :: _ when held = dir -> index
            | _ :: rest -> find (index + 1) rest in
          find 0 request.config_dirs
      | None -> 0 in
    let dirs = List.filteri (fun index _ -> index >= start) request.config_dirs
      @ List.filteri (fun index _ -> index < start) request.config_dirs in
    let rec attempt = function
      | [] -> () | dir :: rest ->
          let watch = { held = ref []; shown = ref false } in
          let connection = ("CLAUDE_CONFIG_DIR", dir)
            :: List.remove_assoc "CLAUDE_CONFIG_DIR" request.connection in
          let outcome =
            try run_once { request with connection; watch = Some watch }; `Ok
            with Failure failure ->
              (* Only a limit is worth another account. A retry
                 after output was shown would repeat that output. *)
              if not failure.limited || !(watch.shown) || rest = [] then begin
                List.iter request.emit !(watch.held);
                raise (Failure failure) end
              else `Rotate in
          (match outcome with
           | `Rotate -> attempt rest
           | `Ok ->
               (* A side call never moves its chat, because the
                  side call's model may have hit a limit of its
                  own. *)
               (match request.session_id with
                | Some session_id when own <> Some dir ->
                    request.storage.set (accounts_key session_id)
                      (Json.String dir)
                | _ -> ());
               if last <> Some dir then
                 request.storage.set accounts_last_key (Json.String dir);
               List.iter request.emit !(watch.held)) in
    attempt dirs

(* OpenCode stopped running the session: arm the idle timer for
   a process parked on tool results that will not come. *) let idle session_id =
  match Hashtbl.find_opt entries session_id with | Some entry when (match entry.process with
          | Some live -> live.waiting <> None | None -> false) && not entry.active ->
      entry.last_used <- Unix.gettimeofday () | _ -> ()

(* Stop the session's process now; the saved Claude session
   stays for resume. *) let retire session_id =
  match Hashtbl.find_opt entries session_id with
  | Some entry when not entry.active -> stop_entry entry | _ -> ()

(* The session was deleted: stop its process, drop its records,
   and delete its transcripts. *)
let remove ~getenv ~storage session_id =
  (match Hashtbl.find_opt entries session_id with | Some entry ->
       Hashtbl.remove entries session_id; stop_entry entry; (match entry.record with
        | Some record ->
            remove_transcript getenv record.claude_session_id entry.config_dir | None -> ())
   | None -> ()); List.iter (fun key ->
      match record_get storage session_id
              (let prefix = record_key session_id None ^ ":" in if
                 String.length key > String.length prefix
                 && String.sub key 0 (String.length prefix) = prefix then Some
                   (String.sub key (String.length prefix)
                      (String.length key - String.length prefix)) else None) with
      | Some record ->
          remove_transcript getenv record.claude_session_id
            (let prefix = record_key session_id None ^ ":" in if
               String.length key > String.length prefix
               && String.sub key 0 (String.length prefix) = prefix then Some
                 (String.sub key (String.length prefix)
                    (String.length key - String.length prefix)) else None) | None -> ())
    (storage.scan (record_key session_id None ^ ":"));
  (match record_get storage session_id None with
   | Some record -> remove_transcript getenv record.claude_session_id None | None -> ());
  record_remove storage session_id;
  storage.remove (accounts_key session_id)

let close_all () =
  Hashtbl.iter (fun _ entry -> stop_entry entry) entries; Hashtbl.clear entries

(* Interrupt a running/parked session from outside the step
   (user cancel): interrupt, drain, then clear pending. *)
let interrupt_session session_id =
  match Hashtbl.find_opt entries session_id with | Some entry -> ( match entry.process with
      | Some live -> interrupt_and_drain live [] | None -> ()) | None -> ()
