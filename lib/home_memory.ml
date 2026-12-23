(* HomeMemoryPlugin (core/src/plugin/home-memory.ts): a shared
   personal workspace under <data>/files (memory/, docs/,
   scripts/) plus user skills under <config>/skills, exposed to
   every session as the "files" reference with a description, and
   tidied by a daily maintenance session that reads recent
   conversations across projects. Gated by the home_memory flag
   (off by default in release builds, on in local/dev). *)

let plugin_id = "opencode.home-memory"
let state_key = "state/global"
let maintenance_metadata_key = "homeMemoryMaintenance"

let day_ms = 86_400_000L
let message_limit = 4_000
let message_head_limit = 1_500
let message_tail_limit = 2_500
let session_limit = 40_000
let total_limit = 200_000

(* JS string length/slice count UTF-16 code units; measure and
   cut the same way (a cut never splits a code point). *)
let utf16_units text =
  let units = ref [] in
  let i = ref 0 in
  let n = String.length text in
  while !i < n do
    let b = Char.code text.[!i] in
    let len, cp =
      if b < 0x80 then (1, b)
      else if b < 0xe0 && !i + 1 < n then
        (2, ((b land 0x1f) lsl 6) lor (Char.code text.[!i + 1] land 0x3f))
      else if b < 0xf0 && !i + 2 < n then
        ( 3,
          ((b land 0x0f) lsl 12)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 2] land 0x3f) )
      else if !i + 3 < n then
        ( 4,
          ((b land 0x07) lsl 18)
          lor ((Char.code text.[!i + 1] land 0x3f) lsl 12)
          lor ((Char.code text.[!i + 2] land 0x3f) lsl 6)
          lor (Char.code text.[!i + 3] land 0x3f) )
      else (1, b)
    in
    units := (!i, len, if cp >= 0x10000 then 2 else 1) :: !units;
    i := !i + len
  done;
  List.rev !units

let utf16_length text =
  List.fold_left (fun acc (_, _, units) -> acc + units) 0 (utf16_units text)

let utf16_prefix text limit =
  let rec go _acc units = function
    | [] -> String.length text
    | (pos, len, width) :: rest ->
        if units + width > limit then pos
        else go (pos + len) (units + width) rest
  in
  let stop = go 0 0 (utf16_units text) in
  String.sub text 0 stop

let utf16_suffix text limit =
  let total = utf16_length text in
  if total <= limit then text
  else
    let drop = total - limit in
    let rec go units = function
      | [] -> String.length text
      | (pos, _len, width) :: rest ->
          if units + width > drop then pos
          else go (units + width) rest
    in
    let start = go 0 (utf16_units text) in
    String.sub text start (String.length text - start)

let cut text =
  if utf16_length text <= message_limit then text
  else
    utf16_prefix text message_head_limit ^ "\n[cut]\n"
    ^ utf16_suffix text message_tail_limit

let join = Platform.Paths.join

let description ~directory ~skills =
  String.concat "\n"
    [
      "Your personal workspace for helping this user across all projects \
       and sessions. It persists between conversations and nothing in it is \
       loaded automatically, so look here before asking the user something \
       they may have told you before, and before redoing work.";
      "- " ^ join directory "memory"
      ^ ": what you know about the user and want to remember: preferences, \
         people, accounts, decisions, corrections they gave you. Notes that \
         only apply to one project go in a folder per project, "
      ^ join (join (join directory "memory") "projects") "<name>"
      ^ ", named after the project. Rules every contributor should follow \
         belong in the project's own AGENTS.md instead.";
      "- " ^ join directory "docs"
      ^ ": documents you write or manage for the user.";
      "- " ^ join directory "scripts"
      ^ ": reusable scripts you build for recurring tasks.";
      "- " ^ skills
      ^ ": skills you write for the user's recurring workflows, one per "
      ^ join (join skills "<name>") "SKILL.md"
      ^ " in the standard SKILL.md format. They load automatically as \
         available skills across sessions.";
      "Read, write, reorganize and delete anything in it whenever it \
       helps. Keep files small and well named so grep finds them. Don't use \
       it for throwaway scratch work.";
    ]

