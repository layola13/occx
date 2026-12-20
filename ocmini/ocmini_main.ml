(* ocmini: standalone minimal program (like sqrequest, separate
   from occ; occ untouched). Complete minimal stack in one process:
   waterfall + input box, rule-based voice-rehearsal commands,
   error explanations, local session file, minimal provider call
   (configured/free models only, no full catalog) over sqrequest's
   TLS linked in-process, and core tools (shell/read/write/edit).
   Memory target: RSS <= 8M. *)

module J = Ocmini_lib.Ocmini_json

type entry_kind = User | Assistant | System

type msg = { role : string; content : J.t }

type state = {
  mutable model_id : string;
  mutable agent : string;
  mutable history : msg list; (* chronological *)
  mutable entries : (entry_kind * string) list;
  mutable input : string;
  session_id : string;
}

let add_entry st kind text = st.entries <- st.entries @ [ (kind, text) ]
let status_line st =
  Printf.sprintf "opencode/%s · %s · %s" st.model_id st.agent (Sys.getcwd ())

(* --- free/configured models (no full catalog) --- *)

let free_models =
  [
    ("iceman-free", "Iceman Free");
    ("muse-ember-1.1-free", "Muse Ember 1.1 Free");
    ("big-pickle", "Big Pickle");
    ("deepseek-v4.1-flash-free", "DeepSeek V4.1 Flash Free");
    ("muse-spark-1.3-contributor-free", "Muse Spark 1.3 Contributor Free");
  ]

let candidates () =
  List.map
    (fun (id, name) ->
      { Ocmini_lib.Ocmini_cmd.provider_id = "opencode"; model_id = id; name })
    free_models

let home () = try Sys.getenv "HOME" with Not_found -> "/tmp"

let config_model () =
  (* OCMINI_MODEL / OPENCODE_MODEL env, else ~/.config/opencode/
     opencode.json "model": "provider/id" (minimal scrape). *)
  let from_env =
    match Sys.getenv_opt "OCMINI_MODEL" with
    | Some m when String.trim m <> "" -> Some m
    | _ -> None
  in
  let raw =
    match from_env with
    | Some _ as m -> m
    | None -> (
        let path =
          Filename.concat (home ()) ".config/opencode/opencode.json"
        in
        try
          let ic = open_in path in
          let s = really_input_string ic (in_channel_length ic) in
          close_in ic;
          match J.parse_opt s with
          | Some json -> (
              match J.field "model" json with
              | Some (J.Str m) -> Some m
              | _ -> None)
          | None -> None
        with _ -> None)
  in
  match raw with
  | None -> "iceman-free"
  | Some m -> (
      match String.rindex_opt m '/' with
      | Some i -> String.sub m (i + 1) (String.length m - i - 1)
      | None -> m)

(* --- local session file --- *)

let session_path () =
  let dir = Filename.concat (home ()) ".local/share/ocmini" in
  (try Unix.mkdir (Filename.concat (home ()) ".local") 0o755 with _ -> ());
  (try Unix.mkdir (Filename.concat (home ()) ".local/share") 0o755
   with _ -> ());
  (try Unix.mkdir dir 0o755 with _ -> ());
  Filename.concat dir "session.json"

let save_session st =
  try
    let json =
      J.Obj
        [
          ("model", J.Str st.model_id);
          ("agent", J.Str st.agent);
          ("cwd", J.Str (Sys.getcwd ()));
          ( "history",
            J.Arr
              (List.map
                 (fun m ->
                   J.Obj [ ("role", J.Str m.role); ("content", m.content) ])
                 st.history) );
        ]
    in
    let oc = open_out (session_path ()) in
    output_string oc (J.to_string json);
    close_out oc
  with _ -> ()

let load_session st =
  try
    let ic = open_in (session_path ()) in
    let s = really_input_string ic (in_channel_length ic) in
    close_in ic;
    match J.parse_opt s with
    | Some json ->
        (match J.field "history" json with
         | Some (J.Arr items) ->
             st.history <-
               List.filter_map
                 (fun item ->
                   match (J.field "role" item, J.field "content" item) with
                   | Some (J.Str role), Some content ->
                       Some { role; content }
                   | _ -> None)
                 items
         | _ -> ())
    | None -> ()
  with _ -> ()

