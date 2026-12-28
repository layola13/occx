(* Composer editing corners, round 5.
   Upstream: bottom_pane/chat_composer/
   completion_target.rs (current_prefixed_token_range
   arbitration for @/$ sigils, dollar_query_kind),
   popup_state.rs (DismissedToken identity),
   paste_input.rs (apply_paste classification:
   blockquote continuation, large-paste collapse,
   image-path gate, shell-prefix interpretation),
   chat_composer.rs next_large_paste_placeholder /
   sync_bash_mode_from_text, mention_codec.rs
   (is_mention_name_char, ends_plaintext_mention,
   is_common_env_var).
   ococ reuse: lib/tui_input.ml editor/grapheme kernel
   and paste folding shape are wiring targets;
   Codex_composer/Codex_mentions/Codex_paste_burst
   carry the basic triggers. New here because sigil
   arbitration across separator whitespace, atomic
   element boundaries, shell-vs-skill $ classification
   and blockquote paste are codex composer semantics. *)

(* --- byte/char helpers (offsets are bytes, as upstream) --- *)

let is_whitespace_cp cp =
  cp = 0x20 || (cp >= 0x09 && cp <= 0x0D) || cp = 0x85 || cp = 0xA0
  || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F || cp = 0x3000

(* horizontal whitespace excludes line-break chars:
   \n \r VT FF NEL LS PS never provide affinity *)
let is_horizontal_whitespace_cp cp =
  is_whitespace_cp cp
  && not
       (cp = 0x0A || cp = 0x0D || cp = 0x0B || cp = 0x0C || cp = 0x85
       || cp = 0x2028 || cp = 0x2029)