let maintenance_prompt ~directory ~skills ~transcripts =
  Printf.sprintf
    "Daily maintenance of your personal workspace. Nobody is watching; \
     don't ask questions.\n\n\
     Your personal workspace is %s, with memory/ (including \
     memory/projects/<name>/ for notes that only apply to one project), \
     docs/ and scripts/ folders, plus the skills you wrote for the user in \
     %s, one per <name>/SKILL.md, which load automatically. Below are the \
     conversations the user had since the last run (user and assistant \
     text only, long messages cut).\n\n\
     1. Pick up anything worth remembering that isn't saved yet: \
     preferences, facts about the user and the people and things in their \
     life, decisions, corrections, recurring tasks. Put details that only \
     apply to one project in memory/projects/<name>/, a folder named after \
     the project; each conversation's directory tells you which project it \
     came from. Skip one-off details and anything already saved.\n\
     2. Update what changed and delete what's stale or wrong.\n\
     3. Reorganize: merge duplicates, split files that grew too big, rename \
     unclear files, keep the layout easy to grep.\n\
     4. Keep skills accurate and working: fix steps, paths and commands \
     that changed, and turn recurring workflows into skills.\n\n\
     Work only inside %s and %s. Finish with a short summary of what you \
     added, changed and removed.\n\n\
     <conversations>\n%s\n</conversations>"
    directory skills directory skills transcripts

let folders ~directory ~skills =
  [
    join directory "memory";
    join (join directory "memory") "projects";
    join directory "docs";
    join directory "scripts";
    skills;
  ]

let ensure_dirs ~directory ~skills =
  List.iter
    (fun target ->
      try Blob_store.mkdir_p target
      with _ -> Logging.warn ("failed to prepare files workspace folder: " ^ target))
    (folders ~directory ~skills)

(* Plugin storage namespace (plugin/host.ts storage): each plugin
   id character as 4-hex-digit code unit. *)
let storage_namespace =
  let buf = Buffer.create 64 in
  Buffer.add_string buf "plugin:";
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%04x" (Char.code c)))
    plugin_id;
  Buffer.add_char buf ':';
  Buffer.contents buf

let storage_key key = storage_namespace ^ key

type state = {
  session : string option;
  pending : string option;
  last : int64;
}

let state_of_json = function
  | Some (Json.Object fields) -> (
      let string_field name =
        match List.assoc_opt name fields with
        | Some (Json.String value) -> Some value
        | Some _ -> raise Exit
        | None -> None
      in
      try
        match List.assoc_opt "last" fields with
        | Some (Json.Number raw) -> (
            match float_of_string_opt raw with
            | Some last when Float.is_finite last && Float.trunc last = last ->
                Some
                  {
                    session = string_field "session";
                    pending = string_field "pending";
                    last = Int64.of_float last;
                  }
            | _ -> None)
        | _ -> None
      with Exit -> None)
  | _ -> None

let state_to_json state =
  Json.Object
    ((match state.session with
      | Some session -> [ ("session", Json.String session) ]
      | None -> [])
    @ (match state.pending with
       | Some pending -> [ ("pending", Json.String pending) ]
       | None -> [])
    @ [ ("last", Json.Number (Int64.to_string state.last)) ])

let is_maintenance_session metadata =
  match metadata with
  | Some fields -> List.assoc_opt maintenance_metadata_key fields = Some (Json.Bool true)
  | None -> false

let transcript ~title ~directory messages =
  let lines =
    List.filter_map
      (function
        | Message.User message -> Some ("user: " ^ cut message.text)
        | Message.Assistant message ->
            let text =
              message.content
              |> List.filter_map (function
                   | Message.Text { text; _ } -> Some text
                   | _ -> None)
              |> String.concat ""
            in
            if text = "" then None else Some ("assistant: " ^ cut text)
        | _ -> None)
      messages
  in
  if not (List.exists (fun line -> String.starts_with ~prefix:"user: " line) lines)
  then ""
  else
    let body = String.concat "\n" lines in
    let body =
      if utf16_length body > session_limit then utf16_suffix body session_limit
      else body
    in
    let quote value =
      String.map (fun c -> if c = '"' then '\'' else c) value
    in
    "<conversation title=\"" ^ quote title ^ "\" directory=\""
    ^ quote directory ^ "\">\n" ^ body ^ "\n</conversation>"

type session_info = {
  id : string;
  title : string option;
  directory : string;
  updated_ms : int64;
  metadata : (string * Json.t) list option;
  archived : bool;
}