(* --- rendering --- *)

let codepoints s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      let c = Char.code s.[i] in
      let len = if c < 0x80 then 1 else if c < 0xe0 then 2 else if c < 0xf0 then 3 else 4 in
      let len = min len (String.length s - i) in
      go (i + len) (String.sub s i len :: acc)
  in
  go 0 []

let terminal_size () =
  let cols =
    match Sys.getenv_opt "COLUMNS" with
    | Some v -> int_of_string_opt v
    | None -> None
  in
  let rows =
    match Sys.getenv_opt "LINES" with
    | Some v -> int_of_string_opt v
    | None -> None
  in
  match (cols, rows) with
  | Some c, Some r -> (c, r)
  | _ -> (
      (* ioctl TIOCGWINSZ via stty fallback: use escape query is
         unreliable; default 80x24, tmux sets COLUMNS/LINES only
         sometimes -- query with tput through env of tty size file *)
      try
        let ic =
          Unix.open_process_in "stty size < /dev/tty 2>/dev/null"
        in
        let line = input_line ic in
        ignore (Unix.close_process_in ic);
        match String.split_on_char ' ' (String.trim line) with
        | [ r; c ] -> (int_of_string c, int_of_string r)
        | _ -> (80, 24)
      with _ -> (80, 24))

let wrap width text =
  if width <= 4 then [ text ]
  else
    let lines = ref [] in
    List.iter
      (fun para ->
        let rec chunk cur n = function
          | [] -> lines := String.concat "" (List.rev cur) :: !lines
          | cp :: rest ->
              let w = if String.length cp = 1 then 1 else 2 in
              if n + w > width && cur <> [] then begin
                lines := String.concat "" (List.rev cur) :: !lines;
                chunk [ cp ] w rest
              end
              else chunk (cp :: cur) (n + w) rest
        in
        chunk [] 0 (codepoints para))
      (String.split_on_char '\n' text);
    List.rev !lines

let render st =
  let width, height = terminal_size () in
  let width = max 20 width in
  let body =
    List.concat_map
      (fun (kind, text) ->
        let prefix =
          match kind with User -> "> " | Assistant -> "" | System -> "· "
        in
        wrap (width - 2) text
        |> List.mapi (fun i line -> (if i = 0 then prefix else "  ") ^ line))
      st.entries
  in
  let avail = max 1 (height - 3) in
  let body =
    let n = List.length body in
    if n <= avail then body
    else
      let rec drop k = function
        | [] -> []
        | _ :: rest when k > 0 -> drop (k - 1) rest
        | xs -> xs
      in
      drop (n - avail) body
  in
  let buf = Buffer.create 2048 in
  Buffer.add_string buf "\027[H\027[2J";
  List.iter
    (fun line ->
      Buffer.add_string buf line;
      Buffer.add_string buf "\r\n")
    body;
  for _ = List.length body + 1 to avail do
    Buffer.add_string buf "\r\n"
  done;
  Buffer.add_string buf "\027[2m";
  Buffer.add_string buf (status_line st);
  Buffer.add_string buf "\027[0m\r\n> ";
  Buffer.add_string buf st.input;
  print_string (Buffer.contents buf);
  flush stdout

(* --- input --- *)

type key = Char of string | Enter | Backspace | Ctrl_c | Ctrl_d | Other

let read_key () =
  let buf = Bytes.create 1 in
  let n = Unix.read Unix.stdin buf 0 1 in
  if n = 0 then Ctrl_d
  else
    match Bytes.get buf 0 with
    | '\r' | '\n' -> Enter
    | '\003' -> Ctrl_c
    | '\004' -> Ctrl_d
    | '\127' | '\008' -> Backspace
    | '\027' ->
        let b = Bytes.create 8 in
        ignore (Unix.read Unix.stdin b 0 8);
        Other
    | c when Char.code c < 0x80 -> Char (String.make 1 c)
    | c ->
        let len =
          let code = Char.code c in
          if code < 0xe0 then 2 else if code < 0xf0 then 3 else 4
        in
        let rest = Bytes.create (len - 1) in
        let got = Unix.read Unix.stdin rest 0 (len - 1) in
        Char (String.make 1 c ^ Bytes.sub_string rest 0 got)

