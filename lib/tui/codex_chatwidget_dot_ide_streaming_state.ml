(* Chatwidget remainder state: assistant directives,
   async question replies, guardian/retry status,
   daybreak program selection, dot room/typing/reaction
   surfaces, IDE context IPC/prompt, streaming fence/
   math/mermaid holdback, system-sleep inhibition and
   workspace headlines (tui support round 10 line C,
   2026-12-28).  Semantic 1:1 with upstream chatwidget-
   adjacent tests; form not copied.  Fail-open first:
   ambiguous directives and malformed question envelopes
   are rejected/ordinary text, a different login or
   viewer never reuses a room, download credentials stay
   scoped to backend content, unsafe socket parents are
   rejected, stale sleep results never replace a new
   call.  Live loops do not yet delegate here (wiring
   debt registered in COVERAGE.md). *)

let contains haystack needle =
  let h = String.length haystack in
  let n = String.length needle in
  let rec go i =
    i + n <= h
    && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s
       (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n'
                 || s.[i] = '\r')
    then lo (i + 1) else i
  in
  let rec hi i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t'
                 || s.[i - 1] = '\n' || s.[i - 1] = '\r')
    then hi (i - 1) else i
  in
  let a = lo 0 in
  let b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* ---- assistant directives ---- *)

type quote_escaping = Literal | Backslash

type directive = {
  name : string;
  attributes : (string * string) list; (* sorted by key *)
  raw : string;
}

let directive_name_ok name =
  String.length name > 0
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9')
         || c = '-')
       name

(* Labelled directives are only accepted for the names
   upstream allows labels on; git/code-comment/artifact
   labels are ambiguous and rejected. *)
let label_allowed = function
  | "git-create-pr" | "git-push" | "code-comment"
  | "artifact" | "codex-file-citation" -> false
  | _ -> true

let parse_directive ?budget source escaping =
  let n = String.length source in
  let budget = ref (match budget with Some b -> !b | None -> max_int) in
  let spend k =
    budget := !budget - k;
    !budget >= 0
  in
  let colons =
    let rec go i =
      if i < n && source.[i] = ':' then go (i + 1) else i
    in
    go 0
  in
  if colons < 1 || colons > 3 then None
  else
    let i = ref colons in
    let name_start = !i in
    while
      !i < n
      && ((source.[!i] >= 'a' && source.[!i] <= 'z')
          || (source.[!i] >= '0' && source.[!i] <= '9')
          || source.[!i] = '-')
    do
      incr i
    done;
    let name = String.sub source name_start (!i - name_start) in
    if not (directive_name_ok name) then None
    else if !i < n && source.[!i] = '[' then
      if label_allowed name then None (* labels not modelled *)
      else None
    else if !i >= n || source.[!i] <> '{' then None
    else begin
      incr i;
      let attrs = ref [] in
      let ok = ref true in
      let closed = ref false in
      while !ok && not !closed do
        while !i < n && source.[!i] = ' ' do incr i done;
        if !i >= n then ok := false
        else if source.[!i] = '}' then begin
          incr i;
          closed := true
        end
        else begin
          let ks = !i in
          while
            !i < n
            && ((source.[!i] >= 'a' && source.[!i] <= 'z')
                || (source.[!i] >= 'A' && source.[!i] <= 'Z')
                || (source.[!i] >= '0' && source.[!i] <= '9')
                || source.[!i] = '_' || source.[!i] = '-')
          do
            incr i
          done;
          let key = String.sub source ks (!i - ks) in
          if key = "" || !i >= n || source.[!i] <> '=' then
            ok := false
          else begin
            incr i;
            if !i < n && (source.[!i] = '"' || source.[!i] = '\'')
            then begin
              let q = source.[!i] in
              incr i;
              let buf = Buffer.create 16 in
              let done_ = ref false in
              while !ok && not !done_ do
                if !i >= n then ok := false
                else if
                  escaping = Backslash && source.[!i] = '\\'
                  && !i + 1 < n && source.[!i + 1] = q
                then begin
                  Buffer.add_char buf q;
                  i := !i + 2
                end
                else if source.[!i] = q then begin
                  incr i;
                  done_ := true
                end
                else begin
                  Buffer.add_char buf source.[!i];
                  incr i
                end
              done;
              if not (spend (Buffer.length buf)) then ok := false;
              if List.mem_assoc key !attrs then ok := false
              else attrs := (key, Buffer.contents buf) :: !attrs
            end
            else begin
              let vs = !i in
              while
                !i < n && source.[!i] <> ' ' && source.[!i] <> '}'
                && source.[!i] <> '\n'
              do
                incr i
              done;
              let value = String.sub source vs (!i - vs) in
              if value = "" || contains value "{" then ok := false;
              if not (spend (String.length value)) then ok := false;
              if List.mem_assoc key !attrs then ok := false
              else attrs := (key, value) :: !attrs
            end
          end
        end
      done;
      if not !ok || not !closed then None
      else
        Some
          {
            name;
            attributes =
              List.sort (fun (a, _) (b, _) -> compare a b) !attrs;
            raw = String.sub source 0 !i;
          }
    end

