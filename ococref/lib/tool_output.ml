(* tool-output.ts: bounded tool results. Text parts join with a
   line break unless the text before already ends in one; over the
   line/byte limits the preview keeps both ends (half of each
   limit at the head, half at the tail, shell.ts keepEnds) around
   a cut note that does not count against the limits, and the
   full text is retained under
   <data>/tool-output/tool_<identifier> for 7 days. *)

let max_lines = 2_000
let max_bytes = 50 * 1024
let retention_days = 7
let directory_name = "tool-output"

(* Identifier.create(false, timestamp): 6 time bytes hex + 14
   random base62 chars (schema/identifier.ts). *)
let last_timestamp = ref 0
let counter = ref 0
let identifier_mutex = Mutex.create ()

let rec identifier_create ?timestamp () =
  Mutex.lock identifier_mutex;
  Fun.protect
    ~finally:(fun () -> Mutex.unlock identifier_mutex)
    (fun () -> identifier_create_locked ?timestamp ())

and identifier_create_locked ?timestamp () =
  let timestamp =
    match timestamp with
    | Some value -> value
    | None -> int_of_float (Unix.gettimeofday () *. 1000.)
  in
  if timestamp <> !last_timestamp then begin
    last_timestamp := timestamp;
    counter := 0
  end;
  incr counter;
  let current = Int64.(add (mul (of_int timestamp) 0x1000L) (of_int !counter)) in
  let time =
    List.init 6 (fun index ->
        let byte =
          Int64.(to_int (logand (shift_right_logical current (40 - (8 * index))) 0xffL))
        in
        Printf.sprintf "%02x" byte)
    |> String.concat ""
  in
  let chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz" in
  let random =
    String.init 14 (fun _ -> chars.[Random.int 256 mod 62])
  in
  time ^ random

let file_name ?timestamp () = "tool_" ^ identifier_create ?timestamp ()

type content = Text of string | File of Json.t

type result = { content : content list; metadata : (string * Json.t) list }

type limits = { mutable max_lines : int; mutable max_bytes : int }

type t = {
  directory : string;
  limits : limits;
  mutable transforms : (limits -> unit) list;
  wake : unit -> unit;
}

let create ~data ?(wake = fun () -> ()) () =
  {
    directory = Filename.concat data directory_name;
    limits = { max_lines; max_bytes };
    transforms = [];
    wake;
  }

(* State.transform/reload: editors replay over the initial limits. *)
let reload t =
  t.limits.max_lines <- max_lines;
  t.limits.max_bytes <- max_bytes;
  List.iter (fun editor -> editor t.limits) t.transforms

let transform t editor =
  t.transforms <- t.transforms @ [ editor ];
  reload t

let configure ?max_lines ?max_bytes limits =
  Option.iter (fun value -> limits.max_lines <- value) max_lines;
  Option.iter (fun value -> limits.max_bytes <- value) max_bytes

(* How many lines [text] has, not counting an empty one after a
   final line break. *)
let count_lines text =
  if text = "" then 0
  else
    let count = ref 1 in
    let n = String.length text in
    for i = 0 to n - 2 do
      if text.[i] = '\n' then incr count
    done;
    !count

(* ---------- keepEnds (shell.ts, reused by tool-output.ts) ---------- *)

(* ---------- UTF-8 replacement (Buffer.toString "utf8") ---------- *)

(* Invalid sequences become U+FFFD, one per maximal subpart: a
   truncated valid prefix at the end is one replacement, stray
   continuation bytes one each. *)
let utf8_lossy text =
  let n = String.length text in
  let byte i = Char.code text.[i] in
  let buf = Buffer.create n in
  let replacement = "\xef\xbf\xbd" in
  let rec go i =
    if i < n then begin
      let c = byte i in
      if c < 0x80 then begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
      else
        let need, lo, hi =
          if c >= 0xC2 && c <= 0xDF then (2, 0x80, 0xBF)
          else if c = 0xE0 then (3, 0xA0, 0xBF)
          else if c >= 0xE1 && c <= 0xEC then (3, 0x80, 0xBF)
          else if c = 0xED then (3, 0x80, 0x9F)
          else if c >= 0xEE && c <= 0xEF then (3, 0x80, 0xBF)
          else if c = 0xF0 then (4, 0x90, 0xBF)
          else if c >= 0xF1 && c <= 0xF3 then (4, 0x80, 0xBF)
          else if c = 0xF4 then (4, 0x80, 0x8F)
          else (0, 0, 0)
        in
        if need = 0 then begin
          Buffer.add_string buf replacement;
          go (i + 1)
        end
        else
          (* Longest valid prefix of the sequence. *)
          let rec prefix j =
            if j >= need then need
            else if i + j >= n then j
            else
              let b = byte (i + j) in
              let ok =
                if j = 1 then b >= lo && b <= hi
                else b >= 0x80 && b <= 0xBF
              in
              if ok then prefix (j + 1) else j
          in
          let valid = prefix 1 in
          if valid = need then begin
            Buffer.add_substring buf text i need;
            go (i + need)
          end
          else begin
            Buffer.add_string buf replacement;
            go (i + max 1 valid)
          end
    end
  in
  go 0;
  Buffer.contents buf