(* (cp, byte_start, byte_len) list *)
let chars_with_offsets s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else begin
      let c = Char.code s.[i] in
      let len, cp =
        if c < 0x80 then (1, c)
        else if c < 0xE0 && i + 1 < n then
          (2, ((c land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if c < 0xF0 && i + 2 < n then
          ( 3,
            ((c land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if i + 3 < n then
          ( 4,
            ((c land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, 0xFFFD)
      in
      go (i + len) ((cp, i, len) :: acc)
    end
  in
  go 0 []

let char_count s = List.length (Codex_fuzzy_match.codepoints s)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

(* --- mention_codec.rs --- *)

let is_mention_name_char byte =
  (byte >= Char.code 'a' && byte <= Char.code 'z')
  || (byte >= Char.code 'A' && byte <= Char.code 'Z')
  || (byte >= Char.code '0' && byte <= Char.code '9')
  || byte = Char.code '_' || byte = Char.code '-'

let common_env_vars =
  [ "PATH"; "HOME"; "USER"; "SHELL"; "PWD"; "TMPDIR"; "TEMP"; "TMP"; "LANG";
    "TERM"; "XDG_CONFIG_HOME" ]

let is_common_env_var name =
  List.mem (String.uppercase_ascii name) common_env_vars

(* ends_plaintext_mention (@): end of text, ASCII
   whitespace, '.' not followed by name-ish char, or
   any byte that is not '.'/'/'\\'/alphanumeric/_/-.
   So "@foo.bar" and "@foo/bar" do NOT end at foo. *)
let ends_plaintext_mention text index =
  let n = String.length text in
  if index >= n then true
  else begin
    let byte = Char.code text.[index] in
    let ascii_ws = byte = 0x20 || (byte >= 0x09 && byte <= 0x0D) in
    let alnum =
      (byte >= Char.code '0' && byte <= Char.code '9')
      || (byte >= Char.code 'a' && byte <= Char.code 'z')
      || (byte >= Char.code 'A' && byte <= Char.code 'Z')
    in
    ascii_ws
    || (byte = Char.code '.'
        && (index + 1 >= n
            ||
            let next = Char.code text.[index + 1] in
            let next_ws = next = 0x20 || (next >= 0x09 && next <= 0x0D) in
            let next_alnum =
              (next >= Char.code '0' && next <= Char.code '9')
              || (next >= Char.code 'a' && next <= Char.code 'z')
              || (next >= Char.code 'A' && next <= Char.code 'Z')
            in
            next_ws
            || ((not next_alnum) && next <> Char.code '_' && next <> Char.code '-')))
    || (byte <> Char.code '.' && byte <> Char.code '/' && byte <> Char.code '\\'
        && (not alnum) && byte <> Char.code '_' && byte <> Char.code '-')
  end

(* ends_plaintext_at_dollar_mention ($): any byte that
   is not a mention-name char ends it (incl. '.'). *)
let ends_plaintext_at_dollar_mention text index =
  index >= String.length text
  || not (is_mention_name_char (Char.code text.[index]))

(* --- completion_target.rs dollar classification --- *)

type dollar_query_kind =
  | Completable
  | Shell_variable
  | Definite_shell_parameter
  | Ambiguous_shell_parameter
  | Invalid

(* Name = leading run of non-ASCII bytes, mention-name
   chars, or ':' (plugin-qualified). Empty query is
   Completable; name_end 0 is Invalid. All-non-lowercase
   common env var (complete colon-qualified name, so
   $home / $home:search are skills, $HOME is shell)
   is Shell_variable. Numeric-only and exact "-" / "_"
   are Definite; digit- or '-'-leading with more is
   Ambiguous (a loaded mention may use that spelling). *)
let dollar_query_kind query =
  let n = String.length query in
  let name_end = ref 0 in
  while
    !name_end < n
    &&
    let b = Char.code query.[!name_end] in
    b >= 0x80 || is_mention_name_char b || b = Char.code ':'
  do
    incr name_end
  done;
  let name = String.sub query 0 !name_end in
  let no_lowercase =
    let rec go i =
      i >= String.length name
      || ((name.[i] < 'a' || name.[i] > 'z') && go (i + 1))
    in
    go 0
  in
  let is_shell_var = no_lowercase && is_common_env_var name in
  let first = if name = "" then None else Some name.[0] in
  let is_shell_parameter =
    match first with
    | Some ('-' | '0' .. '9') -> true
    | _ -> false
  in
  let is_numeric =
    name <> ""
    &&
    let rec go i =
      i >= String.length name || (name.[i] >= '0' && name.[i] <= '9' && go (i + 1))
    in
    go 0
  in
  if query = "" then Completable
  else if !name_end = 0 then Invalid
  else if is_shell_var then Shell_variable
  else if is_numeric || name = "-" || name = "_" then Definite_shell_parameter
  else if is_shell_parameter then Ambiguous_shell_parameter
  else Completable

let dollar_query_is_completable query = dollar_query_kind query = Completable

(* --- completion_target.rs token resolution ---
   elements: atomic text-element byte ranges. *)

type range = int * int (* start, end-exclusive *)

let element_id_for_exact_range elements (s, e) =
  List.exists (fun (es, ee) -> es = s && ee = e) elements

(* prefixed_token_range_is_editable: bound when the
   whole range is atomic, or the sigil+name prefix is
   atomic and what follows begins with a terminator
   for that sigil. *)
let prefixed_token_range_is_editable ~text ~elements ~prefix (s, e) token =
  if element_id_for_exact_range elements (s, e) then false
  else begin
    let name_len = ref 0 in
    while
      !name_len < String.length token
      && is_mention_name_char (Char.code token.[!name_len])
    do
      incr name_len
    done;
    let mention_end = s + 1 + !name_len in
    let ends_bound =
      if prefix = '@' then ends_plaintext_mention text mention_end
      else ends_plaintext_at_dollar_mention text mention_end
    in
    not
      (!name_len > 0 && mention_end < e && ends_bound
      && element_id_for_exact_range elements (s, mention_end))
  end

(* prefixed_candidate_range: narrow a whitespace token
   to the editable segment around anchor; atomic
   elements are hard boundaries. If the anchor is
   inside an element the segment is empty at anchor.
   The raw candidate is retained only when the
   segmented one is absent AND the raw token is bound
   (not editable) -- that is how an already-bound
   mention is identified instead of re-completed. *)
let prefixed_candidate_range ~text ~elements (rs, re) anchor prefix allow_empty =
  let raw =
    if rs < 0 || re > String.length text || rs > re then None
    else begin
      let token = String.sub text rs (re - rs) in
      if starts_with token (String.make 1 prefix) then
        Some ((rs, re), String.sub token 1 (String.length token - 1))
      else None
    end
  in
  let segment_start = ref rs and segment_end = ref re in
  let has_boundary = ref false in
  let anchor = max rs (min anchor re) in
  let overlapping =
    List.filter (fun (es, ee) -> es < re && ee > rs) elements
  in
  let rec scan = function
    | [] -> ()
    | (es, ee) :: rest ->
        has_boundary := true;
        if ee <= anchor then begin
          segment_start := ee;
          scan rest
        end
        else if anchor <= es then segment_end := es
        else begin
          segment_start := anchor;
          segment_end := anchor
        end
  in
  scan overlapping;
  if not !has_boundary then raw
  else begin
    let segmented =
      if !segment_start > !segment_end then None
      else begin
        let token =
          String.sub text !segment_start (!segment_end - !segment_start)
        in
        if starts_with token (String.make 1 prefix) then begin
          let query = String.sub token 1 (String.length token - 1) in
          if allow_empty || query <> "" then
            Some ((!segment_start, !segment_end), query)
          else None
        end
        else None
      end
    in
    match segmented with
    | Some _ -> segmented
    | None ->
        (match raw with
         | None -> None
         | Some ((s, e), query) ->
             if
               prefixed_token_range_is_editable ~text ~elements ~prefix (s, e)
                 query
             then None
             else raw)
  end

(* current_prefixed_token_range: resolution considers
   tokens on both sides of same-line separator
   whitespace. Cursor is clamped to a char boundary
   at or before it. Arbitration order transcribed
   from upstream (cursor-starts-token, allow-empty
   sigil ahead, at-separator cross-sigil rules,
   sigil-ahead start-of-token, left else right). *)
let current_prefixed_token_range ~text ~elements ~cursor prefix allow_empty
    ?(dollar_predicate = dollar_query_is_completable) () =
  let n = String.length text in
  let boundaries = List.map (fun (_, s, _) -> s) (chars_with_offsets text) in
  let safe_cursor =
    let c = min cursor n in
    if c = n || List.mem c boundaries then c
    else
      List.fold_left (fun acc b -> if b <= cursor then b else acc) 0 boundaries
  in
  let chars = chars_with_offsets text in
  let before = List.filter (fun (_, s, _) -> s < safe_cursor) chars in
  let after = List.filter (fun (_, s, _) -> s >= safe_cursor) chars in
  let at_whitespace =
    match after with (cp, _, _) :: _ -> is_whitespace_cp cp | [] -> false
  in
  let after_horizontal =
    match List.rev before with
    | (cp, _, _) :: _ -> is_horizontal_whitespace_cp cp
    | [] -> false
  in
  let cursor_starts = after_horizontal && not at_whitespace in
  let next_non_separator =
    List.find_opt (fun (cp, _, _) -> not (is_horizontal_whitespace_cp cp)) after
  in
  let separator_precedes_token =
    match next_non_separator with
    | Some (cp, _, _) -> not (is_whitespace_cp cp)
    | None -> false
  in
  let separator_precedes_completion =
    match next_non_separator with
    | Some (cp, _, _) -> cp = Char.code '$' || cp = Char.code '@'
    | None -> false
  in
  let at_separator =
    (at_whitespace || after_horizontal) && separator_precedes_token
  in
  let end_left =
    if at_separator then begin
      (* trim trailing horizontal whitespace of before *)
      let rec trim = function
        | [] -> 0
        | (cp, s, len) :: rest ->
            if is_horizontal_whitespace_cp cp then trim rest else s + len
      in
      trim (List.rev before)
    end
    else begin
      match List.find_opt (fun (cp, _, _) -> is_whitespace_cp cp) after with
      | Some (_, s, _) -> s
      | None -> n
    end
  in
  let start_left =
    let upto = List.filter (fun (_, s, _) -> s < end_left) chars in
    match
      List.find_opt (fun (cp, _, _) -> is_whitespace_cp cp) (List.rev upto)
    with
    | Some (_, s, len) -> s + len
    | None -> 0
  in
  let ws_len_right =
    let rec go acc = function
      | (cp, _, len) :: rest when is_horizontal_whitespace_cp cp ->
          go (acc + len) rest
      | _ -> acc
    in
    go 0 after
  in
  let start_right = safe_cursor + ws_len_right in
  let end_right =
    let from = List.filter (fun (_, s, _) -> s >= start_right) chars in
    match List.find_opt (fun (cp, _, _) -> is_whitespace_cp cp) from with
    | Some (_, s, _) -> s
    | None -> n
  in
  let token_right =
    if start_right < end_right then
      Some (String.sub text start_right (end_right - start_right))
    else None
  in
  let left =
    prefixed_candidate_range ~text ~elements (start_left, end_left) safe_cursor
      prefix allow_empty
  in
  let right =
    prefixed_candidate_range ~text ~elements (start_right, end_right)
      start_right prefix allow_empty
  in
  let or_else a b = match a with Some _ -> a | None -> b in
  let rest_arbitration () =
    if at_separator then begin
      if after_horizontal && not separator_precedes_completion then right
      else if
        prefix = '$'
        && (match left with Some (_, q) -> not (dollar_predicate q) | None -> false)
        && (match right with Some (_, q) -> dollar_predicate q | None -> false)
      then right
      else if
        prefix = '@'
        && (match right with
            | Some ((s, e), q) ->
                prefixed_token_range_is_editable ~text ~elements ~prefix (s, e) q
            | None -> false)
      then right
      else if
        match left with
        | Some ((s, e), q) ->
            not (prefixed_token_range_is_editable ~text ~elements ~prefix (s, e) q)
        | None -> false
      then or_else right left
      else if
        (match left with Some (_, q) -> q = "" | None -> false)
        && not allow_empty
      then right
      else or_else left right
    end
    else if safe_cursor < n && text.[safe_cursor] = prefix then begin
      let prefix_starts =
        match List.rev before with
        | [] -> true
        | (cp, _, _) :: _ -> is_whitespace_cp cp
      in
      if prefix_starts then or_else right left else left
    end
    else or_else left right
  in
  if cursor_starts then begin
    let right_is_bound =
      match token_right with
      | Some token when token <> "" && (token.[0] = '$' || token.[0] = '@') ->
          let query = String.sub token 1 (String.length token - 1) in
          not
            (prefixed_token_range_is_editable ~text ~elements
               ~prefix:token.[0] (start_right, end_right) query)
      | _ -> false
    in
    if right_is_bound then left else right
  end
  else if allow_empty && safe_cursor < n && text.[safe_cursor] = prefix then begin
    (* Some result = upstream early return; None = fall
       through to separator/sigil arbitration below. *)
    let early =
      let left_fragment = String.sub text start_left (safe_cursor - start_left) in
      if not (starts_with left_fragment (String.make 1 prefix)) then None
      else begin
        let tok = String.sub left_fragment 1 (String.length left_fragment - 1) in
        let all_name =
          let rec go i =
            i >= String.length tok
            || (is_mention_name_char (Char.code tok.[i]) && go (i + 1))
          in
          go 0
        in
        if not all_name then None
        else begin
          let left_range = (start_left, safe_cursor) in
          let left_editable =
            prefixed_token_range_is_editable ~text ~elements ~prefix left_range tok
          in
          if tok = "" || (prefix = '$' && left_editable) then
            Some (Some (left_range, tok))
          else if not left_editable then Some (or_else left right)
          else None
        end
      end
    in
    match early with Some result -> result | None -> rest_arbitration ()
  end
  else rest_arbitration ()

(* --- popup_state.rs DismissedToken ---
   Identity = (query, exact token text incl. sigil,
   ordinal among complete occurrences before it).
   Complete occurrence: delimited by start/end,
   whitespace, or an atomic element edge; bare nested
   sigils do not delimit. Byte offsets may shift. *)
let complete_token_occurrences_before ~text ~elements token before =
  if token = "" then 0
  else begin
    let n = String.length text in
    let count = ref 0 in
    let i = ref 0 in
    while !i + String.length token <= min before n do
      if String.sub text !i (String.length token) = token then begin
        let start = !i and end_ = !i + String.length token in
        let starts_boundary =
          start = 0
          || (let prev = List.filter (fun (_, s, _) -> s < start) (chars_with_offsets text) in
              match List.rev prev with
              | (cp, _, _) :: _ -> is_whitespace_cp cp
              | [] -> true)
          || List.exists (fun (_, ee) -> ee = start) elements
        in
        let ends_boundary =
          end_ >= n
          || (match
                List.find_opt
                  (fun (_, s, _) -> s >= end_)
                  (chars_with_offsets text)
              with
              | Some (cp, _, _) -> is_whitespace_cp cp
              | None -> true)
          || List.exists (fun (es, _) -> es = end_) elements
        in
        if starts_boundary && ends_boundary then incr count
      end;
      incr i
    done;
    !count
  end

type dismissed_token = { query : string; token : string; occurrence : int }

let dismissed_token_new ~text ~elements (s, e) query =
  let token = String.sub text s (e - s) in
  { query;
    token;
    occurrence = complete_token_occurrences_before ~text ~elements token s }

let dismissed_token_matches d ~text ~elements (s, e) query =
  d.query = query
  && e <= String.length text
  && String.sub text s (e - s) = d.token
  && complete_token_occurrences_before ~text ~elements d.token s = d.occurrence

(* --- paste_input.rs classification --- *)

let large_paste_char_threshold = 1000

let normalize_paste_newlines pasted =
  let buf = Buffer.create (String.length pasted) in
  let i = ref 0 in
  while !i < String.length pasted do
    if pasted.[!i] = '\r' then begin
      Buffer.add_char buf '\n';
      if !i + 1 < String.length pasted && pasted.[!i + 1] = '\n' then incr i
    end
    else Buffer.add_char buf pasted.[!i];
    incr i
  done;
  Buffer.contents buf

(* Blockquote paste: current line (before edit target)
   starts with "> ", paste is multiline with some
   non-newline/tab content, blockquote paste enabled,
   not shell mode. One trailing newline is stripped
   before quoting so it does not produce a trailing
   "> "; every remaining newline gains "> " (blank
   lines included). After insertion, "\n\n" is
   appended so the cursor lands in the next block.
   This happens before large-paste collapse, so the
   stored expansion retains the quoting. *)
let blockquote_paste_transform ~enabled ~is_shell ~current_line pasted =
  let has_content =
    let rec go i =
      i < String.length pasted
      && ((pasted.[i] <> '\n' && pasted.[i] <> '\t') || go (i + 1))
    in
    go 0
  in
  if
    enabled && (not is_shell) && starts_with current_line "> "
    && String.contains pasted '\n' && has_content
  then begin
    let body =
      if
        String.length pasted > 0
        && pasted.[String.length pasted - 1] = '\n'
      then String.sub pasted 0 (String.length pasted - 1)
      else pasted
    in
    let buf = Buffer.create (String.length body + 16) in
    String.iter
      (fun c ->
        Buffer.add_char buf c;
        if c = '\n' then Buffer.add_string buf "> ")
      body;
    Some (Buffer.contents buf)
  end
  else None

type paste_decision =
  | Paste_empty (* ends burst, selection untouched *)
  | Paste_history_query (* nonempty into history-search query *)
  | Paste_vim_query
  | Paste_large_collapsed of string (* placeholder *)
  | Paste_image_candidate (* 2..=1000 chars, image paste on *)
  | Paste_literal

(* Order: empty handled by caller apply_paste (true,
   no replacement) -- but history/vim query branches
   run inside apply_paste_with_shell_prefix, where an
   empty paste in history search is ignored and in
   vim query inserts nothing. Large = char_count >
   1000 strictly; image gate is 2..=1000 chars. *)
let classify_paste ~history_search ~vim_query ~image_paste_enabled char_count =
  if history_search then Paste_history_query
  else if vim_query then Paste_vim_query
  else if char_count > large_paste_char_threshold then
    Paste_large_collapsed ""
  else if char_count >= 2 && image_paste_enabled then Paste_image_candidate
  else Paste_literal

(* next_large_paste_placeholder: base "[Pasted Content
   N chars]"; existing base counts as suffix 1,
   "base #k" parses k; next is base when none, else
   "base #(max+1)". Unparseable suffixes ignored. *)
let next_large_paste_placeholder ~pending_labels char_count =
  let base = Printf.sprintf "[Pasted Content %d chars]" char_count in
  let prefix = base ^ " #" in
  let max_suffix = ref 0 in
  List.iter
    (fun label ->
      if label = base then max_suffix := max !max_suffix 1
      else if starts_with label prefix then begin
        let suffix =
          String.sub label (String.length prefix)
            (String.length label - String.length prefix)
        in
        match int_of_string_opt suffix with
        | Some v when v >= 0 -> max_suffix := max !max_suffix v
        | _ -> ()
      end)
    pending_labels;
  if !max_suffix = 0 then base
  else Printf.sprintf "%s #%d" base (!max_suffix + 1)

(* Shell prefix: insert_str interprets '!' only when
   the edit target starts at 0 and text starts with
   '!'; sync_bash_mode then requires shell commands
   enabled, not already bash mode, text starts '!',
   and prepare_shell_prefix success, absorbing the
   1-byte prefix into the prompt. Paste classification
   shares the same target, so a pasted "!cmd" at 0
   enters shell mode, mid-text '!' never does. *)
let inserts_shell_prefix ~target_start text =
  target_start = 0 && starts_with text "!"

let should_sync_bash_mode ~shell_enabled ~is_bash_mode ~prepare_ok text =
  shell_enabled && (not is_bash_mode) && starts_with text "!" && prepare_ok

(* has_paste_window: burst window active, or >= 2
   recent plain chars (a lone IME commit + Enter must
   still submit); disabled burst never has a window. *)
let has_paste_window ~disabled ~in_burst_window ~recent_plain_chars =
  (not disabled) && (in_burst_window || recent_plain_chars >= 2)

(* Typing preview hold: special prefixes are held
   until classification -- non-graphic (except space),
   skill-completion space, '!' at cursor 0 with shell
   enabled, or a textarea that cannot preview. *)
let can_preview_typing ~ch_cp ~skill_space ~shell_enabled ~cursor
    ~can_preview_insertion =
  let graphic = ch_cp >= 0x21 && ch_cp <= 0x7E in
  (graphic || ch_cp = 0x20)
  && (not skill_space)
  && not (ch_cp = Char.code '!' && shell_enabled && cursor = 0)
  && can_preview_insertion