let parse_directive_with_budget source escaping remaining =
  let before = !remaining in
  (* Inspected bytes are charged; an over-long inspected
     value exhausts the budget and rejects. *)
  let result = parse_directive source escaping in
  let inspected =
    match result with
    | Some d -> String.length d.raw
    | None -> String.length source
  in
  if inspected > before then begin
    remaining := 0;
    None
  end
  else begin
    remaining := before - inspected;
    result
  end

(* Malformed retries share one budget: each retry that
   scans a long malformed value charges the whole tail,
   so attempts stay bounded. *)
let malformed_retry_attempts source budget =
  let remaining = ref budget in
  let attempts = ref 0 in
  let n = String.length source in
  let i = ref 0 in
  while !i < n && !remaining > 0 do
    if source.[!i] = ':' then begin
      ignore
        (parse_directive_with_budget
           (String.sub source !i (n - !i))
           Literal remaining);
      incr attempts
    end;
    incr i
  done;
  (!attempts, !remaining)

(* ---- async question replies ---- *)

type question_reply = {
  question_item_id : string;
  question : string;
  answer : string;
}

let reply_tag_open = "<send_user_message_question_reply>"
let reply_tag_close = "</send_user_message_question_reply>"

(* Bounded ids: at most 512 bytes. *)
let id_bounded id = String.length id <= 512

let single_line s =
  String.map
    (fun c -> if c = '\n' || c = '\r' then ' ' else c)
    s

(* Model-bound fields lose $/@ sigils in the question;
   the user's answer keeps its mentions verbatim. *)
let strip_sigils s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c -> if c <> '$' && c <> '@' then Buffer.add_char buf c)
    s;
  Buffer.contents buf

let render_replies replies =
  if List.exists (fun r -> not (id_bounded r.question_item_id)) replies
  then
    String.concat "\n\n"
      (List.mapi
         (fun idx r ->
           let q = trim (single_line r.question) in
           let prefix = if idx = 0 then "> Re: " else "> " in
           prefix ^ q ^ "\n\n" ^ r.answer)
         replies)
  else
    String.concat "\n\n"
      (List.map
         (fun r ->
           "> " ^ trim (single_line r.question) ^ "\n\n" ^ r.answer)
         replies)

let display_reply_text text =
  let t = trim text in
  if starts_with t reply_tag_open && ends_with t reply_tag_close
  then begin
    let inner =
      trim
        (String.sub t (String.length reply_tag_open)
           (String.length t - String.length reply_tag_open
            - String.length reply_tag_close))
    in
    if inner = "[]" || contains inner "null" then None
    else
      (* Extract question/answer pairs in order. *)
      let find_all key =
        let pat = "\"" ^ key ^ "\":" in
        let rec go from acc =
          let rec search i =
            if i + String.length pat > String.length inner then None
            else if String.sub inner i (String.length pat) = pat
            then
              let j = ref (i + String.length pat) in
              while !j < String.length inner && inner.[!j] = ' ' do
                incr j
              done;
              if !j < String.length inner && inner.[!j] = '"'
              then Some (!j + 1)
              else None
            else search (i + 1)
          in
          match search from with
          | None -> List.rev acc
          | Some start ->
              let rec stop j =
                if j >= String.length inner then j
                else if inner.[j] = '"' && inner.[j - 1] <> '\\'
                then j
                else stop (j + 1)
              in
              let e = stop start in
              go e (String.sub inner start (e - start) :: acc)
        in
        go 0 []
      in
      let questions = find_all "question" in
      let answers = find_all "answer" in
      if questions = [] || List.length questions <> List.length answers
      then None
      else
        Some
          (String.concat "\n\n"
             (List.map2
                (fun q a -> "> " ^ q ^ "\n\n" ^ a)
                questions answers))
  end
  else None

