(* attention.ts + audio.ts + context/attention.tsx +
   feature-plugins/system/notifications.ts (upstream v2.6.6):
   desktop notification + attention sound decisions, and the
   built-in notifications feature plugin's event state machine.
   The renderer/audio executors are injectable exactly like the
   original's AttentionRenderer/audio parameters; the defaults
   emit the terminal notification sequence and play the sound
   file (configured override first, then the bundled mp3)
   through the platform player. *)

type focus = Unknown | Focused | Blurred
type when_ = Always | When_focused | When_blurred

type sound_name =
  | Default
  | Question
  | Permission
  | Error
  | Done
  | Subagent_done

let sound_name_to_string = function
  | Default -> "default"
  | Question -> "question"
  | Permission -> "permission"
  | Error -> "error"
  | Done -> "done"
  | Subagent_done -> "subagent_done"

(* Config.AttentionSoundName literal check (attention.ts
   Schema.is): an unknown plugin-supplied name plays "default". *)
let sound_name_of_string = function
  | "default" -> Some Default
  | "question" -> Some Question
  | "permission" -> Some Permission
  | "error" -> Some Error
  | "done" -> Some Done
  | "subagent_done" -> Some Subagent_done
  | _ -> None

(* BUILTIN_SOUNDS (attention-sounds.bun.ts file imports) *)
let builtin_sound_file = function
  | Default | Done -> "bip-bop-01.mp3"
  | Question -> "bip-bop-03.mp3"
  | Permission -> "staplebops-06.mp3"
  | Error -> "nope-03.mp3"
  | Subagent_done -> "yup-01.mp3"

(* config/index.tsx resolve(): attention defaults *)
type config = {
  notifications : bool;
  sound : bool;
  volume : float;
  sound_pack : string;
  sounds : (string * string) list; (* name -> override path *)
}

let default_config =
  {
    notifications = false;
    sound = false;
    volume = 0.4;
    sound_pack = "opencode.default";
    sounds = [];
  }

let config_of_json json =
  let attention =
    match Json.find "attention" json with
    | Some (Json.Object _ as value) -> value
    | _ -> Json.Object []
  in
  let bool_field name default =
    match Json.find name attention with
    | Some (Json.Bool value) -> value
    | _ -> default
  in
  {
    notifications = bool_field "notifications" false;
    sound = bool_field "sound" false;
    volume =
      (match Json.find "volume" attention with
       | Some (Json.Number raw) ->
           Option.value (float_of_string_opt raw) ~default:0.4
       | _ -> 0.4);
    sound_pack =
      (match Json.find "sound_pack" attention with
       | Some (Json.String value) -> value
       | _ -> "opencode.default");
    sounds =
      (match Json.find "sounds" attention with
       | Some (Json.Object entries) ->
           List.filter_map
             (fun (name, value) ->
               match value with
               | Json.String path -> Some (name, path)
               | _ -> None)
             entries
       | _ -> []);
  }

(* --- normalizeText / clampVolume / focusSkip --- *)

let default_title = "OpenCode"
let title_limit = 80
let message_limit = 240

(* Decode one UTF-8 code point at [i]: (codepoint, width).
   Invalid bytes decode as their byte value, width 1. *)
let decode_utf8 text i =
  let byte = Char.code text.[i] in
  let cont j =
    if i + j < String.length text then
      let b = Char.code text.[i + j] in
      if b land 0xc0 = 0x80 then Some (b land 0x3f) else None
    else None
  in
  if byte < 0x80 then (byte, 1)
  else if byte < 0xe0 then
    match cont 1 with
    | Some b -> (((byte land 0x1f) lsl 6) lor b, 2)
    | None -> (byte, 1)
  else if byte < 0xf0 then
    match (cont 1, cont 2) with
    | Some b, Some c -> (((byte land 0x0f) lsl 12) lor (b lsl 6) lor c, 3)
    | _ -> (byte, 1)
  else
    match (cont 1, cont 2, cont 3) with
    | Some b, Some c, Some d ->
        (((byte land 0x07) lsl 18) lor (b lsl 12) lor (c lsl 6) lor d, 4)
    | _ -> (byte, 1)

let codepoints text =
  let rec go i acc =
    if i >= String.length text then List.rev acc
    else
      let cp, width = decode_utf8 text i in
      go (i + width) ((cp, String.sub text i width) :: acc)
  in
  go 0 []

(* strip-ansi: CSI/OSC/DCS/APC/PM/SOS sequences and single-char
   escapes are removed, the rest of the text is kept. *)