type deps = {
  storage_get : string -> Json.t option;
  storage_set : string -> Json.t -> unit;
  list_sessions : unit -> session_info list;
  context : string -> Message.t list option;
  get_session : string -> session_info option;
  create_session :
    title:string ->
    directory:string ->
    metadata:(string * Json.t) list ->
    string;
  archive_session : string -> unit;
  prompt : session_id:string -> text:string -> unit;
}

(* Serializes maintenance across concurrently active locations
   sharing one personal workspace. Plugin setup must not take
   this lock. *)
let locks : (string, Mutex.t) Hashtbl.t = Hashtbl.create 4
let locks_mutex = Mutex.create ()

let lock_for directory =
  Mutex.lock locks_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock locks_mutex)
    (fun () ->
      match Hashtbl.find_opt locks directory with
      | Some lock -> lock
      | None ->
          let lock = Mutex.create () in
          Hashtbl.replace locks directory lock;
          lock)

let collect deps ~since ~exclude =
  deps.list_sessions ()
  |> List.filter (fun session ->
         Some session.id <> exclude
         && (not (is_maintenance_session session.metadata))
         && Int64.compare session.updated_ms since > 0)
  |> List.map (fun session ->
         match deps.context session.id with
         | None -> ""
         | Some messages ->
             transcript
               ~title:(Option.value session.title ~default:session.id)
               ~directory:session.directory messages)
  |> List.filter (fun section -> section <> "")
  |> List.fold_left
       (fun all section ->
         if utf16_length all + utf16_length section > total_limit then all
         else all ^ section ^ "\n\n")
       ""
  |> String.trim

let prepare_maintenance_session deps ~home pending =
  match pending with
  | Some pending -> (
      match deps.get_session pending with
      | Some found ->
          if not found.archived then deps.archive_session pending;
          found.id
      | None ->
          let created =
            deps.create_session ~title:"Memory maintenance" ~directory:home
              ~metadata:[ (maintenance_metadata_key, Json.Bool true) ]
          in
          deps.archive_session created;
          created)
  | None ->
      let created =
        deps.create_session ~title:"Memory maintenance" ~directory:home
          ~metadata:[ (maintenance_metadata_key, Json.Bool true) ]
      in
      deps.archive_session created;
      created

let run_maintenance deps ~directory ~skills ~home ~now_ms =
  let lock = lock_for directory in
  Mutex.lock lock;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock lock)
    (fun () ->
      match state_of_json (deps.storage_get state_key) with
      | None ->
          (* The first run only marks where to start. *)
          deps.storage_set state_key
            (state_to_json { session = None; pending = None; last = now_ms })
      | Some state ->
          if Int64.compare (Int64.sub now_ms state.last) day_ms < 0 then ()
          else
            let transcripts =
              collect deps ~since:state.last ~exclude:state.session
            in
            if transcripts = "" then
              deps.storage_set state_key
                (state_to_json { state with last = now_ms })
            else begin
              let session =
                prepare_maintenance_session deps ~home state.pending
              in
              (* Remember an unprompted session without advancing
                 [last] so repeated prompt failures don't orphan
                 sessions. *)
              if state.pending <> Some session then
                deps.storage_set state_key
                  (state_to_json { state with pending = Some session });
              deps.prompt ~session_id:session
                ~text:(maintenance_prompt ~directory ~skills ~transcripts);
              (* Commit the watermark and clear pending only after
                 the prompt is accepted. *)
              deps.storage_set state_key
                (state_to_json
                   { session = Some session; pending = None; last = now_ms })
            end)

(* /memory on|off|status: user-requested addition (2026-12-23);
   upstream v2.6.6 has no such slash command. Persists
   experimental.home_memory in the global config; the caller
   applies the runtime toggle immediately. *)
type command = On | Off | Status | Usage

let parse_command args =
  match String.lowercase_ascii (String.trim args) with
  | "on" | "enable" | "enabled" | "true" -> On
  | "off" | "disable" | "disabled" | "false" -> Off
  | "" | "status" -> Status
  | _ -> Usage

let usage = "Usage: /memory on|off|status"

let status_message enabled =
  "Global memory (home-memory) is " ^ (if enabled then "on" else "off")
  ^ ". /memory on|off to change."

let set_enabled enabled =
  Config_update.update
    (Json.Object
       [ ( "experimental",
           Json.Object [ ("home_memory", Json.Bool enabled) ] ) ])