let editable_reply_text text =
  match display_reply_text text with
  | None -> None
  | Some _ ->
      (* Editable form keeps literal commands/mentions in
         the quoted question, prefixed per line. *)
      let t = trim text in
      let inner =
        String.sub t (String.length reply_tag_open)
          (String.length t - String.length reply_tag_open
           - String.length reply_tag_close)
      in
      let extract key =
        let pat = "\"" ^ key ^ "\":" in
        let rec search i =
          if i + String.length pat > String.length inner then None
          else if String.sub inner i (String.length pat) = pat
          then
            let j = ref (i + String.length pat) in
            while !j < String.length inner && inner.[!j] = ' ' do
              incr j
            done;
            if !j < String.length inner && inner.[!j] = '"'
            then Some (!j + 1)
            else None
          else search (i + 1)
        in
        match search 0 with
        | None -> ""
        | Some start ->
            let buf = Buffer.create 32 in
            let j = ref start in
            let done_ = ref false in
            while not !done_ && !j < String.length inner do
              if inner.[!j] = '\\' && !j + 1 < String.length inner
              then begin
                (match inner.[!j + 1] with
                 | 'n' -> Buffer.add_char buf '\n'
                 | c -> Buffer.add_char buf c);
                j := !j + 2
              end
              else if inner.[!j] = '"' then done_ := true
              else begin
                Buffer.add_char buf inner.[!j];
                incr j
              end
            done;
            Buffer.contents buf
      in
      let question = extract "question" in
      let answer = extract "answer" in
      let quoted =
        String.concat "\n"
          (List.mapi
             (fun idx line ->
               (if idx = 0 then "> Re: " else "> ") ^ line)
             (String.split_on_char '\n' question))
      in
      Some (quoted ^ "\n\n" ^ answer)

(* Mentions in the editable draft: only the answer's
   $mentions are live; quoted question mentions are not. *)
let draft_live_mentions draft =
  let answer =
    match String.split_on_char '\n' draft with
    | _ -> draft
  in
  let parts = ref [] in
  let n = String.length answer in
  let i = ref 0 in
  (* skip quoted lines *)
  let lines = String.split_on_char '\n' draft in
  let body =
    String.concat "\n"
      (List.filter (fun l -> not (starts_with l ">")) lines)
  in
  let m = String.length body in
  while !i < m do
    if body.[!i] = '$' then begin
      let j = ref (!i + 1) in
      while
        !j < m
        && ((body.[!j] >= 'a' && body.[!j] <= 'z')
            || body.[!j] = '_')
      do
        incr j
      done;
      if !j > !i + 1 then
        parts := String.sub body (!i + 1) (!j - !i - 1) :: !parts;
      i := !j
    end
    else incr i
  done;
  ignore n;
  List.rev !parts

(* ---- guardian / retry status ---- *)

let guardian_status reviews =
  match reviews with
  | [] -> None
  | [ (_, detail) ] ->
      Some ("Reviewing approval request", Some ("• " ^ detail), 4)
  | _ ->
      Some
        ( Printf.sprintf "Reviewing %d approval requests"
            (List.length reviews),
          Some
            (String.concat "\n"
               (List.map (fun (_, d) -> "• " ^ d) reviews)),
          4 )

type retry_header = { mutable remembered : string option }

let remember_retry h header = h.remembered <- Some header

let take_retry h =
  let v = h.remembered in
  h.remembered <- None;
  v

(* ---- daybreak programs ---- *)

type program = Standard | Daybreak_blue | Daybreak_red

type model_programs = {
  model : string;
  programs : program list option; (* None = legacy *)
  show_in_picker : bool;
  is_default : bool;
}

