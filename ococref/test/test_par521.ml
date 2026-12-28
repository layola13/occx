(* par521: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   core/src/form.ts validateField, tui util/form.ts validURL,
   cli-rs ui/form.rs validate, feature-plugins/sidebar/*,
   cli-rs plugins/sidebar_{context,limit,mcp,todo,footer}.rs,
   diffs/{tree,view,viewer,sources,keys,help,file_menu}.rs,
   mini/{form.shared,permission.shared,prompt.shared,
   footer.width,verbosity,splash,mono}.ts + cli-rs mini
   {settings,splash,theme}.rs, footers/{menu,form}.rs).

   Gaps fixed, both in the core form reply validation
   (Session_deep.validate_answer, core/src/form.ts
   validateAnswer -> validateField):
   - uri was a scheme-shape guess: it took "1a:b", "http://",
     a port past 65535 and a bracketed non-IPv6 host, and
     refused "a:", an opaque rest with spaces, and a
     whitespace-padded or tab-carrying URL. The original is
     URL.canParse, the WHATWG parser the TUI form already
     ports as Auth_login.form_valid_url_shape -- without the
     cli-rs non-ASCII-host punycode deviation layered on top
     of it, so a bücher host parses here.
   - pattern ran grep -E over the value a line at a time:
     \d read as a literal d, . as a byte, and a value with a
     newline matched per line. The original is
     new RegExp(pattern).test(value), the JS matcher the TUI
     form already ports as Auth_login.form_pattern_match.

   Pinned, already matching: sidebar wide threshold, diff
   source labels/help groups, mini verbosity cycle and
   permission shift. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par521: " ^ name)

let field extra =
  Json.Object
    ([ ("key", Json.String "k"); ("type", Json.String "string") ] @ extra)

let answer fields value =
  Session_deep.validate_answer fields [ ("k", Json.String value) ]

(* --- core form uri format (URL.canParse) --- *)

let () =
  let fields = [ field [ ("format", Json.String "uri") ] ] in
  let bad = Some "Expected URI for form field: k" in
  let ok value = check ("uri ok " ^ value) (answer fields value = None) in
  let no value = check ("uri bad " ^ value) (answer fields value = bad) in
  ok "https://example.com/path";
  ok "mailto:user@example.com";
  (* an opaque rest may be empty or carry spaces *)
  ok "a:";
  ok "a:b c";
  ok "custom:bücher";
  (* the WHATWG parser trims C0-or-space and drops tab/LF/CR *)
  ok " https://example.com ";
  ok "https://exa\tmple.com/";
  ok "file:///tmp/x";
  ok "file://";
  (* no punycode deviation in the core check *)
  ok "https://bücher.example/";
  ok "https://example.com:00080/";
  no "relative/path";
  no "://invalid";
  no "";
  (* a scheme starts with a letter *)
  no "1a:b";
  no "+a:b";
  (* the special schemes need a host and a sane port *)
  no "http://";
  no "https://example.com:99999/";
  no "https://[foo]/";
  no "https://999.1.1.1/"

(* --- core form pattern (JS RegExp, unanchored) --- *)

let () =
  let fields pattern = [ field [ ("pattern", Json.String pattern) ] ] in
  let ok pattern value =
    check
      ("pattern ok " ^ pattern ^ " / " ^ value)
      (answer (fields pattern) value = None)
  in
  let no pattern value =
    check
      ("pattern bad " ^ pattern ^ " / " ^ value)
      (answer (fields pattern) value
       = Some "Form field does not match pattern: k")
  in
  let invalid pattern value =
    check
      ("pattern invalid " ^ pattern)
      (answer (fields pattern) value
       = Some "Form field has invalid pattern: k")
  in
  (* \d is the digit class, not a literal d *)
  ok "^\\d+$" "123";
  no "^\\d+$" "ddd";
  ok "\\s" "a b";
  ok "^\\w+$" "abc_1";
  (* . is one codepoint, never a line terminator *)
  ok "^.$" "é";
  no "^.$" "\n";
  ok "é+" "éé";
  (* unanchored, alternation, lazy quantifier *)
  ok "b" "abc";
  ok "^(?:ab|cd)+$" "abcdab";
  ok "^a+?b$" "aab";
  ok "^a{2,3}$" "aa";
  no "^a{2,3}$" "a";
  invalid "(" "x";
  invalid "a{2,1}" "aa";
  invalid "[z-a]" "m"

(* --- pinned: sidebar wide / diff sources / mini --- *)

let () =
  check "sidebar wide at 121"
    (Tui_sidebar.sidebar_wide ~room:121 ~width:42);
  check "sidebar not wide at 120"
    (not (Tui_sidebar.sidebar_wide ~room:120 ~width:42));
  check "diff source labels"
    (List.map Tui_feature.diff_source_label
       [ "branch"; "committed"; "working"; "turn" ]
     = [ "All"; "Committed"; "Uncommitted"; "Last turn" ]);
  check "diff needs base"
    (Tui_feature.diff_needs_base "branch"
    && Tui_feature.diff_needs_base "committed"
    && not (Tui_feature.diff_needs_base "working")
    && not (Tui_feature.diff_needs_base "turn"));
  let options = Mini.default_options in
  check "verbosity default match"
    (Mini_service.match_verbosity options
     = Mini_service.Default_verbosity);
  check "verbosity cycle up"
    (Mini_service.cycle_verbosity options 1
     = Mini_service.Everything);
  check "verbosity cycle down"
    (Mini_service.cycle_verbosity options (-1) = Mini_service.Quiet);
  check "verbosity change at end"
    (Mini_service.verbosity_change
       (Mini_service.apply_verbosity options Mini_service.Everything)
       1
     = None)
