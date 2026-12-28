(* Precision corners, round 18: terminal_hyperlinks full
   body (non-bidi) + /diff precision restatement.

   Upstream (52baeae): terminal_hyperlinks.rs (1765;
   bidi submodule transcribed rounds 7-10, paragraph/
   source models in codex_bidi_masking), get_git_diff.rs
   precision edges (body round 14).  Semantic links are
   carried separately from visible text; OSC 8 bytes
   never affect geometry; annotations apply only at
   buffer/scrollback paint.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_util width/grapheme engine carried in
   Codex_buffer_grapheme_diff (reused in code), tui_notty paint/
   OSC, tui_message markdown/diff kernel, mini/mini_live
   scrollback, tui_dialog picker, permission.ml hybrid
   popup.  Link policy/trust rules are codex surface,
   new-written.  0 lines moved. *)

let display_width = Codex_buffer_grapheme_diff.display_width
let graphemes = Codex_buffer_grapheme_diff.graphemes

let max_hyperlink_destination_bytes = 8 * 1024

type link_origin = Plain | Markdown of int | Bare of int

type link_source = {
  occurrence_id : int;
  origin : link_origin;
  has_file_environment : bool;
}

let markdown_offset = function
  | Markdown n -> Some n
  | Bare _ | Plain -> None

type destination_kind =
  | Agent of string
  | Dot_exchange
  | Web
  | Trusted_file
  | Document of (int * int option * (int * int option) option) option
(* Document location: (start_line, start_col, end option) *)

type terminal_link = {
  columns : int * int;
  destination : string;
  kind : destination_kind;
  source : link_source;
}

(* PartialEq excludes source provenance (streaming vs full
   render); Debug likewise omits source.  same_occurrence
   requires same Arc id + kind + destination. *)
let link_eq a b =
  a.columns = b.columns && a.destination = b.destination
  && a.kind = b.kind

let same_occurrence a b =
  a.source.occurrence_id = b.source.occurrence_id
  && a.kind = b.kind && a.destination = b.destination

let is_document link =
  match link.kind with Document _ -> true | _ -> false

(* bind_file_environment: only document links, shared
   OnceLock binding cannot be redirected. *)
let bind_file_environment links has_env =
  if not has_env then links
  else
    List.map
      (fun l ->
        if is_document l then
          { l with
            source = { l.source with has_file_environment = true } }
        else l)
      links

type reader_link =
  | Reader_agent of string
  | Reader_external of string
  | Reader_document of string * destination_kind

(* ReaderLink::into_destination: agent codex-agent:<id>;
   document appends :line[:col][-line[:col]]. *)
let reader_into_destination = function
  | Reader_agent id -> "codex-agent:" ^ id
  | Reader_external url -> url
  | Reader_document (path, Document (Some (line, col, end_))) ->
      let point sep (l, c) =
        sep ^ string_of_int l
        ^ (match c with
           | Some c -> ":" ^ string_of_int c | None -> "")
      in
      path ^ point ":" (line, col)
      ^ (match end_ with
         | Some e -> point "-" e | None -> "")
  | Reader_document (path, _) -> path

let safe_workspace_extensions =
  [ "rs"; "go"; "c"; "cc"; "cpp"; "h"; "hpp"; "java"; "kt";
    "swift"; "toml"; "json"; "yaml"; "yml"; "md"; "txt";
    "css" ]

let extension_of path =
  match String.rindex_opt path '.' with
  | None -> None
  | Some i ->
      let ext =
        String.sub path (i + 1) (String.length path - i - 1)
      in
      if String.contains ext '/' then None else Some ext

(* TrustedWorkspaceFile::validate lexical gate: non-empty,
   <=512 bytes, no ':', no control; backslash->slash;
   not absolute; no empty or dot-leading component; safe
   extension.  Then canonical workspace/target, target
   inside, regular file, extension unchanged, no
   dot-leading relative component (injected verdicts). *)
let trusted_candidate_lexical_ok candidate =
  candidate <> "" && String.length candidate <= 512
  && not (String.contains candidate ':')
  && String.for_all
       (fun c -> Char.code c >= 0x20 && Char.code c <> 0x7f)
       candidate
  &&
  let normalized =
    String.map (fun c -> if c = '\\' then '/' else c) candidate
  in
  not (String.length normalized > 0 && normalized.[0] = '/')
  && List.for_all
       (fun part ->
         part <> "" && part.[0] <> '.')
       (String.split_on_char '/' normalized)
  && (match extension_of normalized with
      | Some ext -> List.mem ext safe_workspace_extensions
      | None -> false)