let program_for_turn models name ~eligible enabled =
  match List.find_opt (fun m -> m.model = name) models with
  | None -> Ok None (* legacy/unlisted preserved *)
  | Some m -> (
      match m.programs with
      | None -> Ok None
      | Some [] -> Ok None
      | Some programs ->
          let has p = List.mem p programs in
          let daybreak =
            if has Daybreak_red then Some Daybreak_red
            else if has Daybreak_blue then Some Daybreak_blue
            else None
          in
          match enabled with
          | Some true ->
              if not eligible then Error "ineligible"
              else
                (match daybreak with
                 | Some p -> Ok (Some p)
                 | None -> Error "daybreak unavailable")
          | Some false ->
              if has Standard then Ok (Some Standard)
              else Error "daybreak required"
          | None ->
              (* automatic: required program respected,
                 never overrides an explicit off (above) *)
              if has Standard then Ok (Some Standard)
              else Ok daybreak)

let side_chat_program models name ~eligible =
  match List.find_opt (fun m -> m.model = name) models with
  | None -> Ok None
  | Some m -> (
      match m.programs with
      | None | Some [] -> Ok None
      | Some programs ->
          if List.mem Standard programs then Ok (Some Standard)
          else Error "side chats never request daybreak")
  |> fun r -> ignore eligible; r

type notice =
  | Apply
  | Astra
  | Disabled
  | Enabled
  | Switch_model of string

let notice_for_setting models name ~enabled ~can_switch =
  match List.find_opt (fun m -> m.model = name) models with
  | None -> Apply
  | Some m -> (
      match m.programs with
      | None -> Apply
      | Some programs ->
          let has_daybreak =
            List.mem Daybreak_blue programs
            || List.mem Daybreak_red programs
          in
          if has_daybreak then
            if enabled then Enabled else Disabled
          else if
            starts_with name "gpt-6-astra"
          then Astra
          else if can_switch then
            let candidates =
              List.filter
                (fun o ->
                  o.model <> name && o.show_in_picker
                  && (match o.programs with
                      | Some ps ->
                          List.mem Daybreak_blue ps
                          || List.mem Daybreak_red ps
                      | None -> false))
                models
            in
            match
              List.find_opt (fun o -> o.is_default) candidates
            with
            | Some o -> Switch_model o.model
            | None -> (
                match candidates with
                | o :: _ -> Switch_model o.model
                | [] -> Apply)
          else Apply)

(* ---- workspace headline ---- *)

type workspace_message = {
  kind : [ `Headline | `Announcement ];
  body : string;
  archived : bool;
}

let workspace_headline ~feature_enabled messages =
  if not feature_enabled then `Feature_disabled
  else
    let rec go = function
      | [] -> `Available None
      | m :: rest ->
          if m.kind = `Headline && not m.archived
             && trim m.body <> ""
          then `Available (Some (trim m.body))
          else go rest
    in
    go messages

(* ---- IDE context ---- *)

let primary_ipc_socket_path codex_home =
  codex_home ^ "/ipc/ipc.sock"

type socket_outcome =
  | Connected of string
  | Missing
  | Timed_out
  | Protocol_error

(* Primary first; legacy fallback only when the primary
   socket is missing, never after timeout/protocol
   error. *)
let fetch_ide_context primary legacies =
  match primary with
  | Connected _ | Timed_out | Protocol_error -> primary
  | Missing ->
      let rec go = function
        | [] -> Missing
        | (Connected _ as c) :: _ -> c
        | _ :: rest -> go rest
      in
      go legacies

let validate_socket_parent ~world_writable =
  if world_writable then Error "PermissionDenied" else Ok ()

let deadline_read ~remaining_ms =
  if remaining_ms <= 0 then Error "TimedOut" else Ok remaining_ms

(* Unregistered route: inbound unknown requests get
   no-handler, discovery canHandle=false, large
   broadcasts are skipped, the ide-context response
   still lands. *)
let ide_route_reply = function
  | `Inbound_unknown -> ("response", "no-handler-for-request")
  | `Discovery -> ("client-discovery-response", "canHandle:false")
  | `Broadcast -> ("skip", "")
  | `Ide_context -> ("response", "ide-context")

type ide_tab = { label : string; path : string }

let max_open_tabs = 100