let drop_last_cp s =
  match List.rev (codepoints s) with
  | [] -> ""
  | _ :: rest -> String.concat "" (List.rev rest)

let ask_yes st what =
  add_entry st System (what ^ " — 按 y 允许，其他键拒绝");
  render st;
  match read_key () with Char ("y" | "Y") -> true | _ -> false

(* --- tools --- *)

let tool_schemas =
  let fn name desc props required =
    J.Obj
      [
        ("type", J.Str "function");
        ( "function",
          J.Obj
            [
              ("name", J.Str name);
              ("description", J.Str desc);
              ( "parameters",
                J.Obj
                  [
                    ("type", J.Str "object");
                    ("properties", props);
                    ( "required",
                      J.Arr (List.map (fun r -> J.Str r) required) );
                  ] );
            ] );
      ]
  in
  let str_prop desc =
    J.Obj [ ("type", J.Str "string"); ("description", J.Str desc) ]
  in
  [
    fn "shell" "Run a shell command, return stdout+stderr and exit code"
      (J.Obj [ ("command", str_prop "command to run") ])
      [ "command" ];
    fn "read" "Read a text file"
      (J.Obj [ ("path", str_prop "file path") ])
      [ "path" ];
    fn "write" "Write a text file (overwrite)"
      (J.Obj
         [
           ("path", str_prop "file path");
           ("content", str_prop "file content");
         ])
      [ "path"; "content" ];
    fn "edit" "Replace exact text in a file"
      (J.Obj
         [
           ("path", str_prop "file path");
           ("old", str_prop "exact text to replace");
           ("new", str_prop "replacement text");
         ])
      [ "path"; "old"; "new" ];
  ]

let run_tool st name args =
  let get k =
    match J.field k args with Some (J.Str s) -> s | _ -> ""
  in
  try
    match name with
    | "shell" ->
        let cmd = get "command" in
        if not (ask_yes st ("运行命令：" ^ cmd)) then "用户拒绝了这次命令"
        else begin
          let ic =
            Unix.open_process_in (cmd ^ " 2>&1; echo __EXIT__$?")
          in
          let buf = Buffer.create 1024 in
          (try
             while Buffer.length buf < 30000 do
               Buffer.add_string buf (input_line ic);
               Buffer.add_char buf '\n'
             done
           with End_of_file -> ());
          ignore (Unix.close_process_in ic);
          Buffer.contents buf
        end
    | "read" ->
        let path = get "path" in
        let ic = open_in path in
        let len = min (in_channel_length ic) 30000 in
        let s = really_input_string ic len in
        close_in ic;
        s
    | "write" ->
        let path = get "path" in
        if not (ask_yes st ("写入文件：" ^ path)) then "用户拒绝了这次写入"
        else begin
          let oc = open_out path in
          output_string oc (get "content");
          close_out oc;
          "已写入 " ^ path
        end
    | "edit" ->
        let path = get "path" in
        if not (ask_yes st ("编辑文件：" ^ path)) then "用户拒绝了这次编辑"
        else begin
          let ic = open_in path in
          let s = really_input_string ic (in_channel_length ic) in
          close_in ic;
          let old = get "old" in
          let n = String.length s and m = String.length old in
          let rec find i =
            if i + m > n then None
            else if String.sub s i m = old then Some i
            else find (i + 1)
          in
          match find 0 with
          | None -> "错误：找不到要替换的文本"
          | Some i ->
              let out =
                String.sub s 0 i ^ get "new"
                ^ String.sub s (i + m) (n - i - m)
              in
              let oc = open_out path in
              output_string oc out;
              close_out oc;
              "已编辑 " ^ path
        end
    | _ -> "错误：未知工具 " ^ name
  with exn -> "错误：" ^ Printexc.to_string exn