let count_newlines s =
  let count = ref 0 in
  String.iter (fun c -> if c = '\n' then incr count) s;
  !count

let line_count s =
  if s = "" then 0
  else count_newlines s + if s.[String.length s - 1] = '\n' then 0 else 1

let format_size bytes =
  let kb = float_of_int bytes /. 1024. in
  if kb < 1. then if bytes = 1 then "1 byte" else Printf.sprintf "%d bytes" bytes
  else if kb > 1024. then Printf.sprintf "%.1f MB" (kb /. 1024.)
  else Printf.sprintf "%d KB" (int_of_float (Float.round kb))

(* shell.ts splitCharacter: a whole character crossing [cut] in
   [bytes], as (start, end option); a valid prefix at a live EOF
   has no end yet. *)
let split_character bytes cut running =
  let len = String.length bytes in
  let rec go start =
    if start < max 0 (cut - 3) then None
    else
      let lead = Char.code bytes.[start] in
      if lead land 0xC0 = 0x80 then go (start - 1)
      else if lead < 0xC2 || lead > 0xF4 then None
      else
        let finish =
          start + if lead < 0xE0 then 2 else if lead < 0xF0 then 3 else 4
        in
        if finish <= cut then None
        else if finish <= len then
          let slice = String.sub bytes start (finish - start) in
          if utf8_lossy slice = slice then Some (start, Some finish)
          else None
        else if
          running
          && utf8_lossy (String.sub bytes start (len - start))
             = "\xef\xbf\xbd"
          (* a lone truncated prefix decodes to one replacement;
             anything else here is already invalid *)
          && len - start < finish - start
        then Some (start, None)
        else None
  in
  if cut <= 0 then None else go (cut - 1)

(* shell.ts startEnd: where the kept start ends -- after its first
   [count] lines, within [limit] bytes. A longer start ends after
   a line break, or a whole character when that would drop more
   than half of it. [tail_start] is where the kept end can start. *)
let start_end bytes ~limit ~count ~whole ~tail_start =
  let bound = min limit (String.length bytes) in
  if bound <= 0 then 0
  else
    let rec lines end_ line =
      if line >= count then end_
      else
        match String.index_from_opt bytes end_ '\n' with
        | Some next when next < bound -> lines (next + 1) (line + 1)
        | _ ->
            if whole then bound
            else if
              bound < String.length bytes
              && bytes.[bound] = '\n' && bound + 1 < tail_start
            then bound + 1
            else
              let line_end =
                (match String.rindex_from_opt bytes (bound - 1) '\n' with
                 | Some i -> i
                 | None -> -1)
                + 1
              in
              if line_end > bound / 2 then line_end
              else if
                bound < String.length bytes
                && bytes.[bound - 1] = '\r' && bytes.[bound] = '\n'
              then bound - 1
              else
                match split_character bytes bound false with
                | Some (start, _) -> start
                | None -> bound
    in
    lines 0 0

(* shell.ts endStart: where the kept end starts, at [from] or
   later in [bytes]: before its last [count] lines. *)
let end_start bytes ~from ~count =
  let len = String.length bytes in
  let min_from = min (max 0 from) len in
  if count = 0 || min_from >= len then len
  else
    let start0 = len - if bytes.[len - 1] = '\n' then 1 else 0 in
    let rec lines start line =
      if line >= count then start + 1
      else
        let previous =
          if start > 0 then
            Option.value (String.rindex_from_opt bytes (start - 1) '\n')
              ~default:(-1)
          else -1
        in
        if previous < min_from - 1 then
          if min_from = 0 || bytes.[min_from - 1] = '\n' then min_from
          else
            let line_start =
              (match String.index_from_opt bytes min_from '\n' with
               | Some i -> i
               | None -> -1)
              + 1
            in
            if
              line_start > 0 && line_start < len
              && line_start - min_from < (len - min_from) / 2
            then line_start
            else
              match split_character bytes min_from false with
              | Some (_, Some finish) -> finish
              | _ -> min_from
        else lines previous (line + 1)
    in
    lines start0 0

