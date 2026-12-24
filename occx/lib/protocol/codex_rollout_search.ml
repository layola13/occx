(* search.rs + search/snippet_matcher.rs + search/compressed.rs
   (round 19), executable synchronous body. Plain rollouts are
   searched through ripgrep (streamed NUL-delimited records,
   candidates reported as they arrive, cancellation kills and
   reaps the child), falling back to an in-process plain scan
   when ripgrep is missing; compressed rollouts are then
   scanned in-process so an archive published while ripgrep
   ran is still found. The snippet matcher compiles its two
   case-insensitive literal patterns lazily on first file
   read and reuses them across files; opening the file comes
   first so per-file IO errors keep priority over pattern
   errors. Progress is a bounded queue with try_send
   semantics (a full queue drops candidates, never stalls
   the search) plus an optional observer invoked as each
   candidate is reported, which is how the synchronous body
   exposes the upstream streaming interleavings. ococ
   overlap registered only: ococ has no codex rollout
   search; nothing reused. *)

module J = Codex_json
module R = Codex_rollout
module Fs = Codex_rollout_filesystem
module Ref_index = Codex_rollout_reference_index
module Reader = Codex_rollout_compression_reader

let match_context_before_chars = 48
let match_context_after_chars = 96
let compressed_search_workers = 4

type io_error = { kind : string; message : string }

let error kind message = Error { kind; message }
let search_cancelled () = error "interrupted" "rollout search cancelled"

(* ---- case-insensitive literal patterns (regex crate model) ---- *)

let regex_compilations = ref 0

(* The regex crate's default compiled-size limit rejects very
   long literals; modelled as a pattern-length bound. *)
let max_literal_pattern_chars = 262144

let utf8_codepoints s =
  let len = String.length s in
  let rec go i acc =
    if i >= len then List.rev acc
    else
      let c = Char.code s.[i] in
      if c < 0x80 then go (i + 1) (c :: acc)
      else if c >= 0xf0 && i + 3 < len then
        go (i + 4)
          (((c land 0x07) lsl 18)
           lor ((Char.code s.[i + 1] land 0x3f) lsl 12)
           lor ((Char.code s.[i + 2] land 0x3f) lsl 6)
           lor (Char.code s.[i + 3] land 0x3f)
           :: acc)
      else if c >= 0xe0 && i + 2 < len then
        go (i + 3)
          (((c land 0x0f) lsl 12)
           lor ((Char.code s.[i + 1] land 0x3f) lsl 6)
           lor (Char.code s.[i + 2] land 0x3f)
           :: acc)
      else if c >= 0xc0 && i + 1 < len then
        go (i + 2)
          (((c land 0x1f) lsl 6)
           lor (Char.code s.[i + 1] land 0x3f)
           :: acc)
      else go (i + 1) (c :: acc)
  in
  go 0 []

let fold_codepoint cp =
  if cp >= 0x41 && cp <= 0x5a then cp + 32
  else if cp >= 0xc0 && cp <= 0xde && cp <> 0xd7 then cp + 32
  else if cp = 0x178 then 0xff
  else if cp >= 0x100 && cp <= 0x12f && cp mod 2 = 0 then cp + 1
  else cp

type literal_pattern = int list (* folded codepoints *)

let case_insensitive_literal_regex term =
  incr regex_compilations;
  let codepoints = utf8_codepoints term in
  if List.length codepoints > max_literal_pattern_chars then
    error "other" "compiled regex exceeds size limit"
  else Ok (List.map fold_codepoint codepoints)

let find_literal pattern text =
  let folded = List.map fold_codepoint (utf8_codepoints text) in
  let pat = Array.of_list pattern in
  let hay = Array.of_list folded in
  let plen = Array.length pat and hlen = Array.length hay in
  if plen = 0 then Some 0
  else begin
    let found = ref None in
    let i = ref 0 in
    while !found = None && !i + plen <= hlen do
      let rec matches j =
        j >= plen || (hay.(!i + j) = pat.(j) && matches (j + 1))
      in
      if matches 0 then found := Some !i else incr i
    done;
    !found
  end