(* --- provider call (OpenAI chat SSE over zen) --- *)

let system_prompt agent =
  "You are ocmini, a minimal coding assistant (agent: " ^ agent
  ^ "). Use tools when needed. Be concise."

let call_model st ~on_text =
  let messages =
    J.Arr
      (J.Obj
         [
           ("role", J.Str "system");
           ("content", J.Str (system_prompt st.agent));
         ]
      :: List.map
           (fun m ->
             match m.content with
             | J.Obj kvs when List.mem_assoc "tool_calls" kvs ->
                 J.Obj (("role", J.Str m.role) :: kvs)
             | J.Obj kvs when List.mem_assoc "tool_call_id" kvs ->
                 J.Obj (("role", J.Str m.role) :: kvs)
             | content ->
                 J.Obj [ ("role", J.Str m.role); ("content", content) ])
           st.history)
  in
  let body =
    J.to_string
      (J.Obj
         [
           ("model", J.Str st.model_id);
           ("messages", messages);
           ("tools", J.Arr tool_schemas);
           ("stream", J.Bool true);
         ])
  in
  let sid = st.session_id in
  let headers =
    [
      ("Content-Type", "application/json");
      ("Accept", "text/event-stream");
      ("Accept-Encoding", "identity");
      ("Authorization", "Bearer public");
      ("x-opencode-session-id", sid);
      ("x-session-affinity", sid);
      ("X-Session-Id", sid);
      ("User-Agent", "opencode/latest/2.5.1/cli");
      ("x-opencode-project", "global");
      ("x-opencode-session", sid);
      ("x-opencode-client", "cli");
    ]
  in
  let text_buf = Buffer.create 256 in
  let tool_calls = Hashtbl.create 4 in
  let tool_order = ref [] in
  let on_line line =
    if Ocmini_lib.Ocmini_cmd.starts_with line "data:" then begin
      let data =
        String.trim (String.sub line 5 (String.length line - 5))
      in
      if data <> "[DONE]" && data <> "" then
        match J.parse_opt data with
        | Some json -> (
            match J.field "choices" json with
            | Some (J.Arr (choice :: _)) -> (
                match J.field "delta" choice with
                | Some delta ->
                    (match J.field "content" delta with
                     | Some (J.Str t) when t <> "" ->
                         Buffer.add_string text_buf t;
                         on_text t
                     | _ -> ());
                    (match J.field "tool_calls" delta with
                     | Some (J.Arr calls) ->
                         List.iter
                           (fun call ->
                             let idx =
                               match J.field "index" call with
                               | Some (J.Num f) -> int_of_float f
                               | _ -> 0
                             in
                             let id, name, args =
                               match Hashtbl.find_opt tool_calls idx with
                               | Some v -> v
                               | None ->
                                   tool_order := idx :: !tool_order;
                                   ("", "", Buffer.create 64)
                             in
                             let id =
                               match J.field "id" call with
                               | Some (J.Str s) when s <> "" -> s
                               | _ -> id
                             in
                             let name, args =
                               match J.field "function" call with
                               | Some f ->
                                   let name =
                                     match J.field "name" f with
                                     | Some (J.Str s) when s <> "" -> s
                                     | _ -> name
                                   in
                                   (match J.field "arguments" f with
                                    | Some (J.Str s) ->
                                        Buffer.add_string args s
                                    | _ -> ());
                                   (name, args)
                               | None -> (name, args)
                             in
                             Hashtbl.replace tool_calls idx (id, name, args))
                           calls
                     | _ -> ())
                | None -> ())
            | _ -> ())
        | None -> ()
    end
  in
  match
    Ocmini_http.post_stream
      ~url:
        (match Sys.getenv_opt "OCMINI_BASE_URL" with
         | Some base when String.trim base <> "" ->
             String.trim base ^ "/chat/completions"
         | _ -> "https://opencode.ai/zen/v1/chat/completions")
      ~headers ~body
      ~on_line
  with
  | Error e -> Error e
  | Ok (status, tail) ->
      if status >= 400 then
        Error (Printf.sprintf "HTTP %d %s" status (String.trim tail))
      else
        let calls =
          List.rev !tool_order
          |> List.map (fun idx ->
                 let id, name, args = Hashtbl.find tool_calls idx in
                 (id, name, Buffer.contents args))
        in
        Ok (Buffer.contents text_buf, calls)