(* preview_uri: file-link target check + no host (UNC
   never connected on replay).  reader_path: inferred
   convention must match uri convention.  file_url unix:
   '|' -> %7C reparse, no %00, round-trip equality. *)
let preview_uri_ok ~target_ok ~has_host = target_ok && not has_host
let reader_path_ok ~inferred_matches = inferred_matches
let file_url_unix_ok ~has_percent00 ~roundtrip =
  (not has_percent00) && roundtrip

(* viewed_image: image format from path, local file_url
   no host, Windows reparse-point ancestors rejected
   before following, canonical target rechecked, regular
   file.  retarget_to_trusted_file: visualization only,
   debug-assert file scheme; general Markdown never
   promotes file URLs. *)
let viewed_image_ok ~format_ok ~has_host ~reparse_ancestor
    ~canonical_format_ok ~is_file =
  format_ok && not has_host && not reparse_ancestor
  && canonical_format_ok && is_file

(* Destination policy *)
let is_control_cp cp = cp < 0x20 || (cp >= 0x7f && cp <= 0x9f)

let sanitized_destination dest =
  if String.length dest > max_hyperlink_destination_bytes then
    None
  else
    Some
      (String.to_seq dest
       |> Seq.filter (fun c -> not (is_control_cp (Char.code c)))
       |> String.of_seq)
(* Note: upstream filters char::is_control over Unicode;
   byte filter here covers C0/DEL; C1 multibyte is a
   registered golden. *)

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* web_destination: sanitized, WHATWG parse (round 10
   Codex_url_whatwg), scheme http/https, host present;
   returns sanitized original, not serialized parse. *)
let web_destination dest ~parse_ok ~scheme ~has_host =
  match sanitized_destination dest with
  | None -> None
  | Some safe ->
      if parse_ok && (scheme = "http" || scheme = "https")
         && has_host
      then Some safe else None

let trusted_file_destination dest ~parse_ok ~scheme ~to_path_ok =
  match sanitized_destination dest with
  | None -> None
  | Some safe ->
      if parse_ok && scheme = "file" && to_path_ok then
        Some safe
      else None

(* markdown_destination: thread id passes verbatim, else
   web policy. *)
let markdown_destination dest ~is_thread_id ~web =
  if is_thread_id then Some dest else web

(* terminal_destination by kind; reader_destination:
   document only when documents enabled, else terminal;
   sidebar: document dir / trusted / agent / dot -> None,
   document/web -> reader(true); interaction: dot and
   thread-id destinations verbatim, else terminal. *)
