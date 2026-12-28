(* Unreadable-glob matcher / expansion boundary semantics,
   completeness deepening round 66 (sandbox line).

   Upstream: linux-sandbox/src/bwrap.rs (expand_unreadable_globs,
   expand_globs, split_glob_pattern, glob_files over the ignore
   crate's Override matcher, canonical_target_if_symlinked_path,
   MAX_UNREADABLE_GLOB_MATCHES) and protocol/src/permissions.rs
   (get_unreadable_globs_with_cwd, build_read_deny_glob: globset
   literal_separator + allow_unclosed_class + Posix
   backslash_escape) at 52baeae.  Earlier rounds deepened the
   bwrap filesystem-arg helpers (51), protected-path spelling
   (63), environment filtering (64) and filesystem enforcement
   (65); this round re-embodies the deny-glob matcher/expansion
   algebra under upstream names, cross-checking the production
   bodies (Codex_bwrap glob_match/split_glob_pattern/
   expand_unreadable_globs, Codex_sandbox_integrity glob_match)
   on shared scenarios, including a real temporary tree for
   expansion.

   52 bodies: split_glob_pattern 10 (root glob refused,
   relative resolve, sub/../ lexical pop, ./ drop, ../ resolve,
   duplicate separators, no-metachar refused, escaped-star
   split, bracket-first split, .. capped at root refused),
   star/question 10 (star no component cross, * dotfile, * empty,
   ? one scalar, ? not slash, ? multibyte, ? not two scalars,
   escaped star literal, trailing-space literal, #/! literal),
   character class 10 ([ab], [!ab], range, []a] literal first,
   [!]a] negated, unclosed literal, POSIX digit, POSIX alpha
   ASCII-only, multibyte range, dash literal), doublestar 8
   (leading double-star zero/nested, middle double-star
   zero/deep, **.secret component-local, a**b component-local,
   trailing double-star, *** component-local), expand assembly 14 (top-level
   mask set incl. hidden/multibyte, ** recursive set, max_depth
   1, max_depth 0 empty, empty patterns, root pattern fatal
   wording, reversed range fatal, dangling backslash fatal,
   unknown POSIX fatal, missing root empty, file root empty,
   symlink-root logical+canonical, ? multibyte expansion,
   sub/../ relative expansion + duplicate dedup).

   Production fail-open deviations fixed this round:
   (1) Codex_sandbox_integrity.glob_match (the read-deny
   matcher) had no character classes or escapes at all, so a
   deny pattern like /ws/[ab].secret silently matched nothing;
   it now delegates to the one matcher in Codex_bwrap, as does
   the round-51 filesystem-args copy.  (2) glob_match was
   byte-wise: ? and classes missed multibyte names (a
   one-scalar deny pattern failed to mask a multibyte file);
   now Unicode-scalar matching with POSIX classes, which were
   also missing.  (3) split_glob_pattern did not lexically
   normalize, so "sub/../*.secret" scanned through a symlinked
   sub to its target's parent instead of the lexical workspace
   (masks landed on the wrong tree); now AbsolutePathBuf
   lexical resolution, trailing slash preserved.  (4) Invalid
   patterns (reversed range, dangling backslash, unknown POSIX
   class) silently matched nothing in expansion; upstream
   OverrideBuilder::add fails and expand_globs is Fatal with
   the "unreadable glob pattern is invalid for <root>" wording,
   now mirrored.  (5) Expansion walked once per pattern, so
   duplicate patterns double-counted against the 8192 match
   cap; now grouped by search root in component order with
   patterns deduplicated, as upstream's BTreeMap grouping.
   One tightening corrected, never kept: ** inside a component
   (double-star prefix/infix) crossed '/' in production; gitignore
   treats non-component consecutive asterisks as regular
   asterisks, so those patterns are component-local again --
   the upstream allowance is kept exactly.  Registered, not
   guessed: [^...] class negation (gitignore specifies [!...]
   only; production keeps ^ literal) and globset's exact
   error strings for invalid patterns (the Fatal shape and
   root naming are mirrored, the inner reason is ours).

   platform_verified = false: plan-only 0, but the full
   platform argv stays unverified in this VM, never
   fake-green.  ococ overlap registered only: ococ has no
   unreadable-glob expansion to reuse. *)

