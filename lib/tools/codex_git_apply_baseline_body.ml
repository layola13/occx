(* git-utils apply/baseline bodies, round 19
   (tools side).  Continuation of
   Codex_git_utils_body (split for the 2000-line
   new-file cap): apply.rs + baseline.rs semantic
   transcription.  Same rules: pure steps over
   injected results, no spawn/fs/network.
   ococ reuse: Codex_git_utils_body helpers and
   Codex_shell_snapshot_body replace_all reused
   unchanged. *)
module Git = Codex_git_utils_body
module Body = Codex_shell_snapshot_body
module Path_body = Codex_utils_path_body
let starts_with = Git.starts_with
let ends_with = Git.ends_with
let strip_prefix = Git.strip_prefix
let split_on = Git.split_on
let trim = Git.trim
let contains_sub = Git.contains_sub
let strip_suffix = Git.strip_suffix
let trim_start_ws = Git.trim_start_ws
let rust_lines = Git.rust_lines
let eq_ignore_ascii_case = Git.eq_ignore_ascii_case
let join_path = Git.join_path
let all_chars = Git.all_chars
let ascii_lower = Git.ascii_lower
let safe_bare_repository_config =
  Git.safe_bare_repository_config

(* ============================================================ *)
(* apply.rs                                                     *)
(* ============================================================ *)
type apply_git_request = {
  cwd : string;
  diff : string;
  revert : bool;
  preflight : bool;
}
type apply_git_result = {
  exit_code : int;
  applied_paths : string list;
  skipped_paths : string list;
  conflicted_paths : string list;
  stdout : string;
  stderr : string;
  cmd_for_log : string;
}
(* CODEX_APPLY_GIT_CFG: comma pairs, trimmed, empty
   or no '=' skipped, each becomes -c <pair>.  These
   precede the safe-bare pin in run_git, so the pin
   wins over a user safe.bareRepository override. *)
let apply_cfg_parts env_value =
  match env_value with
  | None -> []
  | Some cfg ->
      List.concat
        (List.filter_map
           (fun pair ->
             let p = trim pair in
             if p = "" || not (contains_sub p "=") then None
             else Some [ "-c"; p ])
           (split_on ',' cfg))