let terminal_destination_kind = function
  | Document _ | Agent _ | Dot_exchange -> `None
  | Web -> `Web_policy
  | Trusted_file -> `Trusted_policy

let sidebar_destination_ok link =
  match link.kind with
  | Document _ ->
      not (String.length link.destination > 0
           && link.destination.[String.length link.destination - 1]
              = '/')
  | Web -> true
  | Trusted_file | Agent _ | Dot_exchange -> false

let dot_exchange_destination message =
  "codex-dot-replies:" ^ message
let agent_destination id = id

(* source_text_width: ASCII fast path display_width;
   else per-grapheme sum (lam-alef counts painted
   graphemes, not ligature width). *)
let source_text_width text =
  if String.for_all (fun c -> Char.code c < 0x80) text then
    display_width text
  else
    graphemes text
    |> List.fold_left (fun acc g -> acc + display_width g) 0

(* HyperlinkLine ops: push_span only links when markdown
   destination resolves, clearing source either way;
   push_linked_span skips zero-width link; clip retains
   non-empty after min(end,width); resolve_span_styles
   keeps line bg, patches style onto spans. *)
let clip_columns (s, e) width =
  let e = min e width in
  if s < e then Some (s, e) else None

let prefix_shift links shift =
  List.map
    (fun l ->
      let (s, e) = l.columns in
      { l with columns = (s + shift, e + shift) })
    links

(* prefix_hyperlink_lines: initial vs subsequent prefix,
   shift by display width, source prefix_bytes += byte
   len, continuation indent gets subsequent prefix at 0.
   retain_initial_prefix: rfind label in indent, only
   shared-text rows updated, first row range starts 0,
   prefix_bytes shrinks, styles patched+shifted,
   labelled_body recorded when copy present. *)
let retain_prefix_plan ~label_found ~shared_text ~is_first =
  label_found && shared_text && (is_first || true)

(* adaptive_wrap: lines after first use subsequent indent
   as initial; source continuation_indent set before
   remap.  annotate_web_urls over concatenated span text.
   with_detected_web_links: truncated drops final token;
   detected links added only when non-overlapping with
   explicit; sorted by start only when mutated. *)
let detected_link_added ~existing ~candidate =
  not
    (List.exists
       (fun (s, e) ->
         s < snd candidate && fst candidate < e)
       existing)

let truncate_final_token text =
  match String.rindex_opt text ' ' with
  | Some i -> String.sub text 0 i
  | None ->
      (match String.rindex_opt text '\t' with
       | Some i -> String.sub text 0 i
       | None -> "")

(* project_hyperlink_columns: intersect + translate. *)
let project_columns links (src_s, src_e) prefix =
  List.filter_map
    (fun l ->
      let first = max (fst l.columns) src_s in
      let last = min (snd l.columns) src_e in
      if first < last then
        Some
          { l with
            columns =
              (prefix + first - src_s, prefix + last - src_s) }
      else None)
    links

(* remap_source_wrapped_line: range clipped to text len
   (cursor sentinel), source column advances over skipped
   bytes only when links exist, prefix columns from
   prefix_bytes slice.  remap_wrapped_line legacy:
   whitespace-only source clones provenance; boundary
   whitespace skipped; longest suffix-of-rendered that
   prefixes remaining source; per-grapheme link ranges
   merged by push_link_range same-occurrence contiguous. *)
let push_link_range existing range link =
  if fst range >= snd range then existing
  else
    match List.rev existing with
    | prev :: rest
      when same_occurrence prev link
           && snd prev.columns = fst range ->
        List.rev rest
        @ [ { prev with columns = (fst prev.columns, snd range) } ]
    | _ -> existing @ [ { link with columns = range } ]

let longest_suffix_matching_prefix rendered source =
  let rec go i =
    if i >= String.length rendered then None
    else
      let suffix =
        String.sub rendered i (String.length rendered - i)
      in
      if starts_with source suffix then Some i else go (i + 1)
  in
  go 0
(* Upstream iterates grapheme indices; byte scan here,
   grapheme-boundary exactness registered golden. *)

(* web_link_ranges: split_whitespace tokens located in
   order; leading punctuation set stripped;
   trailing_url_end balances; destination must pass web
   policy. *)
let is_leading_punctuation c =
  String.contains "()[]{}<>,.;!'\"" c

let trailing_url_end candidate =
  let balances = Array.make 4 0 in
  String.iter
    (fun c ->
      match c with
      | '(' -> balances.(0) <- balances.(0) + 1
      | ')' -> balances.(0) <- balances.(0) - 1
      | '[' -> balances.(1) <- balances.(1) + 1
      | ']' -> balances.(1) <- balances.(1) - 1
      | '{' -> balances.(2) <- balances.(2) + 1
      | '}' -> balances.(2) <- balances.(2) - 1
      | '<' -> balances.(3) <- balances.(3) + 1
      | '>' -> balances.(3) <- balances.(3) - 1
      | _ -> ())
    candidate;
  let balance_index = function
    | ')' -> Some 0 | ']' -> Some 1
    | '}' -> Some 2 | '>' -> Some 3
    | _ -> None
  in
  let rec go end_ =
    if end_ = 0 then 0
    else
      let ch = candidate.[end_ - 1] in
      let trim =
        match balance_index ch with
        | Some i ->
            let unmatched = balances.(i) < 0 in
            balances.(i) <- balances.(i) + 1;
            unmatched
        | None ->
            String.contains ",.;!'\"" ch
            || (ch = '?'
                && end_ >= 2
                &&
                match balance_index candidate.[end_ - 2] with
                | Some i -> balances.(i) < 0
                | None -> false)
      in
      if trim then go (end_ - 1) else end_
  in
  go (String.length candidate)

let web_link_ranges text ~destination_of =
  (* whitespace tokens with byte ranges *)
  let tokens =
    let rec go i acc =
      if i >= String.length text then List.rev acc
      else if text.[i] = ' ' || text.[i] = '\t'
              || text.[i] = '\n' || text.[i] = '\r'
      then go (i + 1) acc
      else
        let rec stop j =
          if j < String.length text
             && not (String.contains " \t\n\r" text.[j])
          then stop (j + 1) else j
        in
        let j = stop i in
        go j ((i, String.sub text i (j - i)) :: acc)
    in
    go 0 []
  in
  List.filter_map
    (fun (raw_start, token) ->
      let rec lead i =
        if i < String.length token
           && is_leading_punctuation token.[i]
        then lead (i + 1) else i
      in
      let trimmed_start = lead 0 in
      let trimmed_end =
        trailing_url_end
          (String.sub token trimmed_start
             (String.length token - trimmed_start))
        + trimmed_start
      in
      if trimmed_start >= trimmed_end then None
      else
        let range =
          (raw_start + trimmed_start, raw_start + trimmed_end)
        in
        let candidate =
          String.sub text (fst range) (snd range - fst range)
        in
        match destination_of candidate with
        | Some dest -> Some (range, dest)
        | None -> None)
    tokens

(* osc8_hyperlink / strip_osc8 (test): BEL or ST
   terminators; only web destinations receive OSC8. *)
let osc8 destination text ~web_ok =
  if web_ok then
    "\027]8;;" ^ destination ^ "\007" ^ text ^ "\027]8;;\007"
  else text

let strip_osc8 text =
  let buf = Buffer.create (String.length text) in
  let n = String.length text in
  let rec go i =
    if i >= n then Buffer.contents buf
    else if i + 5 <= n && String.sub text i 5 = "\027]8;;" then
      let rec skip j =
        if j >= n then j
        else if text.[j] = '\007' then j + 1
        else if j + 1 < n && text.[j] = '\027'
                && text.[j + 1] = '\\'
        then j + 2
        else skip (j + 1)
      in
      go (skip (i + 5))
    else begin
      Buffer.add_char buf text.[i];
      go (i + 1)
    end
  in
  go 0

(* decorate_spans: no links -> control graphemes filtered;
   else per-grapheme, control skipped but column advances,
   link transitions close/open OSC8, same-style spans
   merged, final close appended to last span. *)
let decorate_transition ~active ~selected =
  if active = selected then `Keep
  else if selected = None then `Close
  else `Close_then_open