(* shell.ts keepEnds + cutNote + the \n\n join (each part's one
   trailing line break stripped, empty parts dropped), as
   tool-output.ts reuses it. [head] holds the first bytes,
   [tail] the last ones from [tail_from]; [total] is the whole
   line count; [saved] is the cut note's saved/failed clause. *)
let keep_ends ~saved ~size ~total ~head ~tail ~tail_from
    ~max_bytes ~max_lines =
  let head_size = min size ((max_bytes + 1) / 2) in
  let tail_start = max 0 (size - (max_bytes / 2)) in
  let start_len =
    start_end head ~limit:head_size ~count:((max_lines + 1) / 2)
      ~whole:(head_size = size) ~tail_start
  in
  let from =
    end_start tail ~from:(tail_start - tail_from) ~count:(max_lines / 2)
  in
  let start_text = String.sub head 0 start_len in
  let end_text = String.sub tail from (String.length tail - from) in
  let end_cuts_line =
    end_text <> "" && tail_from + from > 0 && tail.[from - 1] <> '\n'
  in
  let cut = max 0 (size - start_len - String.length end_text) in
  let note =
    let first = count_newlines start_text + 1 in
    let end_lines = line_count end_text in
    let last = total - end_lines + if end_cuts_line then 1 else 0 in
    let partly =
      (start_text <> "" && start_text.[String.length start_text - 1] <> '\n')
      || end_cuts_line
    in
    let range =
      if first = last then Printf.sprintf "line %d" first
      else Printf.sprintf "lines %d-%d" first last
    in
    Printf.sprintf "[%s%s of %d cut (%s); %s]"
      (if partly then "part of " else "")
      range total (format_size cut) saved
  in
  let strip part =
    let len = String.length part in
    if len >= 2 && String.sub part (len - 2) 2 = "\r\n" then
      String.sub part 0 (len - 2)
    else if len >= 1 && part.[len - 1] = '\n' then String.sub part 0 (len - 1)
    else part
  in
  [ utf8_lossy start_text; note; utf8_lossy end_text ]
  |> List.filter (fun part -> part <> "")
  |> List.map strip |> String.concat "\n\n"

let ensure_dir path =
  let rec go dir =
    if dir = "" || dir = "." || Sys.file_exists dir then ()
    else begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go path

let write_file path text =
  let channel = open_out_bin path in
  output_string channel text;
  close_out channel

let truncate t result =
  (* Original truncate: metadata.truncated !== undefined returns
     as-is, including false. *)
  if List.mem_assoc "truncated" result.metadata then result
  else
    let result =
      {
        result with
        metadata =
          List.filter (fun (key, _) -> key <> "truncated") result.metadata;
      }
    in
    let text =
      List.fold_left
        (fun joined item ->
          match item with
          | File _ -> joined
          | Text text ->
              if joined = "" || joined.[String.length joined - 1] = '\n'
              then joined ^ text
              else joined ^ "\n" ^ text)
        "" result.content
    in
    let limits = t.limits in
    let total_lines = count_lines text in
    if total_lines <= limits.max_lines && String.length text <= limits.max_bytes
    then
      {
        result with
        metadata = result.metadata @ [ ("truncated", Json.Bool false) ];
      }
    else
      let file = Filename.concat t.directory (file_name ()) in
      let failure =
        try
          ensure_dir t.directory;
          write_file file text;
          t.wake ();
          None
        with error ->
          (* describe: the system error message's first line. *)
          let message =
            match error with
            | Unix.Unix_error (code, _, _) -> Unix.error_message code
            | Sys_error message -> message
            | _ -> Printexc.to_string error
          in
          Some
            (match String.index_opt message '\n' with
            | Some i -> String.sub message 0 i
            | None -> message)
      in
      let saved =
        match failure with
        | None -> "full output saved to " ^ file
        | Some message -> "full output could not be saved: " ^ message
      in
      (* Head and tail of the joined text, each up to half of both
         limits; the cut note between them is not counted. *)
      let shown =
        keep_ends ~saved ~size:(String.length text) ~total:total_lines
          ~head:text ~tail:text ~tail_from:0
          ~max_bytes:(max 0 limits.max_bytes)
          ~max_lines:(max 0 limits.max_lines)
      in
      (* One merged text part at the first text part's position,
         the other text parts dropped, file parts in place; with
         no text part the preview is appended. *)
      let placed = ref false in
      let content =
        List.filter_map
          (function
            | File _ as item -> Some item
            | Text _ ->
                if !placed then None
                else begin
                  placed := true;
                  Some (Text shown)
                end)
          result.content
      in
      let content =
        if !placed then content else content @ [ Text shown ]
      in
      {
        content;
        metadata =
          result.metadata
          @ [ ("truncated", Json.Bool true) ]
          @ (match failure with
            | None -> [ ("outputPath", Json.String file) ]
            | Some _ -> []);
      }

let save t bytes extension =
  let file = Filename.concat t.directory (file_name () ^ extension) in
  ensure_dir t.directory;
  write_file file bytes;
  t.wake ();
  file

let is_tool_output name =
  String.length name >= 17
  && String.sub name 0 5 = "tool_"
  &&
  let rec hex i =
    i >= 17
    ||
    (match name.[i] with
    | '0' .. '9' | 'a' .. 'f' -> hex (i + 1)
    | _ -> false)
  in
  hex 5

(* FileRetention.cleanup over retained outputs older than 7 days;
   returns how many retained files remain. *)
let cleanup ?(now = Unix.gettimeofday ()) t =
  let entries =
    try Sys.readdir t.directory |> Array.to_list with Sys_error _ -> []
  in
  let retained = List.filter is_tool_output entries in
  List.iter
    (fun entry ->
      let path = Filename.concat t.directory entry in
      try
        let stat = Unix.stat path in
        if now -. stat.Unix.st_mtime > float_of_int retention_days *. 86400.
        then Sys.remove path
      with Unix.Unix_error _ | Sys_error _ -> ())
    retained;
  (try Sys.readdir t.directory |> Array.to_list with Sys_error _ -> [])
  |> List.filter is_tool_output |> List.length