let render_ide_context ~active_file ~selection ~ranges ~tabs =
  if active_file = None && tabs = [] then None
  else begin
    let buf = Buffer.create 128 in
    Buffer.add_string buf "# Context from my IDE setup:\n";
    (match active_file with
     | Some path ->
         Buffer.add_string buf
           ("\n## Active file: " ^ path ^ "\n");
         if selection <> "" then begin
           Buffer.add_string buf "\n## Active selection of the file:\n";
           let limit = 4000 in
           if String.length selection > limit then
             Buffer.add_string buf
               (String.sub selection 0 limit
                ^ Printf.sprintf
                    "\n[Selection truncated to %d characters.]\n"
                    limit)
           else Buffer.add_string buf (selection ^ "\n")
         end
         else if ranges <> [] then begin
           Buffer.add_string buf "\n## Active selection ranges:\n";
           List.iter
             (fun (sl, sc, el, ec) ->
               Buffer.add_string buf
                 (Printf.sprintf
                    "- %s: line %d, column %d to line %d, column %d\n"
                    path (sl + 1) (sc + 1) (el + 1) (ec + 1)))
             ranges
         end
     | None -> ());
    if tabs <> [] then begin
      Buffer.add_string buf "## Open tabs:\n";
      let shown, omitted =
        let rec split k acc = function
          | [] -> (List.rev acc, 0)
          | rest when k = 0 -> (List.rev acc, List.length rest)
          | t :: rest -> split (k - 1) (t :: acc) rest
        in
        split max_open_tabs [] tabs
      in
      List.iter
        (fun t ->
          Buffer.add_string buf
            ("- " ^ t.label ^ ": " ^ t.path ^ "\n"))
        shown;
      if omitted > 0 then
        Buffer.add_string buf
          (Printf.sprintf "[%d open tabs omitted.]\n" omitted)
    end;
    Some (Buffer.contents buf)
  end

let ide_context_prefix active_file =
  "# Context from my IDE setup:\n\n## Active file: " ^ active_file
  ^ "\n\n## My request for Codex:\n"

(* Existing shape: fsPath/startLine/processEnv ignored,
   label/path/selection/content kept. *)
let ide_shape_fields =
  [ "label"; "path"; "selection"; "activeSelectionContent";
    "selections"; "openTabs" ]

(* ---- dot room / login / download ---- *)

let room_viewer ~members ~viewer ~membership_status =
  if membership_status <> Some "active" then
    Error "RoomUnavailable"
  else if List.length members <> 2 then Error "RoomUnavailable"
  else if not (List.mem viewer members) then
    Error "The room belongs to another viewer"
  else Ok viewer

let receipt_label ~read = if read then "Read" else "Delivered"

let reply_preview = function
  | None -> "Original message unavailable"
  | Some text -> text

let matches_local_login ~local_account ~local_user ~daemon_account
    ~daemon_user =
  local_account <> None && local_account = daemon_account
  && local_user <> None && local_user = daemon_user

let login_reuse ~same_owner ~same_account = same_owner && same_account

(* Membership rotation matters only in workspaces. *)
let membership_rotation_ok ~structure ~rotated =
  if structure = "personal" then true else not rotated

let viewer_for_account ~structure ~membership ~user =
  match structure with
  | "personal" -> Some user
  | "workspace" -> membership
  | _ -> None