let strip_ansi text =
  let n = String.length text in
  let buf = Buffer.create n in
  let rec go i =
    if i < n then
      if text.[i] = '\027' && i + 1 < n then
        match text.[i + 1] with
        | '[' ->
            let rec scan j =
              if j >= n then n
              else
                let c = Char.code text.[j] in
                if c >= 0x40 && c <= 0x7e then j + 1 else scan (j + 1)
            in
            go (scan (i + 2))
        | ']' | 'P' | 'X' | '^' | '_' ->
            let rec scan j =
              if j >= n then n
              else if text.[j] = '\007' && text.[i + 1] = ']' then j + 1
              else if text.[j] = '\027' && j + 1 < n && text.[j + 1] = '\\'
              then j + 2
              else scan (j + 1)
            in
            go (scan (i + 2))
        | _ -> go (i + 2)
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* JS String.trim whitespace (White_Space + line terminators +
   BOM), by code point. *)
let is_js_space cp =
  List.mem cp
    [
      0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0xa0; 0x1680; 0x2000; 0x2001;
      0x2002; 0x2003; 0x2004; 0x2005; 0x2006; 0x2007; 0x2008; 0x2009;
      0x200a; 0x2028; 0x2029; 0x202f; 0x205f; 0x3000; 0xfeff;
    ]

let normalize_text input ~fallback ~limit =
  let text = strip_ansi (Option.value input ~default:"") in
  (* /[ \t]*[\r\n]+[ \t]*\/g -> " " *)
  let collapsed =
    let n = String.length text in
    let buf = Buffer.create n in
    let rec go i =
      if i < n then
        let c = text.[i] in
        if c = ' ' || c = '\t' || c = '\r' || c = '\n' then begin
          let rec scan j seen_newline =
            if j < n
               && (text.[j] = ' ' || text.[j] = '\t' || text.[j] = '\r'
                  || text.[j] = '\n')
            then
              scan (j + 1) (seen_newline || text.[j] = '\r' || text.[j] = '\n')
            else (j, seen_newline)
          in
          let j, seen_newline = scan i false in
          if seen_newline then begin
            Buffer.add_char buf ' ';
            go j
          end
          else begin
            Buffer.add_substring buf text i (j - i);
            go j
          end
        end
        else begin
          Buffer.add_char buf c;
          go (i + 1)
        end
    in
    go 0;
    Buffer.contents buf
  in
  (* /[\u0000-\u0009\u000B\u000C\u000E-\u001F\u007F-\u009F]/g -> "" *)
  let stripped =
    codepoints collapsed
    |> List.filter (fun (cp, _) ->
           not
             (cp <= 0x09 || cp = 0x0b || cp = 0x0c
             || (cp >= 0x0e && cp <= 0x1f)
             || (cp >= 0x7f && cp <= 0x9f)))
  in
  let rec drop_spaces = function
    | (cp, _) :: rest when is_js_space cp -> drop_spaces rest
    | list -> list
  in
  let trimmed =
    stripped |> drop_spaces |> List.rev |> drop_spaces |> List.rev
  in
  let normalized =
    if trimmed = [] then codepoints fallback else trimmed
  in
  normalized
  |> List.filteri (fun i _ -> i < limit)
  |> List.map snd |> String.concat ""

let clamp_volume volume =
  if not (Float.is_finite volume) then 0.
  else Float.min 1. (Float.max 0. volume)

type skip_reason =
  | Attention_disabled
  | Renderer_destroyed
  | Empty_message
  | Focus_unknown
  | Focused
  | Blurred

let skip_reason_to_string = function
  | Attention_disabled -> "attention_disabled"
  | Renderer_destroyed -> "renderer_destroyed"
  | Empty_message -> "empty_message"
  | Focus_unknown -> "focus_unknown"
  | Focused -> "focused"
  | Blurred -> "blurred"

let focus_skip when_ focus =
  match when_ with
  | Always -> None
  | When_blurred | When_focused -> (
      match focus with
      | Unknown -> Some Focus_unknown
      | Focused -> if when_ = When_blurred then Some Focused else None
      | Blurred -> if when_ = When_focused then Some Blurred else None)

(* AttentionNotifyOptions: notification/sound are each
   false | true | { when, ... } in the plugin API; [None] here is
   the absent/true form, [Some false] the explicit false. *)
type request = {
  title : string option;
  message : string;
  notification : (bool * when_) option;
  (* (enabled, when); None = absent *)
  sound : (bool * when_ * string option * float option) option;
  (* (enabled, when, name, volume); None = absent *)
}