let literal_is_match pattern text = find_literal pattern text <> None

let json_escaped_search_term term =
  let serialized = J.to_string (J.String term) in
  String.sub serialized 1 (String.length serialized - 2)

(* ---- snippet extraction ---- *)

let normalize_preview_text text =
  let parts =
    String.split_on_char ' ' text
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.concat_map (String.split_on_char '\r')
    |> List.filter (fun part -> part <> "")
  in
  String.concat " " parts

let excerpt_around_match text pattern =
  match find_literal pattern text with
  | None -> None
  | Some start_cp ->
      let codepoints = utf8_codepoints text in
      let total = List.length codepoints in
      let match_end = start_cp + List.length pattern in
      let excerpt_start = max 0 (start_cp - match_context_before_chars) in
      let excerpt_end =
        min total (match_end + match_context_after_chars)
      in
      (* byte offsets of the codepoint window *)
      let byte_offsets =
        let rec go i cp_index acc =
          if i >= String.length text then List.rev (i :: acc)
          else
            let c = Char.code text.[i] in
            let width =
              if c < 0x80 then 1
              else if c >= 0xf0 then 4
              else if c >= 0xe0 then 3
              else if c >= 0xc0 then 2
              else 1
            in
            go (i + width) (cp_index + 1) (i :: acc)
        in
        Array.of_list (go 0 0 [])
      in
      let start_byte = byte_offsets.(excerpt_start) in
      let end_byte = byte_offsets.(excerpt_end) in
      let excerpt =
        normalize_preview_text
          (String.sub text start_byte (end_byte - start_byte))
      in
      if excerpt = "" then None
      else
        Some
          ((if excerpt_start > 0 then "... " else "")
           ^ excerpt
           ^ if excerpt_end < total then " ..." else "")

let conversation_text_from_line line =
  match J.of_string_result (String.trim line) with
  | Error _ -> None
  | Ok value -> (
      let payload =
        Option.value (J.find "payload" value) ~default:(J.Object [])
      in
      match J.opt_string value "type" with
      | Some "event_msg" -> (
          match J.opt_string payload "type" with
          | Some "user_message" ->
              let text =
                Codex_state_db.strip_user_message_prefix
                  (Option.value (J.opt_string payload "message")
                     ~default:"")
              in
              if text = "" then None else Some text
          | Some "agent_message" ->
              let text =
                J.rust_trim
                  (Option.value (J.opt_string payload "message")
                     ~default:"")
              in
              if text = "" then None else Some text
          | Some "item_completed" -> (
              let item =
                Option.value (J.find "item" payload)
                  ~default:(J.Object [])
              in
              if J.opt_string item "type" = Some "AgentMessage" then
                match J.find "rendering" item with
                | Some rendering -> J.opt_string rendering "markdown"
                | None -> None
              else None)
          | _ -> None)
      | Some "response_item" ->
          let has_content_format =
            match J.find "metadata" value with
            | Some metadata -> (
                match J.find "content_format" metadata with
                | Some J.Null | None -> false
                | Some _ -> true)
            | None -> false
          in
          if has_content_format then None
          else if J.opt_string payload "type" <> Some "message" then None
          else
            let role = J.opt_string payload "role" in
            if role <> Some "user" && role <> Some "assistant" then None
            else
              let text =
                J.array_or payload "content"
                |> List.filter_map (fun part ->
                       match J.opt_string part "type" with
                       | Some ("input_text" | "output_text") ->
                           J.opt_string part "text"
                       | _ -> None)
                |> String.concat " "
              in
              if J.rust_trim text = "" then None else Some text
      | _ -> None)

let content_match_snippet line pattern =
  match conversation_text_from_line line with
  | None -> None
  | Some text -> excerpt_around_match text pattern