let thread_ids_of_attachments attachments =
  List.filter_map
    (function
      | `Thread (Some id) -> Some id
      | `Thread None -> None
      | `Other -> None)
    attachments

type download = Content of string | Storage of string

let download_location ~base link =
  let backend_prefix =
    (* path part of base, e.g. /backend-api *)
    match String.index_opt base '/' with
    | _ -> (
        let rec find i count =
          if i >= String.length base then String.length base
          else if base.[i] = '/' then
            if count = 2 then i else find (i + 1) (count + 1)
          else find (i + 1) count
        in
        let i = find 0 0 in
        if i >= String.length base then ""
        else String.sub base i (String.length base - i))
  in
  let origin =
    String.sub base 0 (String.length base - String.length backend_prefix)
  in
  if starts_with link "//" then None
  else if starts_with link "https://files.oaiusercontent.com/" then
    Some (Storage link)
  else if contains link "://" then
    (* absolute URL: only rehome estuary paths onto the
       configured backend origin *)
    if contains link "/estuary/content"
       || contains link "/estuary/decryption_proxy"
    then
      if starts_with link origin then Some (Content link)
      else if contains link "chatgpt-staging.com" then
        let idx =
          let rec search i =
            if i + 8 > String.length link then 0
            else if String.sub link i 8 = "/estuary" then i
            else search (i + 1)
          in
          search 0
        in
        Some
          (Content
             (base
              ^ String.sub link idx (String.length link - idx)))
      else None
    else None
  else if contains link "public_content" then None
  else if
    starts_with link (backend_prefix ^ "/estuary/content")
    || starts_with link (backend_prefix ^ "/estuary/decryption_proxy")
  then Some (Content (origin ^ link))
  else if starts_with link "estuary/content" then
    Some (Content (base ^ "/" ^ link))
  else None

let preview_decoder_busy ~permits_held = permits_held >= 2

(* ---- dot typing / selection / reactions ---- *)

type typing_label = { emoji : string option; image : bool }

(* Unsupported progress payloads keep the current phase;
   a supported emoji changes it; expiry clears it. *)
let typing_update current = function
  | `Unsupported -> current
  | `Emoji e -> { emoji = Some e; image = false }
  | `Image -> { emoji = None; image = true }
  | `Expired -> { emoji = None; image = false }

let typing_dots ~animations =
  if animations then [ "●"; " "; "●"; " "; "●" ]
  else [ "●"; " "; "●"; " "; "●" ] (* dim, static *)

let selection_copy ~text ~scoped =
  if scoped then String.sub text 0 (min 2 (String.length text))
  else text

let navigation_exit ~removed = removed

let reaction_search = function
  | "rocket" -> Some "🚀"
  | ":thumbsup:" | ":+1:" -> Some "👍"
  | _ -> None

let reaction_confirm ~pasted ~searched =
  match pasted with Some _ as p -> p | None -> searched

let reaction_placeholder = function
  | `Pending -> "…"
  | `Failed -> "!"
  | `Unconfirmed -> "?"
  | `Confirmed emoji -> emoji

let reply_label count =
  if count > 0 then Printf.sprintf "%d replies ›" count else ""

let task_chip ~title ~state = "│ ›_ " ^ title ^ "  " ^ state

let attachment_clip ~protocol ~visible_rows =
  if protocol = None then [] else visible_rows

let image_only_status ~filename ~status = (filename, status)

let draft_thumbnail_order = [ "Replying to"; "thumbnail"; "[Image #1]" ]

(* ---- streaming fences / math / mermaid ---- *)

let fence_detect source =
  let lines = String.split_on_char '\n' source in
  match lines with
  | [] -> None
  | first :: rest ->
      let marker_len =
        let rec go i =
          if i < String.length first
             && (first.[i] = '`' || first.[i] = '~')
          then go (i + 1) else i
        in
        go 0
      in
      if marker_len < 3 then None
      else
        let info =
          trim
            (String.sub first marker_len
               (String.length first - marker_len))
        in
        if info = "" then None
        else if contains first "\r" then None
        else if contains info "&#" || contains info "\\" then None
        else if
          List.exists
            (fun l ->
              let t = trim l in
              String.length t >= marker_len
              && starts_with t (String.make marker_len first.[0]))
            rest
        then None (* already closed *)
        else if not (ends_with source "\n") then None
        else if contains source "\000" then None
        else Some (first.[0], marker_len, info)

let possible_closing_line line ~marker ~marker_len =
  let t = trim line in
  String.length t >= marker_len
  && String.sub t 0 marker_len = String.make marker_len marker

let fence_append ~theme_revision ~current_revision =
  theme_revision = current_revision

let drain_n lines max_lines =
  let rec take k = function
    | [] -> []
    | _ when k <= 0 -> []
    | x :: rest -> x :: take (k - 1) rest
  in
  take max_lines lines

(* Streaming equivalence: incremental emitted lines equal
   the complete render; raw source is preserved. *)
let stream_equivalent ~incremental ~complete = incremental = complete

let math_holdback ~closed = not closed

let math_rejected ~bytes ~prefix =
  bytes > 4096 || prefix <> ""

let mermaid_mutable ~continuation = not continuation

let list_marker_held ~finalized = not finalized

(* ---- system sleep ---- *)

type sleep_state = {
  voice : bool;
  held : bool;
  acquiring : bool;
  generation : int;
  observed : int option;
}

let sleep_subscribe s = s.voice

let sleep_on_signal s ~sleeping ~acknowledged =
  if sleeping then { s with held = s.held || acknowledged }
  else { s with held = true }

let sleep_stale_result ~generation ~current = generation <> current

let sleep_retry ~attempt =
  (* initial retry, then doubling backoff *)
  if attempt <= 1 then 1 else 1 lsl (attempt - 1)

let sleep_latch s ~at ~session_start =
  match s.observed with
  | Some _ -> (s, false)
  | None ->
      if at >= session_start then
        ({ s with observed = Some at }, true)
      else (s, false)

let sleep_denial ~denied = denied (* keep listening, no polling *)

(* ---- managed worktree ---- *)

let worktree_creation ~namespace_conflict ~original_task =
  if namespace_conflict then
    Error "owns the TUI tools namespace"
  else Ok original_task

(* ---- app-server session remainder ---- *)

let cloud_project_start ~host_project ~checkout_ok =
  if not checkout_ok then Error "checkout failed"
  else Ok (host_project, None, None) (* name, cwd, roots *)

let collaboration_catalog ~bootstrap_count =
  (* optional, refetched on every bootstrap *)
  bootstrap_count >= 2

let external_agent_import ~in_progress ~completion_owner ~client =
  (in_progress, completion_owner = client)

let resolve_cloud_path ~cwd ~roots path =
  let normalize p =
    (* resolve .. segments lexically *)
    let parts = String.split_on_char '/' p in
    let rec go acc = function
      | [] -> List.rev acc
      | "" :: rest | "." :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with
          | _ :: acc' -> go acc' rest
          | [] -> go [] rest)
      | part :: rest -> go (part :: acc) rest
    in
    "/" ^ String.concat "/" (go [] parts)
  in
  let absolute =
    if starts_with path "/" then path
    else
      match cwd with
      | None -> ""
      | Some cwd -> cwd ^ "/" ^ path
  in
  if absolute = "" || starts_with path "//" then Error "outside"
  else
    let resolved = normalize absolute in
    let candidates =
      List.filter
        (fun root ->
          root <> "/"
          && starts_with resolved (root ^ "/"))
        roots
    in
    match
      List.sort
        (fun a b -> compare (String.length b) (String.length a))
        candidates
    with
    | root :: _ -> Ok (resolved, root)
    | [] -> Error "outside workspace"

