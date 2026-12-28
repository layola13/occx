(* par530: composer/home rescan vs opencode v2.6.6 (original
   read as text only, never compiled or run: TS routes/home.tsx,
   component/prompt/{index,autocomplete,metadata,move,
   draft-stash,local-attachment}, prompt/{parse,display,content,
   part,mention,history,stash,attachment,codec,restore,traits,
   reference-completion,directory-completion,directory-recents,
   frecency}, feature-plugins/{home,prompt}/footer.tsx).

   Gap fixed: directory-completion.ts directorySearch resolves
   the parent with path.resolve(root, parent), so an absolute
   parent discards the root.  The only typed query reaching it
   is "~//..." (the "~/" branch slices to "/..."): "~//etc"
   searches / with the typed prefix "~//" kept, and
   "~//etc/ng" searches /etc.  The port concatenated the parent
   under home, so /cd completion listed home's subdirectories
   for a query the original resolves at the filesystem root.
   The rest pins neighbouring directory-completion edges probed
   in this lane. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par530: " ^ name)

let () =
  let search query =
    Tui_input.directory_search ~root:"/proj" ~home:"/home/u" query
  in
  let search_norm query =
    let directory, prefix, leaf = search query in
    (Tui_input.normalize_posix_path directory, prefix, leaf)
  in
  (* the fix: "~//" resolves at the root, prefix kept verbatim *)
  check "search tilde double slash root"
    (search "~//etc" = ("/", "~//", "etc"));
  check "search tilde double slash nested"
    (search_norm "~//etc/ng" = ("/etc", "~//etc/", "ng"));
  check "search tilde double slash exact shape"
    (search_norm "~//" = ("/", "~//", ""));
  check "search tilde triple slash root"
    (search_norm "~///etc" = ("/", "~///", "etc"));
  check "search tilde absolute parent dotdot"
    (search_norm "~//etc/../x" = ("/", "~//etc/../", "x"));
  (* a relative parent still resolves under home, doubled
     separators inside it kept in the prefix *)
  check "search tilde relative doubled separator"
    (search_norm "~/a//b" = ("/home/u/a", "~/a//", "b"));
  check "search tilde plain nested unchanged"
    (search_norm "~/src/ut" = ("/home/u/src", "~/src/", "ut"));
  (* the absolute branch already discarded its root *)
  check "search triple slash absolute"
    (search_norm "///etc" = ("/", "///", "etc"));
  check "search absolute nested unchanged"
    (search_norm "/etc/ng" = ("/etc", "/etc/", "ng"))

let () =
  (* directoryAutocompleteMatches: toLowerCase is full Unicode,
     so a Kelvin-sign directory matches a "k" leaf and the
     dotted capital I folds to i + combining dot, which a plain
     "is" leaf does not prefix-match *)
  check "matches kelvin folds to k"
    (Tui_input.directory_matches "\u{212a}elvin" "k"
    && Tui_input.directory_matches "kelvin" "\u{212a}");
  check "matches dotted capital i"
    (Tui_input.directory_matches "\u{0130}stanbul" "i"
    && not (Tui_input.directory_matches "\u{0130}stanbul" "is"));
  (* directoryRecentValue: a trailing slash on home or the
     directory resolves away before the relative check *)
  check "recent home trailing slash"
    (Tui_input.directory_recent_value ~home:"/home/u/" "/home/u/src"
     = "~/src"
    && Tui_input.directory_recent_value ~home:"/home/u" "/home/u/" = "~");
  (* mentionSearchBase: a non-range hash inside the base stays,
     only the bare trailing one strips *)
  check "search base inner hash kept"
    (Tui_input.mention_search_base "a#x#" = "a#x");
  (* parseFileLineRange: leading zeros read as numbers *)
  let parsed = Tui_util.parse_file_line_range "a.ts#007-009" in
  check "range leading zeros"
    (parsed.base = "a.ts" && parsed.line_range = Some (7., Some 9.))