(* apply_git_patch order: resolve root (rev-parse
   --show-toplevel, only safe-bare pin; nonzero ->
   io Other "not a git repository (exit N): <stderr
   lossy, untrimmed>"), write temp patch.diff,
   stage paths only when revert && !preflight,
   preflight runs apply --check [-R] (no --3way),
   real run apply --3way [-R]; cfg parts in both;
   patch path last.  Paths sorted+deduped. *)
let resolve_git_root_argv =
  [ "-c"; safe_bare_repository_config; "rev-parse";
    "--show-toplevel" ]
let not_a_git_repository_message ~code ~stderr =
  Printf.sprintf "not a git repository (exit %d): %s" code
    stderr
let apply_preflight_argv ~revert ~patch_path =
  [ "apply"; "--check" ]
  @ (if revert then [ "-R" ] else [])
  @ [ patch_path ]
let apply_real_argv ~revert ~patch_path =
  [ "apply"; "--3way" ]
  @ (if revert then [ "-R" ] else [])
  @ [ patch_path ]
let should_stage_before_apply ~revert ~preflight =
  revert && not preflight
let sort_dedup xs =
  let sorted = List.sort String.compare xs in
  let rec go = function
    | a :: (b :: _ as rest) when a = b -> go rest
    | a :: rest -> a :: go rest
    | [] -> []
  in
  go sorted
(* run_git (apply-local): cfg, safe-bare pin, args;
   exit code unwrap_or(-1); lossy stdout/stderr. *)
let apply_run_git_argv ~cfg_parts args =
  cfg_parts @ [ "-c"; safe_bare_repository_config ] @ args
let exit_code_or_minus_one = function
  | Some c -> c
  | None -> -1
(* quote_shell: simple when every char is ascii
   alphanumeric or in -_.:/@%+ (empty string is
   vacuously simple); else single-quote with
   '\'' escaping.  Log form: (cd <cwd> && git ...),
   note cfg parts rendered but safe-bare pin is
   NOT in the log rendering. *)
let quote_shell s =
  let simple =
    all_chars
      (fun c ->
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || contains_sub "-_.:/@%+" (String.make 1 c))
      s
  in
  if simple then s
  else "'" ^ Body.replace_all s ~from:"'" ~to_:"'\\''" ^ "'"
let render_command_for_log ~cwd ~cfg_parts ~args =
  let parts =
    "git" :: List.map quote_shell (cfg_parts @ args)
  in
  Printf.sprintf "(cd %s && %s)" (quote_shell cwd)
    (String.concat " " parts)
(* unescape_c_string: standard C escapes, octal up
   to 3 digits (char::from_u32 gate;
   values here max 0o777 so always valid), unknown
   escape drops the backslash, trailing backslash
   kept. *)
let unescape_c_string input =
  let n = String.length input in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if input.[i] <> '\\' then begin
      Buffer.add_char buf input.[i];
      go (i + 1)
    end
    else if i + 1 >= n then Buffer.add_char buf '\\'
    else
      let next = input.[i + 1] in
      match next with
      | 'n' -> Buffer.add_char buf '\n'; go (i + 2)
      | 'r' -> Buffer.add_char buf '\r'; go (i + 2)
      | 't' -> Buffer.add_char buf '\t'; go (i + 2)
      | 'b' -> Buffer.add_char buf '\008'; go (i + 2)
      | 'f' -> Buffer.add_char buf '\012'; go (i + 2)
      | 'a' -> Buffer.add_char buf '\007'; go (i + 2)
      | 'v' -> Buffer.add_char buf '\011'; go (i + 2)
      | '\\' -> Buffer.add_char buf '\\'; go (i + 2)
      | '"' -> Buffer.add_char buf '"'; go (i + 2)
      | '\'' -> Buffer.add_char buf '\''; go (i + 2)
      | '0' .. '7' ->
          let value = ref (Char.code next - Char.code '0') in
          let j = ref (i + 2) in
          let extra = ref 0 in
          while
            !extra < 2 && !j < n
            && input.[!j] >= '0' && input.[!j] <= '7'
          do
            value :=
              (!value * 8) + (Char.code input.[!j] - Char.code '0');
            incr j;
            incr extra
          done;
          if !value < 256 then
            Buffer.add_char buf (Char.chr !value);
          go !j
      | other -> Buffer.add_char buf other; go (i + 2)
  in
  go 0;
  Buffer.contents buf
(* read_diff_git_token: skip whitespace, optional
   single/double quote; inside quotes backslash
   keeps both chars for later unescape, closing
   quote ends; unquoted ends at whitespace.  Empty
   unquoted -> None; empty quoted -> Some "".
   Quoted tokens unescape_c_string. *)
let read_diff_git_token s start =
  let n = String.length s in
  let i = ref start in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r')
  do
    incr i
  done;
  if !i >= n then None
  else
    let quote =
      if s.[!i] = '"' || s.[!i] = '\'' then begin
        let q = s.[!i] in
        incr i;
        Some q
      end
      else None
    in
    let buf = Buffer.create 32 in
    let stop = ref false in
    while (not !stop) && !i < n do
      let c = s.[!i] in
      match quote with
      | Some q when c = q ->
          incr i;
          stop := true
      | Some _ when c = '\\' ->
          Buffer.add_char buf c;
          incr i;
          if !i < n then begin
            Buffer.add_char buf s.[!i];
            incr i
          end
      | None when c = ' ' || c = '\t' || c = '\r' ->
          stop := true
      | _ ->
          Buffer.add_char buf c;
          incr i
    done;
    let out = Buffer.contents buf in
    if out = "" && quote = None then None
    else
      Some
        ( (match quote with
           | Some _ -> unescape_c_string out
           | None -> out),
          !i )
let parse_diff_git_paths line =
  match read_diff_git_token line 0 with
  | None -> None
  | Some (first, next) ->
      (match read_diff_git_token line next with
       | None -> None
       | Some (second, _) -> Some (first, second))
(* normalize_diff_path: trim, empty / /dev/null /
   <prefix>dev/null -> None, strip prefix if
   present, empty after strip -> None. *)
let normalize_diff_path ~prefix raw =
  let trimmed = trim raw in
  if trimmed = "" then None
  else if trimmed = "/dev/null" || trimmed = prefix ^ "dev/null"
  then None
  else
    let stripped =
      match strip_prefix trimmed prefix with
      | Some s -> s
      | None -> trimmed
    in
    if stripped = "" then None else Some stripped
(* extract_paths_from_patch: trimmed lines starting
   "diff --git ", both tokens normalized a/ and b/,
   BTreeSet order. *)
let extract_paths_from_patch diff_text =
  let set = ref [] in
  List.iter
    (fun raw_line ->
      match strip_prefix (trim raw_line) "diff --git " with
      | None -> ()
      | Some rest ->
          (match parse_diff_git_paths rest with
           | None -> ()
           | Some (a, b) ->
               (match normalize_diff_path ~prefix:"a/" a with
                | Some p -> set := p :: !set
                | None -> ());
               (match normalize_diff_path ~prefix:"b/" b with
                | Some p -> set := p :: !set
                | None -> ())))
    (rust_lines diff_text);
  sort_dedup !set
(* stage_paths: only paths whose symlink_metadata
   succeeds; empty -> Ok without running git;
   git add -- <paths> with safe-bare pin; nonzero
   exit is swallowed (best effort), spawn error
   propagates. *)
let stage_paths_argv existing =
  [ "-c"; safe_bare_repository_config; "add"; "--" ]
  @ existing
(* parse_git_apply_output (VS Code port): combined
   = nonempty stdout/stderr joined "\n"; lines
   trimmed, empties skipped; case-insensitive
   patterns in fixed priority; add() trims and
   unquotes matching quotes via unescape.  The
   p-removal quirk: after add, p is the LARGEST
   element of the target set (iter().next_back()),
   which may not be the path just added. *)
let apply_output_add set raw =
  let trimmed = trim raw in
  if trimmed = "" then set
  else
    let n = String.length trimmed in
    let first = trimmed.[0] and last = trimmed.[n - 1] in
    let unquoted =
      if (first = '"' || first = '\'') && last = first && n >= 2
      then unescape_c_string (String.sub trimmed 1 (n - 2))
      else trimmed
    in
    if unquoted = "" then set else sort_dedup (unquoted :: set)
let set_largest set =
  match List.rev set with p :: _ -> Some p | [] -> None
let set_remove set p = List.filter (fun x -> x <> p) set
(* Pattern table verbatim (regex_ci = (?i) prefix);
   the matcher below implements these shapes
   directly, registration keeps source patterns. *)
let apply_output_patterns =
  [ ("APPLIED_CLEAN",
     "^Applied patch(?: to)?\\s+(?P<path>.+?)\\s+cleanly\\.?$");
    ("APPLIED_CONFLICTS",
     "^Applied patch(?: to)?\\s+(?P<path>.+?)\\s+with conflicts\\.?$");
    ("APPLYING_WITH_REJECTS",
     "^Applying patch\\s+(?P<path>.+?)\\s+with\\s+\\d+\\s+rejects?\\.{0,3}$");
    ("CHECKING_PATCH", "^Checking patch\\s+(?P<path>.+?)\\.\\.\\.$");
    ("UNMERGED_LINE", "^U\\s+(?P<path>.+)$");
    ("PATCH_FAILED",
     "^error:\\s+patch failed:\\s+(?P<path>.+?)(?::\\d+)?(?:\\s|$)");
    ("DOES_NOT_APPLY",
     "^error:\\s+(?P<path>.+?):\\s+patch does not apply$");
    ("THREE_WAY_START",
     "^(?:Performing three-way merge|Falling back to three-way merge)\\.\\.\\.$");
    ("THREE_WAY_FAILED",
     "^Failed to perform three-way merge\\.\\.\\.$");
    ("FALLBACK_DIRECT",
     "^Falling back to direct application\\.\\.\\.$");
    ("LACKS_BLOB",
     "^(?:error: )?repository lacks the necessary blob to (?:perform|fall back on) 3-?way merge\\.?$");
    ("INDEX_MISMATCH",
     "^error:\\s+(?P<path>.+?):\\s+does not match index\\b");
    ("NOT_IN_INDEX",
     "^error:\\s+(?P<path>.+?):\\s+does not exist in index\\b");
    ("ALREADY_EXISTS_WT",
     "^error:\\s+(?P<path>.+?)\\s+already exists in (?:the )?working directory\\b");
    ("FILE_EXISTS",
     "^error:\\s+patch failed:\\s+(?P<path>.+?)\\s+File exists");
    ("RENAMED_DELETED",
     "^error:\\s+path\\s+(?P<path>.+?)\\s+has been renamed\\/deleted");
    ("CANNOT_APPLY_BINARY",
     "^error:\\s+cannot apply binary patch to\\s+['\\\"]?(?P<path>.+?)['\\\"]?\\s+without full index line$");
    ("BINARY_DOES_NOT_APPLY",
     "^error:\\s+binary patch does not apply to\\s+['\\\"]?(?P<path>.+?)['\\\"]?$");
    ("BINARY_INCORRECT_RESULT",
     "^error:\\s+binary patch to\\s+['\\\"]?(?P<path>.+?)['\\\"]?\\s+creates incorrect result\\b");
    ("CANNOT_READ_CURRENT",
     "^error:\\s+cannot read the current contents of\\s+['\\\"]?(?P<path>.+?)['\\\"]?$");
    ("SKIPPED_PATCH",
     "^Skipped patch\\s+['\\\"]?(?P<path>.+?)['\\\"]\\.$");
    ("CANNOT_MERGE_BINARY_WARN",
     "^warning:\\s*Cannot merge binary files:\\s+(?P<path>.+?)\\s+\\(ours\\s+vs\\.\\s+theirs\\)") ]
(* Case-insensitive prefix/suffix shape matching for
   the common "<head> <path> <tail>" patterns;
   path capture is the lazy middle. *)
let ci_starts line prefix =
  let n = String.length prefix in
  String.length line >= n
  && eq_ignore_ascii_case (String.sub line 0 n) prefix
let ci_ends line suffix =
  let n = String.length suffix in
  String.length line >= n
  && eq_ignore_ascii_case
       (String.sub line (String.length line - n) n)
       suffix
let ci_middle line ~head ~tail =
  if ci_starts line head && ci_ends line tail then
    let mid_len =
      String.length line - String.length head
      - String.length tail
    in
    if mid_len > 0 then
      Some (String.sub line (String.length head) mid_len)
    else None
  else None
let strip_optional_dot s =
  match strip_suffix s "." with Some x -> x | None -> s
(* Applied cleanly/conflicts: "Applied patch [to]
   <path> cleanly[.]" -- head variants tried with
   "to" first via longest head. *)
let match_applied line tail_word =
  let try_head head =
    match
      ci_middle (strip_optional_dot line) ~head
        ~tail:(" " ^ tail_word)
    with
    | Some p when trim p <> "" -> Some (trim p)
    | _ -> None
  in
  match try_head "Applied patch to " with
  | Some _ as r -> r
  | None -> try_head "Applied patch "
let match_checking line =
  ci_middle line ~head:"Checking patch " ~tail:"..."
let match_unmerged line =
  if
    String.length line > 2 && line.[0] = 'U'
    && (line.[1] = ' ' || line.[1] = '\t')
  then Some (trim_start_ws (String.sub line 1 (String.length line - 1)))
  else None
(* error: patch failed: <path>[:digits] -- capture
   stops before :<digits> then space/end; without
   digits, first space ends it.  Quoted paths keep
   their quotes for add() unquoting. *)
let match_patch_failed line =
  match ci_middle line ~head:"error:" ~tail:"" with
  | _ ->
      let rest =
        if ci_starts line "error:" then
          trim_start_ws
            (String.sub line 6 (String.length line - 6))
        else ""
      in
      if ci_starts rest "patch failed:" then
        let body =
          trim_start_ws
            (String.sub rest 13 (String.length rest - 13))
        in
        (* quoted form: take through closing quote *)
        if String.length body > 0 && body.[0] = '"' then
          match String.index_from_opt body 1 '"' with
          | Some i -> Some (String.sub body 0 (i + 1))
          | None -> Some body
        else
          let stop = ref (String.length body) in
          let i = ref 0 in
          while !i < String.length body && !stop = String.length body do
            let c = body.[!i] in
            if c = ' ' || c = '\t' then stop := !i
            else if
              c = ':' && !i + 1 < String.length body
              && Path_body.is_ascii_digit body.[!i + 1]
            then stop := !i
            else incr i
          done;
          let p = String.sub body 0 !stop in
          if p = "" then None else Some p
      else None
let match_error_suffix line suffix =
  (* error: <path>: <suffix>... *)
  if ci_starts line "error:" then
    let rest =
      trim_start_ws (String.sub line 6 (String.length line - 6))
    in
    match Body.find_sub (ascii_lower rest) (ascii_lower suffix) with
    | Some i when i > 0 ->
        let p = trim (String.sub rest 0 i) in
        let p =
          match strip_suffix p ":" with
          | Some x -> trim x
          | None -> p
        in
        if p = "" then None else Some p
    | _ -> None
  else None
let is_three_way_narration line =
  eq_ignore_ascii_case line "Performing three-way merge..."
  || eq_ignore_ascii_case line
       "Falling back to three-way merge..."
  || eq_ignore_ascii_case line
       "Falling back to direct application..."
let is_three_way_failure line =
  eq_ignore_ascii_case line "Failed to perform three-way merge..."
  || eq_ignore_ascii_case (strip_optional_dot line)
       "repository lacks the necessary blob to perform 3-way merge"
  || eq_ignore_ascii_case (strip_optional_dot line)
       "repository lacks the necessary blob to fall back on 3-way merge"
  || eq_ignore_ascii_case (strip_optional_dot line)
       "error: repository lacks the necessary blob to perform 3-way merge"
  || eq_ignore_ascii_case (strip_optional_dot line)
       "error: repository lacks the necessary blob to fall back on 3-way merge"
(* Priority per line (upstream apply.rs order): checking
   (track only), applied clean, applied conflicts,
   applying-with-rejects, unmerged, patch-failed/
   does-not-apply (skipped, last_seen = raw capture),
   narration ignored, three-way failure -> skipped at
   last_seen, skip-family, binary-merge warning ->
   conflicted.  Final precedence conflicts > applied >
   skipped.  Patterns compiled with the regex-syntax
   body (pass5: replaces the shape-matcher approximation
   that missed the binary/skipped/rejects families). *)
module Regex_body = Codex_regex_unicode_syntax_body

let apply_output_compiled =
  lazy
    (List.map
       (fun (name, pattern) ->
         ( name,
           match Regex_body.compile_regex ("(?i)" ^ pattern) with
           | Ok compiled -> Some compiled
           | Error _ -> None ))
       apply_output_patterns)

let apply_capture name line =
  match List.assoc_opt name (Lazy.force apply_output_compiled) with
  | Some (Some compiled) -> (
      match Regex_body.search_regex compiled line with
      | Some found ->
          Regex_body.regex_capture_text compiled line found "path"
      | None -> None)
  | _ -> None

let apply_matches name line =
  match List.assoc_opt name (Lazy.force apply_output_compiled) with
  | Some (Some compiled) -> Regex_body.regex_is_match compiled line
  | _ -> false

let parse_git_apply_output ~stdout ~stderr =
  let combined =
    String.concat "\n"
      (List.filter (fun s -> s <> "") [ stdout; stderr ])
  in
  let applied = ref [] in
  let skipped = ref [] in
  let conflicted = ref [] in
  let last_seen = ref None in
  let add_to target others raw =
    target := apply_output_add !target raw;
    match set_largest !target with
    | Some p ->
        List.iter (fun o -> o := set_remove !o p) others;
        last_seen := Some p
    | None -> ()
  in
  let first_capture names line =
    List.fold_left
      (fun acc name ->
        match acc with
        | Some _ -> acc
        | None -> apply_capture name line)
      None names
  in
  List.iter
    (fun raw_line ->
      let line = trim raw_line in
      if line = "" then ()
      else
        match apply_capture "CHECKING_PATCH" line with
        | Some p -> last_seen := Some p
        | None -> (
            match apply_capture "APPLIED_CLEAN" line with
            | Some p -> add_to applied [ conflicted; skipped ] p
            | None -> (
                match
                  first_capture
                    [
                      "APPLIED_CONFLICTS";
                      "APPLYING_WITH_REJECTS";
                      "UNMERGED_LINE";
                    ]
                    line
                with
                | Some p ->
                    add_to conflicted [ applied; skipped ] p
                | None -> (
                    match
                      first_capture
                        [ "PATCH_FAILED"; "DOES_NOT_APPLY" ]
                        line
                    with
                    | Some p ->
                        skipped := apply_output_add !skipped p;
                        last_seen := Some p
                    | None ->
                        if
                          apply_matches "THREE_WAY_START" line
                          || apply_matches "FALLBACK_DIRECT" line
                        then ()
                        else if
                          apply_matches "THREE_WAY_FAILED" line
                          || apply_matches "LACKS_BLOB" line
                        then (
                          match !last_seen with
                          | Some p ->
                              skipped :=
                                apply_output_add !skipped p;
                              applied := set_remove !applied p;
                              conflicted :=
                                set_remove !conflicted p
                          | None -> ())
                        else
                          match
                            first_capture
                              [
                                "INDEX_MISMATCH";
                                "NOT_IN_INDEX";
                                "ALREADY_EXISTS_WT";
                                "FILE_EXISTS";
                                "RENAMED_DELETED";
                                "CANNOT_APPLY_BINARY";
                                "BINARY_DOES_NOT_APPLY";
                                "BINARY_INCORRECT_RESULT";
                                "CANNOT_READ_CURRENT";
                                "SKIPPED_PATCH";
                              ]
                              line
                          with
                          | Some p ->
                              add_to skipped
                                [ applied; conflicted ] p
                          | None -> (
                              match
                                apply_capture
                                  "CANNOT_MERGE_BINARY_WARN" line
                              with
                              | Some p ->
                                  add_to conflicted
                                    [ applied; skipped ] p
                              | None -> ())))))
    (rust_lines combined);
  List.iter
    (fun p ->
      applied := set_remove !applied p;
      skipped := set_remove !skipped p)
    !conflicted;
  List.iter
    (fun p -> skipped := set_remove !skipped p)
    !applied;
  (!applied, !skipped, !conflicted)

(* ============================================================ *)
(* baseline.rs                                                  *)
(* ============================================================ *)
let max_baseline_file_bytes = 10 * 1024 * 1024
let baseline_version_file = "codex-baseline-version"
let baseline_version = "1\n"
let baseline_commit_message =
  "Initialize Codex git baseline\n\nCo-authored-by: Codex <noreply@openai.com>"
type baseline_change_status = Added | Modified | Deleted
let baseline_status_label = function
  | Added -> "A"
  | Modified -> "M"
  | Deleted -> "D"
type baseline_change = {
  status : baseline_change_status;
  path : string;
}
type baseline_diff = {
  changes : baseline_change list;
  unified_diff : string;
}
let baseline_has_changes d = d.changes <> []
(* gix open: isolated options + core.useReplaceRefs
   =false (replace refs could redirect a child tree
   to its ancestor during the walk). *)
let baseline_open_config_overrides =
  [ "core.useReplaceRefs=false" ]
(* ensure: trust existing only when .git is a real
   dir (symlink_metadata, never follow gitfile/dir
   symlink), version file reads exactly "1\n"
   (read capped at len+1 so longer fails), repo
   opens, common_dir == git_dir, HEAD entries load.
   Else reset with Empty contents (all eligible
   files reappear as additions). *)
let ensure_baseline_decision ~git_dir_is_dir
    ~version_contents ~repo_opens ~common_eq_git
    ~head_entries_ok =
  if
    git_dir_is_dir && version_contents = Some baseline_version
    && repo_opens && common_eq_git && head_entries_ok
  then `Keep
  else `Reset_empty
(* with_baseline_lock: spawn_blocking; create root,
   canonicalize; .codex-baseline and
   .codex-baseline/.git each create-or-existing-real
   -dir-canonical-to-itself; control/HEAD must not
   exist ("baseline control directory contains a
   repository"); lock file codex-baseline.lock
   read+write+create, no truncate, exclusive lock,
   context "lock git baseline". *)
let baseline_control_dir root =
  join_path (join_path root ".codex-baseline") ".git"
let baseline_lock_file root =
  join_path (baseline_control_dir root) "codex-baseline.lock"
let baseline_control_head_error =
  "baseline control directory contains a repository"
let baseline_lock_context = "lock git baseline"
let baseline_dir_gate ~create_ok ~already_exists
    ~is_dir_no_follow ~canonical_is_self =
  create_ok
  || (already_exists && is_dir_no_follow && canonical_is_self)
(* discard_baseline_path: windows symlink-dir ->
   remove_dir; dir -> remove version file FIRST
   (invalidate before deletion; NotFound ok) then
   remove_dir_all; other -> remove_file; missing ->
   ok. *)
type discard_plan =
  | Discard_remove_dir_only
  | Discard_invalidate_then_remove_all
  | Discard_remove_file
  | Discard_noop
let discard_baseline_plan ~windows ~exists ~is_dir
    ~is_symlink_dir =
  if not exists then Discard_noop
  else if windows && is_symlink_dir then Discard_remove_dir_only
  else if is_dir then Discard_invalidate_then_remove_all
  else Discard_remove_file
(* reset: discard .git, gix init WithWorktree,
   tree = empty tree or write_tree(current),
   commit_as signature/signature HEAD message no
   parents, write index, write version LAST (an
   interrupted reset has no marker and retries
   empty). *)
type baseline_contents = Baseline_empty | Baseline_current
let reset_step_order =
  [ "discard .git"; "init WithWorktree"; "write tree";
    "commit HEAD"; "read-tree index"; "write version" ]
let codex_signature_name = "Codex"
let codex_signature_email = "noreply@openai.com"
let codex_signature_offset = 0
(* write_index_from_head: read-tree --reset HEAD
   pinned by relative GIT_DIR/GIT_COMMON_DIR/
   GIT_INDEX_FILE/GIT_OBJECT_DIRECTORY/GIT_WORK_TREE
   (relative also works on Git-for-Windows verbatim
   paths); operations run_git adds safe-bare +
   hooksPath pins. *)
let write_index_argv = [ "read-tree"; "--reset"; "HEAD" ]
let write_index_env =
  [ ("GIT_DIR", ".git"); ("GIT_COMMON_DIR", ".git");
    ("GIT_INDEX_FILE", ".git/index");
    ("GIT_OBJECT_DIRECTORY", ".git/objects");
    ("GIT_WORK_TREE", ".") ]
(* write_tree / collect_current_entries walk: skip
   any entry named .git at every level; dirs
   recurse (empty subtrees omitted from write_tree;
   current-collect still descends); files bounded
   by read_baseline_file (oversized: write_tree
   skips silently, collect marks excluded);
   symlinks blob = target path bytes, mode Link;
   other types ignored.  Entries sorted (gix tree
   order) before write. *)
type baseline_entry_kind =
  | Baseline_dir
  | Baseline_file
  | Baseline_symlink
  | Baseline_other
let baseline_walk_action ~name ~kind =
  if name = ".git" then `Skip
  else
    match kind with
    | Baseline_dir -> `Recurse
    | Baseline_file -> `Read_bounded
    | Baseline_symlink -> `Link_blob
    | Baseline_other -> `Ignore
(* read_baseline_file: metadata len > 10MiB -> None
   before reading; read capped at cap+1 (growth
   between stat and EOF still bounded); capacity
   len+1 EOF probe. *)
let read_baseline_file_gate ~metadata_len ~read_len =
  if metadata_len > max_baseline_file_bytes then `Excluded
  else if read_len > max_baseline_file_bytes then `Excluded
  else `Included
(* file_mode: unix any exec bit -> 100755 else
   100644; non-unix always blob.  mode_label table
   incl tree/commit kinds. *)
type entry_mode_kind =
  | Mode_blob
  | Mode_blob_executable
  | Mode_link
  | Mode_tree
  | Mode_commit
let mode_label = function
  | Mode_blob -> "100644"
  | Mode_blob_executable -> "100755"
  | Mode_link -> "120000"
  | Mode_tree -> "040000"
  | Mode_commit -> "160000"
let file_mode_of ~unix ~perm_bits =
  if unix && perm_bits land 0o111 <> 0 then
    Mode_blob_executable
  else Mode_blob
(* diff_since_latest_init: under lock, ensure, open,
   head entries, collect current + excluded; if an
   excluded (oversized) path exists in HEAD, drop
   repo, reset Empty, reopen, clear head -- inputs
   may have grown after preparation. *)
let baseline_diff_reset_needed ~excluded ~head_paths =
  List.exists (fun p -> List.mem p head_paths) excluded
(* diff_entries: current-vs-head Added/Modified
   (oid or mode differs), head-only Deleted, sorted
   by path. *)
type baseline_file_entry = { oid : string; mode : entry_mode_kind }
let diff_entries ~head ~current =
  let from_current =
    List.filter_map
      (fun (path, entry) ->
        match List.assoc_opt path head with
        | None -> Some { status = Added; path }
        | Some h when h <> entry ->
            Some { status = Modified; path }
        | Some _ -> None)
      current
  in
  let deleted =
    List.filter_map
      (fun (path, _) ->
        if List.mem_assoc path current then None
        else Some { status = Deleted; path })
      head
  in
  List.sort
    (fun a b -> String.compare a.path b.path)
    (from_current @ deleted)
(* render_change_diff: header diff --git a/<p> b/<p>
   always both sides; new/deleted file mode lines;
   mode-change old/new lines; (None,None) -> empty
   section; similar TextDiff lines, context radius
   3, headers a/<p>|/dev/null and b/<p>|/dev/null;
   lossy UTF-8 both sides; ensure trailing \n.
   The line-diff algorithm itself (similar crate)
   is the injected oracle registered for scan. *)
let baseline_diff_context_radius = 3
let render_change_header ~path ~old_entry ~new_entry =
  let section =
    Printf.sprintf "diff --git a/%s b/%s\n" path path
  in
  match (old_entry, new_entry) with
  | None, Some e ->
      section
      ^ Printf.sprintf "new file mode %s\n" (mode_label e.mode)
  | Some e, None ->
      section
      ^ Printf.sprintf "deleted file mode %s\n"
          (mode_label e.mode)
  | Some o, Some n when o.mode <> n.mode ->
      section
      ^ Printf.sprintf "old mode %s\nnew mode %s\n"
          (mode_label o.mode) (mode_label n.mode)
  | Some _, Some _ -> section
  | None, None -> ""
let baseline_old_header ~path ~has_old =
  if has_old then "a/" ^ path else "/dev/null"
let baseline_new_header ~path ~has_new =
  if has_new then "b/" ^ path else "/dev/null"
let ensure_trailing_newline s =
  if s = "" || ends_with s "\n" then s else s ^ "\n"
(* read_head_blob: header size must be <= cap
   ("baseline blob exceeds the snapshot file
   limit") before taking data.  read_current: symlink
   -> target bytes; else bounded read, None ->
   "file grew beyond the snapshot file limit during
   diff". *)
let baseline_blob_too_large_error =
  "baseline blob exceeds the snapshot file limit"
let baseline_grew_error =
  "file grew beyond the snapshot file limit during diff"
(* Path byte conversion: unix raw OsStr bytes;
   non-unix lossy.  Slash string: components lossy
   joined "/".  relative_slash_path error context
   "strip <root> from <path>". *)
let path_to_slash_string path =
  String.concat "/"
    (List.filter (fun c -> c <> "") (split_on '/' path))
let strip_context ~root ~path =
  Printf.sprintf "strip %s from %s" root path