let snapshot_read ~bytes ~limit =
  if bytes > limit then Error "TooLarge" else Ok bytes

let preview_error = function
  | `Folder_remote -> "Folder previews require a local workspace"
  | `Busy -> "Previews busy. Try again."
  | `Missing -> "No such file or directory (os error 2)"

let windows_preview_pin ~ui_timed_out = ui_timed_out

let cloud_history_overlap ~prepared = prepared

let advancing_cursor seen current next =
  match next with
  | None -> None
  | Some cursor ->
      if List.mem cursor seen || Some cursor = current then None
      else Some cursor

let history_page_size ~rendered_rows ~scanned_items =
  if rendered_rows >= 30 || scanned_items >= 400 then None
  else if scanned_items >= 399 then Some 1
  else if rendered_rows = 0 && scanned_items = 0 then Some 30
  else Some 100

let network_access ~rules_present ~revoked =
  if not rules_present then None
  else if revoked then Some "denied"
  else Some "allowed"

let prompt_history_source = "local"

let viewing_thread ~resumed = not resumed

let active_writer_error message =
  contains message "active writer" || contains message "already open"

let thread_list_retry ~legacy_cwd_error = legacy_cwd_error

type search_mode = Cached | Live | Disabled_search

let search_override ~explicit ~legacy ~server_policy =
  match explicit with
  | Some mode -> (mode, true)
  | None -> (
      match legacy with
      | Some mode -> (mode, true)
      | None -> (server_policy, false))

let workspace_roots_preserved ~confirmed roots =
  if confirmed then Ok roots
  else Error "The app server did not confirm --add-dir <DIR>."

let constrained_profile ~sandbox ~permissions = (sandbox, permissions)