(* ---- RolloutSnippetMatcher ---- *)

type snippet_matcher = {
  search_term : string;
  mutable patterns : (literal_pattern * literal_pattern) option;
}

let snippet_matcher_new search_term = { search_term; patterns = None }

let compiled_patterns matcher =
  match matcher.patterns with
  | Some patterns -> Ok patterns
  | None -> (
      match
        case_insensitive_literal_regex
          (json_escaped_search_term matcher.search_term)
      with
      | Error e -> Error e
      | Ok json_pattern -> (
          match case_insensitive_literal_regex matcher.search_term with
          | Error e -> Error e
          | Ok pattern ->
              matcher.patterns <- Some (json_pattern, pattern);
              Ok (json_pattern, pattern)))

let snippet_matcher_compile matcher =
  match compiled_patterns matcher with
  | Ok _ -> Ok ()
  | Error e -> Error e

let snippet_first_match matcher path =
  (* Open before compiling: per-file IO errors keep priority.
     Lines stream: a match before an unreadable tail wins, and
     the stream error is reported only when no match precedes
     it (compressed_search_only_reports_stream_errors_before_a_
     match). *)
  match Reader.open_rollout_line_reader path with
  | Error e -> error e.Fs.io_kind e.Fs.io_message
  | Ok reader -> (
      match compiled_patterns matcher with
      | Error e -> Error e
      | Ok (json_pattern, pattern) -> (
          match
            Reader.find_map_cancellable reader ~cancelled:(ref false)
              (fun line ->
                if literal_is_match json_pattern line then
                  content_match_snippet line pattern
                else None)
          with
          | Ok found -> Ok found
          | Error e -> error e.Fs.io_kind e.Fs.io_message))

(* ---- progress queue (bounded mpsc, try_send) ---- *)

type progress = {
  capacity : int;
  queue : string list ref;
  closed : bool ref;
  on_candidate : (string -> unit) option;
}

let progress_new capacity on_candidate =
  { capacity; queue = ref []; closed = ref false; on_candidate }

let report_candidate progress path =
  match progress with
  | None -> ()
  | Some progress ->
      if not !(progress.closed) then begin
        if List.length !(progress.queue) < progress.capacity then
          progress.queue := !(progress.queue) @ [ path ];
        match progress.on_candidate with
        | Some observer -> observer path
        | None -> ()
      end

let progress_recv progress =
  match !(progress.queue) with
  | first :: rest ->
      progress.queue := rest;
      Some first
  | [] -> None

let progress_close progress =
  match progress with
  | Some progress -> progress.closed := true
  | None -> ()

(* ---- directory walking ---- *)

let walk_files root =
  let files = ref [] in
  let stack = ref [ root ] in
  while !stack <> [] do
    match !stack with
    | [] -> ()
    | directory :: rest ->
        stack := rest;
        (match Sys.readdir directory with
         | exception Sys_error _ -> ()
         | entries ->
             Array.iter
               (fun name ->
                 let path = Filename.concat directory name in
                 let is_dir =
                   try Sys.is_directory path with Sys_error _ -> false
                 in
                 if is_dir then stack := path :: !stack
                 else files := path :: !files)
               entries)
  done;
  !files

let scan_compressed_rollout_matches root search_term progress =
  let paths =
    walk_files root
    |> List.filter_map (fun path ->
           match Ref_index.rollout_file_from_path path with
           | Some (physical, _) when Fs.is_compressed_path physical ->
               Some physical
           | _ -> None)
  in
  if paths = [] then Ok []
  else begin
    let chunk_size =
      max 1
        ((List.length paths + compressed_search_workers - 1)
         / compressed_search_workers)
    in
    let rec chunks acc = function
      | [] -> List.rev acc
      | remaining ->
          let rec take n taken = function
            | [] -> (List.rev taken, [])
            | rest when n = 0 -> (List.rev taken, rest)
            | first :: rest -> take (n - 1) (first :: taken) rest
          in
          let batch, rest = take chunk_size [] remaining in
          chunks (batch :: acc) rest
    in
    let matches = ref [] in
    List.iter
      (fun batch ->
        let matcher = snippet_matcher_new search_term in
        List.iter
          (fun path ->
            match snippet_first_match matcher path with
            | Ok (Some _) ->
                let logical = Fs.plain_rollout_path path in
                report_candidate progress logical;
                if not (List.mem logical !matches) then
                  matches := logical :: !matches
            | Ok None | Error _ -> ())
          batch)
      (chunks [] paths);
    Ok (List.sort String.compare !matches)
  end