let platform_verified = false

let deepened_count = 52

module B = Codex_bwrap
module I = Codex_sandbox_integrity

let max_unreadable_glob_matches = B.max_unreadable_glob_matches

(* ---- upstream names over the production bodies ---- *)

let glob_match = B.glob_match
let split_glob_pattern pattern ~cwd = B.split_glob_pattern pattern ~cwd
let glob_pattern_error = B.glob_pattern_error

let expand_unreadable_globs ~patterns ~cwd ~max_depth =
  B.expand_unreadable_globs ~patterns ~cwd ~max_depth

(* glob_files override spelling: anchored "/<glob>" (leading
   #/! stay literal), trailing unescaped space escaped. *)
let glob_override_spelling glob =
  let anchored = "/" ^ glob in
  let n = String.length anchored in
  if
    n >= 1 && anchored.[n - 1] = ' '
    && not (n >= 2 && anchored.[n - 2] = '\\')
  then String.sub anchored 0 (n - 1) ^ "\\ "
  else anchored

(* ---- expansion fixture: a real tree, removed afterwards ---- *)

let fixture_root =
  Filename.concat (Filename.get_temp_dir_name ())
    (Printf.sprintf "occx-glob66-%d" (Unix.getpid ()))

let write_file path =
  let oc = open_out path in
  output_string oc "keep\n";
  close_out oc

let expand_results =
  let r = fixture_root in
  let cleanup () =
    ignore
      (Sys.command
         (Printf.sprintf "rm -rf %s" (Filename.quote r)))
  in
  cleanup ();
  Unix.mkdir r 0o755;
  Unix.mkdir (r ^ "/sub") 0o755;
  Unix.mkdir (r ^ "/sub/deep") 0o755;
  Unix.mkdir (r ^ "/dir.secret") 0o755;
  List.iter write_file
    [ r ^ "/a.secret"; r ^ "/b.txt"; r ^ "/.hidden.secret";
      r ^ "/\xc3\xa9.secret"; r ^ "/sub/c.secret";
      r ^ "/sub/deep/d.secret"; r ^ "/dir.secret/e.secret" ];
  Unix.symlink (r ^ "/sub") (r ^ "/linkdir");
  Unix.symlink (r ^ "/a.secret") (r ^ "/linkfile.secret");
  let expand patterns max_depth =
    expand_unreadable_globs ~patterns ~cwd:r ~max_depth
  in
  let results =
    ( expand [ r ^ "/*.secret" ] None,
      expand [ r ^ "/**/*.secret" ] None,
      expand [ r ^ "/**/*.secret" ] (Some 1),
      expand [ r ^ "/*.secret" ] (Some 0),
      expand [] None,
      expand [ "/*.secret" ] None,
      expand [ r ^ "/[z-a].secret" ] None,
      expand [ r ^ "/*.secret\\" ] None,
      expand [ r ^ "/[[:foo:]].secret" ] None,
      expand [ r ^ "/nope/*.secret" ] None,
      expand [ r ^ "/a.secret/*.secret" ] None,
      expand [ r ^ "/linkdir/*.secret" ] None,
      expand [ r ^ "/?.secret" ] None,
      expand [ "sub/../*.secret"; "sub/../*.secret" ] None )
  in
  cleanup ();
  results

let ( expand_top, expand_recursive, expand_depth1, expand_depth0,
      expand_empty, expand_root_fatal, expand_reversed,
      expand_dangling, expand_posix_unknown, expand_missing_root,
      expand_file_root, expand_symlink_root, expand_question,
      expand_dotdot_dup ) =
  expand_results

let contains result path =
  match result with Ok paths -> List.mem path paths | Error _ -> false

let excludes result path =
  match result with
  | Ok paths -> not (List.mem path paths)
  | Error _ -> false

let is_error_containing result needle =
  match result with
  | Error message ->
      let rec find i =
        i + String.length needle <= String.length message
        && (String.sub message i (String.length needle) = needle
            || find (i + 1))
      in
      find 0
  | Ok _ -> false

let r = fixture_root

(* ---- probes ---- *)

type probe = { probe_name : string; probe_passed : bool }

let probe probe_name probe_passed = { probe_name; probe_passed }

let split_root pattern cwd =
  match split_glob_pattern pattern ~cwd with
  | Some (root, glob, _) -> Some (root, glob)
  | None -> None

let negative_probes =
  [ (* split_glob_pattern *)
    probe "split root glob refused" (split_root "/*.secret" "/ws" = None);
    probe "split relative resolve"
      (split_root "*.secret" "/ws" = Some ("/ws", "*.secret"));
    probe "split sub dotdot lexical pop"
      (split_root "sub/../*.secret" "/ws" = Some ("/ws", "*.secret"));
    probe "split dot drop"
      (split_root "./sub/*.secret" "/ws" = Some ("/ws/sub", "*.secret"));
    probe "split parent resolve"
      (split_root "../*.secret" "/ws/sub" = Some ("/ws", "*.secret"));
    probe "split duplicate separators"
      (split_root "/ws//sub//*.secret" "/x"
       = Some ("/ws/sub", "*.secret"));
    probe "split no metachar refused"
      (split_root "/ws/plain" "/ws" = None);
    probe "split escaped star"
      (split_root "/ws/\\*.secret" "/x" = Some ("/ws", "\\*.secret"));
    probe "split bracket first"
      (split_root "/ws/[ab].secret" "/x"
       = Some ("/ws", "[ab].secret"));
    probe "split dotdot capped at root refused"
      (split_root "../../*.secret" "/ws" = None);
    (* star / question *)
    probe "star does not cross component"
      (not (glob_match "/ws/*.secret" "/ws/sub/x.secret"));
    probe "star matches dotfile"
      (glob_match "/ws/*.secret" "/ws/.hidden.secret");
    probe "star matches empty"
      (glob_match "/ws/*.secret" "/ws/.secret");
    probe "question one scalar" (glob_match "/ws/?.secret" "/ws/a.secret");
    probe "question not slash" (not (glob_match "a?c" "a/c"));
    probe "question multibyte"
      (glob_match "/ws/?.secret" "/ws/\xc3\xa9.secret");
    probe "question not two scalars"
      (not
         (glob_match "/ws/?.secret" "/ws/\xc3\xa9\xc3\xa9.secret"));
    probe "escaped star literal"
      (glob_match "/ws/\\*.secret" "/ws/*.secret"
       && not (glob_match "/ws/\\*.secret" "/ws/x.secret"));
    probe "trailing space literal"
      (glob_match "/ws/a " "/ws/a "
       && not (glob_match "/ws/a " "/ws/a")
       && glob_override_spelling "a " = "/a\\ ");
    probe "hash bang literal"
      (glob_match "/ws/#x" "/ws/#x" && glob_match "/ws/!x" "/ws/!x"
       && I.glob_match "/ws/[ab].secret" "/ws/a.secret");
    (* character class *)
    probe "class members"
      (glob_match "/ws/[ab].secret" "/ws/a.secret"
       && not (glob_match "/ws/[ab].secret" "/ws/c.secret")
       && not (glob_match "/ws/[ab]" "/ws//"));
    probe "class negated"
      (glob_match "/ws/[!ab].secret" "/ws/c.secret"
       && not (glob_match "/ws/[!ab].secret" "/ws/a.secret"));
    probe "class range"
      (glob_match "/ws/[a-z].secret" "/ws/m.secret"
       && not (glob_match "/ws/[a-z].secret" "/ws/M.secret"));
    probe "class literal close first"
      (glob_match "/ws/[]a]" "/ws/]" && glob_match "/ws/[]a]" "/ws/a");
    probe "class negated literal close"
      (glob_match "/ws/[!]a]" "/ws/b"
       && not (glob_match "/ws/[!]a]" "/ws/]"));
    probe "class unclosed literal"
      (glob_match "/ws/[ab" "/ws/[ab"
       && glob_pattern_error "/ws/[ab" = None);
    probe "class posix digit"
      (glob_match "/ws/[[:digit:]].secret" "/ws/5.secret"
       && not (glob_match "/ws/[[:digit:]].secret" "/ws/a.secret"));
    probe "class posix alpha ascii only"
      (glob_match "/ws/[[:alpha:]]" "/ws/a"
       && not (glob_match "/ws/[[:alpha:]]" "/ws/\xc3\xa9"));
    probe "class multibyte range"
      (glob_match "/ws/[\xce\xb1-\xcf\x89]" "/ws/\xce\xb2"
       && not (glob_match "/ws/[\xce\xb1-\xcf\x89]" "/ws/a"));
    probe "class dash literal"
      (glob_match "/ws/[-a]" "/ws/-" && glob_match "/ws/[a-]" "/ws/-"
       && glob_pattern_error "/ws/[a-]" = None);
    (* doublestar *)
    probe "doublestar slash zero components"
      (glob_match "**/*.secret" "x.secret");
    probe "doublestar slash nested"
      (glob_match "**/*.secret" "sub/deep/x.secret");
    probe "doublestar middle zero"
      (glob_match "/ws/**/x" "/ws/x");
    probe "doublestar middle deep"
      (glob_match "/ws/**/x" "/ws/a/b/x");
    probe "doublestar prefix component local"
      (glob_match "/ws/**.secret" "/ws/x.secret"
       && not (glob_match "/ws/**.secret" "/ws/sub/x.secret"));
    probe "doublestar infix component local"
      (glob_match "a**b" "axxb" && not (glob_match "a**b" "a/x/b"));
    probe "doublestar trailing"
      (glob_match "/ws/**" "/ws/a/b/c" && glob_match "**" "a/b");
    probe "triple star component local"
      (glob_match "***" "abc" && not (glob_match "***" "a/b"));
    (* expand assembly *)
    probe "expand top level set"
      (contains expand_top (r ^ "/a.secret")
       && contains expand_top (r ^ "/.hidden.secret")
       && contains expand_top (r ^ "/\xc3\xa9.secret")
       && excludes expand_top (r ^ "/b.txt")
       && excludes expand_top (r ^ "/sub/c.secret")
       && excludes expand_top (r ^ "/dir.secret"));
    probe "expand recursive set"
      (contains expand_recursive (r ^ "/sub/c.secret")
       && contains expand_recursive (r ^ "/sub/deep/d.secret")
       && contains expand_recursive (r ^ "/dir.secret/e.secret"));
    probe "expand max depth one"
      (contains expand_depth1 (r ^ "/a.secret")
       && excludes expand_depth1 (r ^ "/sub/c.secret"));
    probe "expand max depth zero empty" (expand_depth0 = Ok []);
    probe "expand empty patterns" (expand_empty = Ok []);
    probe "expand root pattern fatal"
      (is_error_containing expand_root_fatal
         "cannot be safely expanded");
    probe "expand reversed range fatal"
      (is_error_containing expand_reversed
         "unreadable glob pattern is invalid for");
    probe "expand dangling backslash fatal"
      (is_error_containing expand_dangling
         "unreadable glob pattern is invalid for");
    probe "expand unknown posix fatal"
      (is_error_containing expand_posix_unknown
         "unreadable glob pattern is invalid for");
    probe "expand missing root empty" (expand_missing_root = Ok []);
    probe "expand file root empty" (expand_file_root = Ok []);
    probe "expand symlink root logical and canonical"
      (contains expand_symlink_root (r ^ "/linkdir/c.secret")
       && contains expand_symlink_root (r ^ "/sub/c.secret"));
    probe "expand question multibyte"
      (contains expand_question (r ^ "/\xc3\xa9.secret")
       && contains expand_question (r ^ "/a.secret")
       && excludes expand_question (r ^ "/.hidden.secret"));
    probe "expand dotdot relative duplicate dedup"
      (contains expand_dotdot_dup (r ^ "/a.secret")
       && excludes expand_dotdot_dup (r ^ "/sub/c.secret")
       && (match expand_dotdot_dup with
           | Ok paths ->
               List.length paths
               = List.length (List.sort_uniq compare paths)
           | Error _ -> false)) ]

let negative_probes_pass =
  List.length negative_probes = deepened_count
  && List.for_all (fun p -> p.probe_passed) negative_probes
  && not platform_verified