let rec run_turn st prompt depth =
  if depth = 0 then begin
    add_entry st User prompt;
    st.history <-
      st.history @ [ { role = "user"; content = J.Str prompt } ]
  end;
  let assistant_index = ref None in
  let shown = Buffer.create 256 in
  let last_paint = ref 0.0 in
  let on_text t =
    Buffer.add_string shown t;
    let now = Unix.gettimeofday () in
    if now -. !last_paint > 0.05 then begin
      last_paint := now;
      let text = Buffer.contents shown in
      (match !assistant_index with
       | None ->
           assistant_index := Some (List.length st.entries);
           add_entry st Assistant text
       | Some i ->
           st.entries <-
             List.mapi
               (fun j e -> if j = i then (Assistant, text) else e)
               st.entries);
      render st
    end
  in
  render st;
  match call_model st ~on_text with
  | Error e -> add_entry st System (Ocmini_lib.Ocmini_error.explain e)
  | Ok (text, calls) ->
      if text <> "" then begin
        on_text "";
        (* final paint *)
        let full = Buffer.contents shown in
        (match !assistant_index with
         | None -> add_entry st Assistant full
         | Some i ->
             st.entries <-
               List.mapi
                 (fun j e -> if j = i then (Assistant, full) else e)
                 st.entries)
      end;
      if calls = [] then
        st.history <-
          st.history @ [ { role = "assistant"; content = J.Str text } ]
      else begin
        let tool_calls_json =
          J.Arr
            (List.map
               (fun (id, name, args) ->
                 J.Obj
                   [
                     ("id", J.Str id);
                     ("type", J.Str "function");
                     ( "function",
                       J.Obj
                         [
                           ("name", J.Str name);
                           ("arguments", J.Str args);
                         ] );
                   ])
               calls)
        in
        st.history <-
          st.history
          @ [
              {
                role = "assistant";
                content =
                  J.Obj
                    [
                      ("content", J.Str text);
                      ("tool_calls", tool_calls_json);
                    ];
              };
            ];
        (* NOTE: history content shape for tool turns is flattened
           back below in call_model via content passthrough; the
           zen endpoint accepts the object form only in messages
           we construct -- see flatten_history. *)
        List.iter
          (fun (id, name, args) ->
            add_entry st System ("⚙ " ^ name);
            render st;
            let parsed =
              Option.value (J.parse_opt args) ~default:(J.Obj [])
            in
            let result = run_tool st name parsed in
            st.history <-
              st.history
              @ [
                  {
                    role = "tool";
                    content =
                      J.Obj
                        [
                          ("tool_call_id", J.Str id);
                          ("content", J.Str result);
                        ];
                  };
                ])
          calls;
        if depth < 10 then run_turn st "" (depth + 1)
        else add_entry st System "工具轮次达到上限（10）"
      end;
  save_session st;
  render st

(* History entries with object content are tool-turn records; expand
   them into proper OpenAI message shapes at call time. call_model
   above passes content through, so normalize here by rewriting
   history before each call is handled in run_turn entry. *)

let expand_home path =
  if path = "~" then home ()
  else if Ocmini_lib.Ocmini_cmd.starts_with path "~/" then
    Filename.concat (home ()) (String.sub path 2 (String.length path - 2))
  else path