(* mark_buffer_hyperlinks: zero area / no links no-op;
   rendered height max(1,line_count), scroll window,
   Skip cells and wide trailing columns skipped,
   ForcedWidth(max(1,cell_width)), symbol wrapped OSC8.
   mark_url: cyan+underlined; mark_underlined: underlined;
   both skip Skip/blank, web policy gate. *)
let mark_cell_plan ~diff_skip ~blank ~matches ~web_ok =
  web_ok && not diff_skip && not blank && matches

let forced_width cell_width = max 1 cell_width

(* ---- /diff precision (get_git_diff.rs) ---- *)

(* Exit 1 accepted for diff (differences or unreadable
   --no-index), other non-zero error "git {args:?} failed
   with status {code}"; stdout capture requires success;
   filter-config exit 0/1 ok; untracked vanished file:
   exit1 + empty stdout + non-empty stderr -> warning,
   other patches kept; staged failure -> warning +
   empty staged; warnings prepended before format_diff
   headings; nested repo dirs (trailing /) skipped. *)
let diff_exit_accepted code = code = 0 || code = 1
let filter_config_exit_accepted code = code = 0 || code = 1
let untracked_vanished ~exit_code ~stdout_empty ~stderr_empty =
  exit_code = 1 && stdout_empty && not stderr_empty
let staged_warning =
  "Warning: incomplete diff. Staged changes are unavailable.\n"
let unsupported_path_warning line =
  "Warning: incomplete diff. Unsupported untracked path "
  ^ line ^ ".\n"
let could_not_compare_warning file =
  "Warning: incomplete diff. Could not compare \"" ^ file
  ^ "\".\n"

let format_diff staged working =
  if staged = "" then working
  else
    "\027[1mStaged\027[0m\n" ^ staged
    ^ (if working = "" then ""
       else "\n\027[1mUnstaged and untracked\027[0m\n" ^ working)

(* Worktree probe: permission-profile failure preserved
   unless exit128 exact not-a-repo stderr; fields
   true/cdup/git-dir; empty cdup -> no root args;
   missing root/git-dir error wordings. *)
let not_a_repo_stderr =
  "fatal: not a git repository (or any of the parent directories): .git"
let probe_errors =
  [ "git rev-parse did not return the worktree root";
    "git rev-parse did not return the Git directory" ]