let request ?title ?notification ?sound message =
  { title; message; notification; sound }

type result = {
  ok : bool;
  notification : bool;
  sound : bool;
  skipped : skip_reason option;
}

let skipped reason =
  { ok = false; notification = false; sound = false; skipped = Some reason }

(* soundVolume(): None = no sound at all *)
let sound_volume (config : config) (request : request) =
  if not config.sound then None
  else
    match request.sound with
    | Some (false, _, _, _) -> None
    | None | Some (true, _, _, None) -> Some (clamp_volume config.volume)
    | Some (true, _, _, Some volume) -> Some (clamp_volume volume)

(* soundCandidates(): configured override first, then builtin,
   deduplicated. The builtin entry is its file name; the player
   resolves it to the bundled bytes. *)
let sound_candidates (config : config) name =
  let override =
    List.assoc_opt (sound_name_to_string name) config.sounds
  in
  let candidates =
    (match override with Some path -> [ path ] | None -> [])
    @ [ builtin_sound_file name ]
  in
  List.fold_left
    (fun acc item -> if List.mem item acc then acc else acc @ [ item ])
    [] candidates

(* createTuiAttention().notify with injected renderer/audio.
   [trigger message title] is renderer.triggerNotification;
   [play name volume] is playSound over the candidates. *)
let notify ?(disposed = false) ~config ~focus ~trigger ~play request =
  try
    if (not config.notifications) && not config.sound then
      skipped Attention_disabled
    else if disposed then skipped Renderer_destroyed
    else
      let message =
        normalize_text (Some request.message) ~fallback:""
          ~limit:message_limit
      in
      if message = "" then skipped Empty_message
      else
        let notification_when =
          match request.notification with
          | Some (true, when_) -> when_
          | _ -> When_blurred
        in
        let notification_skip = focus_skip notification_when focus in
        let notification_requested =
          config.notifications
          &&
          match request.notification with
          | Some (false, _) -> false
          | _ -> true
        in
        let notification =
          if notification_requested && notification_skip = None then
            try
              trigger message
                (normalize_text request.title ~fallback:default_title
                   ~limit:title_limit)
            with _ -> false
          else false
        in
        let volume = sound_volume config request in
        let sound_when, sound_name =
          match request.sound with
          | Some (true, when_, name, _) ->
              ( when_,
                match Option.bind name sound_name_of_string with
                | Some name -> name
                | None -> Default )
          | _ -> (Always, Default)
        in
        let sound_skip =
          match volume with
          | None -> None
          | Some _ -> focus_skip sound_when focus
        in
        let sound =
          match (volume, sound_skip) with
          | Some volume, None -> ( try play sound_name volume with _ -> false)
          | _ -> false
        in
        if (not notification) && not sound then
          match (notification_requested, notification_skip, sound_skip) with
          | true, Some reason, _ -> skipped reason
          | _, _, Some reason -> skipped reason
          | _ -> { ok = false; notification; sound; skipped = None }
        else { ok = notification || sound; notification; sound; skipped = None }
  with _ -> { ok = false; notification = false; sound = false; skipped = None }

(* --- terminal notification executor --- *)

(* renderer.triggerNotification(message, title): the terminal's
   desktop-notification escape. OSC 9 (iTerm2/Ghostty), OSC 777
   (WezTerm/urxvt), OSC 99 (kitty) by TERM_PROGRAM/TERM; OSC 9
   elsewhere. Title/message are already normalized (no controls,
   so no sequence injection). *)
let notification_sequence ?(env = Sys.getenv_opt) ~message ~title () =
  let program = Option.value (env "TERM_PROGRAM") ~default:"" in
  let term = Option.value (env "TERM") ~default:"" in
  let contains haystack needle =
    let h = String.length haystack and n = String.length needle in
    let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
    n = 0 || go 0
  in
  if contains program "kitty" || contains term "kitty" then
    "\027]99;i=opencode:d=0;" ^ title ^ "\027\\"
    ^ "\027]99;i=opencode:p=body;" ^ message ^ "\027\\"
  else if contains program "WezTerm" || contains term "rxvt" then
    "\027]777;notify;" ^ title ^ ";" ^ message ^ "\007"
  else "\027]9;" ^ title ^ ": " ^ message ^ "\007"

let trigger_notification ~message ~title =
  if not (Unix.isatty Unix.stdout) then false
  else begin
    Tui_notty.write_stdout (notification_sequence ~message ~title ());
    true
  end

(* --- audio executor (audio.ts: load once, cache, play) --- *)