let execute st command =
  match command with
  | Ocmini_lib.Ocmini_cmd.Exit -> false
  | Ocmini_lib.Ocmini_cmd.Help ->
      add_entry st System Ocmini_lib.Ocmini_cmd.help_text;
      render st;
      true
  | Ocmini_lib.Ocmini_cmd.Status ->
      add_entry st System (status_line st);
      render st;
      true
  | Ocmini_lib.Ocmini_cmd.New_session ->
      st.history <- [];
      st.entries <- [];
      add_entry st System "新会话开始";
      save_session st;
      render st;
      true
  | Ocmini_lib.Ocmini_cmd.Compact ->
      (* minimal: keep last 6 messages *)
      let n = List.length st.history in
      if n > 6 then
        st.history <-
          List.filteri (fun i _ -> i >= n - 6) st.history;
      add_entry st System
        (Printf.sprintf "已压缩：保留最近 %d 条消息"
           (List.length st.history));
      save_session st;
      render st;
      true
  | Ocmini_lib.Ocmini_cmd.Switch_model query -> (
      match Ocmini_lib.Ocmini_cmd.match_model query (candidates ()) with
      | Some c ->
          st.model_id <- c.Ocmini_lib.Ocmini_cmd.model_id;
          add_entry st System
            (Printf.sprintf "已切换到 opencode/%s（%s）" st.model_id c.name);
          save_session st;
          render st;
          true
      | None ->
          add_entry st System
            (Ocmini_lib.Ocmini_error.explain
               (Printf.sprintf "model not found: %s（可选：%s）" query
                  (String.concat ", " (List.map fst free_models))));
          render st;
          true)
  | Ocmini_lib.Ocmini_cmd.Switch_dir path -> (
      let path = expand_home path in
      try
        Unix.chdir path;
        add_entry st System ("工作目录已切换到 " ^ Sys.getcwd ());
        save_session st;
        render st;
        true
      with Unix.Unix_error (err, _, _) ->
        add_entry st System
          (Ocmini_lib.Ocmini_error.explain
             (Printf.sprintf "%s: %s" path (Unix.error_message err)));
        render st;
        true)
  | Ocmini_lib.Ocmini_cmd.Switch_agent name ->
      let known = [ "build"; "plan"; "general"; "explore" ] in
      if List.mem (String.lowercase_ascii name) known then begin
        st.agent <- String.lowercase_ascii name;
        add_entry st System ("已切换到 agent " ^ st.agent);
        save_session st
      end
      else
        add_entry st System
          (Ocmini_lib.Ocmini_error.explain
             (Printf.sprintf "agent not found: %s（可选：%s）" name
                (String.concat ", " known)));
      render st;
      true
  | Ocmini_lib.Ocmini_cmd.Prompt text ->
      run_turn st text 0;
      true

let main () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  (* memory: small minor heap, tight space overhead *)
  Gc.set
    {
      (Gc.get ()) with
      Gc.minor_heap_size = 65536;
      space_overhead = 40;
      max_overhead = 500;
    };
  if not (Unix.isatty Unix.stdout && Unix.isatty Unix.stdin) then begin
    prerr_endline "ocmini requires a TTY";
    exit 1
  end;
  let session_id =
    Printf.sprintf "ses_ocmini_%d" (Unix.getpid ())
  in
  let st =
    {
      model_id = config_model ();
      agent = "build";
      history = [];
      entries = [];
      input = "";
      session_id;
    }
  in
  load_session st;
  add_entry st System "ocmini — 说「帮助」看指令，其他话直接发给模型。";
  let orig = Unix.tcgetattr Unix.stdin in
  Unix.tcsetattr Unix.stdin Unix.TCSANOW
    { orig with Unix.c_icanon = false; c_echo = false; c_vmin = 1; c_vtime = 0 };
  print_string "\027[?1049h";
  flush stdout;
  Fun.protect
    ~finally:(fun () ->
      print_string "\027[?1049l";
      flush stdout;
      Unix.tcsetattr Unix.stdin Unix.TCSANOW orig)
    (fun () ->
      render st;
      let rec loop () =
        match read_key () with
        | Ctrl_c | Ctrl_d -> ()
        | Enter ->
            let text = String.trim st.input in
            st.input <- "";
            if text = "" then begin
              render st;
              loop ()
            end
            else if execute st (Ocmini_lib.Ocmini_cmd.parse text) then loop ()
        | Backspace ->
            st.input <- drop_last_cp st.input;
            render st;
            loop ()
        | Char c ->
            st.input <- st.input ^ c;
            render st;
            loop ()
        | Other -> loop ()
      in
      loop ());
  save_session st;
  0

let () = exit (main ())