let scan_plain_rollout_matches root json_search_term progress =
  match case_insensitive_literal_regex json_search_term with
  | Error e -> Error e
  | Ok pattern ->
      let matches = ref [] in
      walk_files root
      |> List.iter (fun path ->
             match Ref_index.rollout_file_from_path path with
             | Some (physical, _) when not (Fs.is_compressed_path physical)
               -> (
                 match Fs.read_rollout_lines physical with
                 | Ok lines
                   when List.exists
                          (fun line -> literal_is_match pattern line)
                          lines ->
                     report_candidate progress physical;
                     if not (List.mem physical !matches) then
                       matches := physical :: !matches
                 | _ -> ())
             | _ -> ());
      Ok (List.sort String.compare !matches)

(* ---- ripgrep streaming ---- *)

let ripgrep_rollout_paths rg_command root search_term progress cancelled =
  if not (Fs.file_exists root) then Ok (Some [])
  else begin
    let args =
      Array.of_list
        ([ rg_command; "--no-config"; "--count"; "--max-count"; "1";
           "--null" ]
         @ (if progress <> None then [ "--line-buffered" ] else [])
         @ [ "--fixed-strings"; "--ignore-case"; "--no-ignore";
             "--glob"; "*.jsonl"; "--"; search_term; root ])
    in
    let devnull = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
    let stdout_read, stdout_write = Unix.pipe () in
    let stderr_read, stderr_write = Unix.pipe () in
    let spawn =
      try
        Ok
          (Unix.create_process rg_command args devnull stdout_write
             stderr_write)
      with Unix.Unix_error (Unix.ENOENT, _, _) -> Error `Not_found
      | Unix.Unix_error (err, _, _) ->
          Error (`Other (Unix.error_message err))
    in
    Unix.close devnull;
    Unix.close stdout_write;
    Unix.close stderr_write;
    match spawn with
    | Error `Not_found ->
        Unix.close stdout_read;
        Unix.close stderr_read;
        Ok None
    | Error (`Other message) ->
        Unix.close stdout_read;
        Unix.close stderr_read;
        error "other" message
    | Ok pid ->
        Unix.set_nonblock stdout_read;
        Unix.set_nonblock stderr_read;
        let buffer = Buffer.create 4096 in
        let stderr_bytes = ref 0 in
        let paths = ref [] in
        let parse_error = ref None in
        let stdout_open = ref true in
        let stderr_open = ref true in
        let drain fd is_stdout =
          let chunk = Bytes.create 8192 in
          let rec loop () =
            match Unix.read fd chunk 0 (Bytes.length chunk) with
            | 0 -> if is_stdout then stdout_open := false
                   else stderr_open := false
            | n ->
                if is_stdout then
                  Buffer.add_subbytes buffer chunk 0 n
                else stderr_bytes := !stderr_bytes + n;
                loop ()
            | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
            | exception Unix.Unix_error _ ->
                if is_stdout then stdout_open := false
                else stderr_open := false
          in
          loop ()
        in
        let parse_records final =
          let data = Buffer.contents buffer in
          let rec consume offset =
            match String.index_from_opt data offset '\000' with
            | None ->
                if final && offset < String.length data then
                  parse_error :=
                    Some
                      { kind = "invalid_data";
                        message = "unterminated ripgrep path" };
                offset
            | Some nul ->
                if nul + 2 >= String.length data then
                  if final then begin
                    parse_error :=
                      Some
                        { kind = "invalid_data";
                          message = "invalid ripgrep count" };
                    String.length data
                  end
                  else offset
                else if
                  String.sub data (nul + 1) 2 <> "1\n"
                then begin
                  parse_error :=
                    Some
                      { kind = "invalid_data";
                        message = "invalid ripgrep count" };
                  String.length data
                end
                else begin
                  let path = String.sub data offset (nul - offset) in
                  let path =
                    if Filename.is_relative path then
                      Filename.concat root path
                    else path
                  in
                  if not (List.mem path !paths) then begin
                    paths := path :: !paths;
                    report_candidate progress path
                  end;
                  consume (nul + 3)
                end
          in
          let consumed = consume 0 in
          let rest =
            String.sub data consumed (String.length data - consumed)
          in
          Buffer.clear buffer;
          Buffer.add_string buffer rest
        in
        let cancelled_now = ref false in
        while (!stdout_open || !stderr_open) && not !cancelled_now do
          if !cancelled then cancelled_now := true
          else begin
            let watch =
              List.filter_map
                (fun (fd, open_) -> if open_ then Some fd else None)
                [ (stdout_read, !stdout_open);
                  (stderr_read, !stderr_open) ]
            in
            (* Unix.select rejects fds >= FD_SETSIZE (EINVAL);
               with many held connections open the pipe fds can
               exceed it, so fall back to a timed nonblocking
               drain of both pipes (round 26 selfcheck crash). *)
            let readable =
              try
                let readable, _, _ = Unix.select watch [] [] 0.02 in
                readable
              with Unix.Unix_error (Unix.EINVAL, _, _) ->
                Unix.sleepf 0.02;
                watch
            in
            List.iter
              (fun fd -> drain fd (fd = stdout_read))
              readable;
            parse_records false
          end
        done;
        if !cancelled_now then begin
          (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
          ignore (Unix.waitpid [] pid);
          Unix.close stdout_read;
          Unix.close stderr_read;
          search_cancelled ()
        end
        else begin
          parse_records true;
          let _, status = Unix.waitpid [] pid in
          Unix.close stdout_read;
          Unix.close stderr_read;
          match !parse_error with
          | Some e -> Error e
          | None -> (
              match status with
              | Unix.WEXITED 0 ->
                  Ok (Some (List.sort String.compare !paths))
              | Unix.WEXITED 1 when !stderr_bytes = 0 -> Ok (Some [])
              | _ ->
                  error "other"
                    (Printf.sprintf
                       "ripgrep rollout search failed under %s" root))
        end
  end

let search_rollout_matches_with_progress rg_command codex_home archived
    search_term progress cancelled =
  let root =
    Filename.concat codex_home
      (if archived then R.archived_sessions_subdir
       else R.sessions_subdir)
  in
  let json_search_term = json_escaped_search_term search_term in
  let finish result =
    progress_close progress;
    result
  in
  match
    ripgrep_rollout_paths rg_command root json_search_term progress
      cancelled
  with
  | Error e -> finish (Error e)
  | Ok plain -> (
      let plain_result =
        match plain with
        | Some paths -> Ok paths
        | None ->
            if !cancelled then search_cancelled ()
            else scan_plain_rollout_matches root json_search_term progress
      in
      match plain_result with
      | Error e -> finish (Error e)
      | Ok matches ->
          if !cancelled then finish (search_cancelled ())
          else
            match
              scan_compressed_rollout_matches root search_term progress
            with
            | Error e -> finish (Error e)
            | Ok compressed ->
                finish
                  (Ok
                     (List.sort_uniq String.compare
                        (matches @ compressed))))

let search_rollout_matches rg_command codex_home archived search_term =
  search_rollout_matches_with_progress rg_command codex_home archived
    search_term None (ref false)

let search_rollout_paths = search_rollout_matches