let base64_decode text =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let buf = Buffer.create (String.length text * 3 / 4) in
  let acc = ref 0 and bits = ref 0 in
  String.iter
    (fun c ->
      let v = value c in
      if v >= 0 then begin
        acc := (!acc lsl 6) lor v;
        bits := !bits + 6;
        if !bits >= 8 then begin
          bits := !bits - 8;
          Buffer.add_char buf (Char.chr ((!acc lsr !bits) land 0xff))
        end
      end)
    text;
  Buffer.contents buf

(* sounds cache: candidate -> materialized file path option.
   A configured override is used in place; a builtin is decoded
   to a temp file once (audio.ts caches the loaded sound). *)
let sound_files : (string, string option) Hashtbl.t = Hashtbl.create 8

let materialize candidate =
  match Hashtbl.find_opt sound_files candidate with
  | Some path -> path
  | None ->
      let path =
        if Sys.file_exists candidate then Some candidate
        else
          match Tui_attention_sounds.builtin candidate with
          | None -> None
          | Some encoded -> (
              try
                let dir =
                  Filename.concat (Filename.get_temp_dir_name ())
                    "opencode-attention-sounds"
                in
                (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
                let path = Filename.concat dir candidate in
                if not (Sys.file_exists path) then begin
                  let channel = open_out_bin path in
                  Fun.protect
                    ~finally:(fun () -> close_out_noerr channel)
                    (fun () -> output_string channel (base64_decode encoded))
                end;
                Some path
              with _ -> None)
      in
      Hashtbl.replace sound_files candidate path;
      path

(* Platform players for an mp3/wav file at [volume] 0..1, in
   preference order. Each argv is spawned detached; a missing
   player falls through to the next (playSound candidate loop). *)
let player_argv ~volume path =
  let percent = int_of_float (Float.round (volume *. 100.)) in
  [
    [| "afplay"; "-v"; Printf.sprintf "%g" volume; path |];
    [|
      "ffplay"; "-nodisp"; "-autoexit"; "-loglevel"; "quiet"; "-volume";
      string_of_int percent; path;
    |];
    [| "mpv"; "--no-video"; "--really-quiet";
       "--volume=" ^ string_of_int percent; path |];
    [| "mpg123"; "-q"; "-f"; string_of_int (int_of_float (volume *. 32768.)); path |];
    [| "cvlc"; "--play-and-exit"; "--quiet";
       "--gain=" ^ Printf.sprintf "%g" volume; path |];
    [| "paplay"; "--volume=" ^ string_of_int (int_of_float (volume *. 65536.)); path |];
    [| "aplay"; "-q"; path |];
    [|
      "powershell.exe"; "-NoProfile"; "-Command";
      "Add-Type -AssemblyName presentationCore; "
      ^ "$p=New-Object System.Windows.Media.MediaPlayer; "
      ^ Printf.sprintf "$p.Volume=%g; " volume
      ^ "$p.Open([uri]'" ^ path ^ "'); $p.Play(); Start-Sleep -Seconds 3";
    |];
  ]

let command_exists name =
  let path = try Sys.getenv "PATH" with Not_found -> "" in
  String.split_on_char Platform.path_delimiter path
  |> List.exists (fun dir ->
         dir <> ""
         && Sys.file_exists
              (Filename.concat dir (name ^ Platform.exe_suffix)))

(* playSound(): first candidate that loads and starts wins. *)
let play_sound ~config name volume =
  let rec try_candidates = function
    | [] -> false
    | candidate :: rest -> (
        match materialize candidate with
        | None -> try_candidates rest
        | Some path ->
            let rec try_players = function
              | [] -> false
              | argv :: rest ->
                  if not (command_exists argv.(0)) then try_players rest
                  else
                    try
                      let devnull =
                        Unix.openfile Platform.Process.devnull_path
                          [ Unix.O_WRONLY; Unix.O_CLOEXEC ] 0o600
                      in
                      Fun.protect
                        ~finally:(fun () ->
                          try Unix.close devnull with _ -> ())
                        (fun () ->
                          ignore
                            (Platform.Process.spawn ~prog:argv.(0) ~argv
                               ~stdin:devnull ~stdout:devnull ~stderr:devnull
                               ());
                          true)
                    with _ -> try_players rest
            in
            if try_players (player_argv ~volume path) then true
            else try_candidates rest)
  in
  try try_candidates (sound_candidates config name) with _ -> false

(* audio.ts dispose(): drop the loaded-sound cache. *)
let dispose_audio () = Hashtbl.clear sound_files

(* --- feature-plugins/system/notifications.ts --- *)

type session_info = { title : string option; parent_id : string option }

type event =
  | Form_created of { id : string; session_id : string; title : string }
  | Form_replied of string
  | Form_cancelled of string
  | Permission_asked of { id : string; session_id : string }
  | Permission_replied of string
  | Execution_started of string
  | Execution_succeeded of string
  | Execution_interrupted of string
  | Execution_failed of {
      session_id : string;
      error_type : string;
      message : string;
    }

type notifications_state = {
  errored : string list;
  terminal : string list;
  forms : string list;
  permissions : string list;
}

let notifications_empty =
  { errored = []; terminal = []; forms = []; permissions = [] }

(* What one event emits: attention requests plus the
   session-failed toast (title, message, session_id). *)
type emission = {
  requests : request list;
  toast : (string * string * string) option;
}

let no_emission = { requests = []; toast = None }

let free_limit_types =
  [ "provider.free-limit"; "provider.go-limit"; "provider.go-access" ]

(* notify(): subagents get sound only, never a desktop
   notification; title falls back to the session title. *)
let plugin_request ~session ~message ~sound ~title =
  let is_subagent =
    match session with Some info -> info.parent_id <> None | None -> false
  in
  {
    title =
      (match title with
       | Some _ as title -> title
       | None -> Option.bind session (fun info -> info.title));
    message;
    notification = Some ((not is_subagent), When_blurred);
    sound = Some (true, Always, Some (sound_name_to_string sound), None);
  }

(* One notifications.ts event. [session_of] is
   context.data.session.get; [has_running_child] is the
   direct-children check on execution.succeeded. *)
let notifications_step state ~session_of ~has_running_child event =
  let add list id = if List.mem id list then list else id :: list in
  let remove list id = List.filter (fun item -> item <> id) list in
  let ended state session_id =
    if List.mem session_id state.terminal then (state, no_emission)
    else
      let state = { state with terminal = add state.terminal session_id } in
      if List.mem session_id state.errored then
        ({ state with errored = remove state.errored session_id }, no_emission)
      else
        let session = session_of session_id in
        let sound =
          match session with
          | Some info when info.parent_id <> None -> Subagent_done
          | _ -> Done
        in
        ( state,
          {
            requests =
              [
                plugin_request ~session ~message:"Session done" ~sound
                  ~title:None;
              ];
            toast = None;
          } )
  in
  match event with
  | Form_created { id; session_id; title } ->
      if List.mem id state.forms then (state, no_emission)
      else
        ( { state with forms = add state.forms id },
          {
            requests =
              [
                plugin_request ~session:(session_of session_id)
                  ~message:"Input needs response" ~sound:Question
                  ~title:(Some title);
              ];
            toast = None;
          } )
  | Form_replied id | Form_cancelled id ->
      ({ state with forms = remove state.forms id }, no_emission)
  | Permission_asked { id; session_id } ->
      if List.mem id state.permissions then (state, no_emission)
      else
        ( { state with permissions = add state.permissions id },
          {
            requests =
              [
                plugin_request ~session:(session_of session_id)
                  ~message:"Permission needs input" ~sound:Permission
                  ~title:None;
              ];
            toast = None;
          } )
  | Permission_replied id ->
      ({ state with permissions = remove state.permissions id }, no_emission)
  | Execution_started session_id ->
      ( {
          state with
          errored = remove state.errored session_id;
          terminal = remove state.terminal session_id;
        },
        no_emission )
  | Execution_succeeded session_id ->
      let session = session_of session_id in
      let is_subagent =
        match session with
        | Some info -> info.parent_id <> None
        | None -> false
      in
      if (not is_subagent) && has_running_child session_id then
        (state, no_emission)
      else ended state session_id
  | Execution_interrupted session_id -> ended state session_id
  | Execution_failed { session_id; error_type; message } ->
      if List.mem session_id state.terminal then (state, no_emission)
      else if List.mem session_id state.errored then ended state session_id
      else
        let state = { state with errored = add state.errored session_id } in
        let emission =
          if List.mem error_type free_limit_types then no_emission
          else
            {
              requests =
                [
                  plugin_request ~session:(session_of session_id) ~message
                    ~sound:Error ~title:None;
                ];
              toast = Some ("Session failed", message, session_id);
            }
        in
        let state, ended_emission = ended state session_id in
        ( state,
          {
            requests = emission.requests @ ended_emission.requests;
            toast =
              (match emission.toast with
               | Some _ as toast -> toast
               | None -> ended_emission.toast);
          } )
