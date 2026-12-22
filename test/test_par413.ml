(* par413: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui util/form.ts formValidateValue,
   routes/session/form.tsx keymap interceptor, cli-rs
   ui/form.rs validate + parity V18; sidebar context/limit/
   mcp/todo/footer, diff-viewer tree/image/menu and mini
   footer.width/variant/verbosity/form.shared rescanned
   without a further change).

   Gaps fixed:
   - form pattern matching was byte-based: "." matched one
     UTF-8 byte (so ^.$ rejected "é" and ^..$ accepted it),
     a quantifier bound the last byte of a character, class
     escapes [\d] [\w] [\s] read as the literal letters, and
     \f \v \0 \xHH \uHHHH \b \B were literal letters too.
     It now matches over codepoints like new RegExp(pattern)
     (no flags) in util/form.ts: "." is one character and
     never a line terminator, \s is the JS whitespace set,
     [\b] is backspace, (?<name>...) captures.
   - malformed patterns both clients reject now report
     Invalid pattern instead of Must match pattern: {2,1},
     a doubled quantifier, a leading quantifier,
     an out-of-order class range ([z-a]) and a backreference
     (\1, uncompilable in the Rust client per V18).
   - the form custom-row typing interceptor
     (/^[^\p{C}\p{Zl}\p{Zp}]$/u) only excluded some Cf/Co:
     soft hyphen, Arabic format marks, bidi isolates,
     interlinear annotation, tag characters, supplementary
     private use and noncharacters no longer start the edit. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par413: " ^ name)

let matches pattern value =
  Auth_login.form_pattern_match pattern value = Some true

let rejects pattern value =
  Auth_login.form_pattern_match pattern value = Some false

let invalid pattern =
  Auth_login.form_pattern_match pattern "anything" = None

let () =
  (* --- codepoint matching (util/form.ts RegExp) --- *)
  check "dot is one character" (matches "^.$" "\u{e9}");
  check "two dots need two characters" (rejects "^..$" "\u{e9}");
  check "dot rejects CR" (rejects "^.$" "\r");
  check "dot rejects line separator" (rejects "^.$" "\u{2028}");
  check "dot rejects paragraph separator" (rejects "^.$" "\u{2029}");
  check "quantifier binds whole character"
    (matches "^\u{e9}+$" "\u{e9}\u{e9}");
  check "class range spans codepoints"
    (matches "^[\u{e0}-\u{ff}]$" "\u{e9}");
  check "negated class spans codepoints"
    (rejects "^[^\u{e0}-\u{ff}]$" "\u{e9}");
  (* --- class escapes --- *)
  check "class digit set" (matches "^[\\d]+$" "123");
  check "class digit set is not letter d" (rejects "^[\\d]+$" "ddd");
  check "class word set" (matches "^[\\w]+$" "a_1");
  check "class space set" (matches "^[\\s]$" "\t");
  check "class negated set" (matches "^[\\D]+$" "abc");
  check "class backspace" (matches "^[\\b]$" "\u{08}");
  check "class set with dash literal" (matches "^[\\d-z]$" "-");
  check "class dash before set literal" (matches "^[a-\\d]$" "-");
  (* --- escapes --- *)
  check "form feed escape" (matches "^\\f$" "\u{0c}");
  check "vertical tab escape" (matches "^\\v$" "\u{0b}");
  check "null escape" (matches "^\\0$" "\u{00}");
  check "hex escape" (matches "^\\x41$" "A");
  check "unicode escape" (matches "^\\u00e9$" "\u{e9}");
  check "space set includes vertical tab" (matches "^\\s$" "\u{0b}");
  check "space set includes NBSP" (matches "^\\s$" "\u{a0}");
  check "space set includes FEFF" (matches "^\\s$" "\u{feff}");
  check "word boundary" (matches "\\bcat\\b" "a cat here");
  check "word boundary rejects inside word" (rejects "\\bcat\\b" "cats");
  check "non-boundary" (matches "\\Bcat" "scat");
  check "named group captures" (matches "^(?<word>[a-z]+)$" "abc");
  check "lookbehind stays invalid" (invalid "(?<=a)b");
  check "lookahead stays invalid" (invalid "^(?!main$)[a-z]+$");
  (* --- malformed in both clients: Invalid pattern --- *)
  check "reversed bounds invalid" (invalid "a{2,1}");
  check "doubled quantifier invalid" (invalid "a**");
  check "quantifier after lazy invalid" (invalid "a*?*");
  check "leading quantifier invalid" (invalid "*a");
  check "leading plus invalid" (invalid "+a");
  check "out-of-order class range invalid" (invalid "[z-a]");
  check "backreference invalid" (invalid "(a)\\1");
  check "unterminated class invalid" (invalid "[ab");
  check "unterminated group invalid" (invalid "(ab");
  check "trailing backslash invalid" (invalid "ab\\");
  (* --- still-valid patterns keep matching --- *)
  check "lazy quantifier" (matches "^a+?$" "aaa");
  check "bounded quantifier" (matches "^a{2,3}$" "aa");
  check "alternation" (matches "^(cat|dog)$" "dog");
  check "empty alternative" (matches "^(a|)$" "");
  check "empty group repeats in place" (matches "^(?:){5}$" "");
  check "anchor repeats in place" (matches "^{2}a" "a");
  check "unanchored search" (matches "b+" "abc");
  check "literal brace text" (matches "^a\\{2\\}$" "a{2}");
  check "dash at class end" (matches "^[a-]$" "-");
  check "dash at class start" (matches "^[-a]$" "-")

(* --- session form typing interceptor (routes/session/form.tsx) --- *)

let () =
  let field =
    Form_present.make_field ~key:"name" ~title:"Name" ~custom:true
      ~options:[ ("a", "A", None) ] "string"
  in
  let view = Form_present.create_view ~title:"Name" ~fields:[ field ] in
  let view = { view with selected = 1 } in
  let typed text =
    fst (Form_present.step_view view (Form_present.Char_key text))
  in
  let blocked name text = check name (not (typed text).editing) in
  blocked "soft hyphen does not start edit" "\u{00ad}";
  blocked "arabic format mark does not start edit" "\u{0600}";
  blocked "bidi isolate does not start edit" "\u{2066}";
  blocked "interlinear annotation does not start edit" "\u{fff9}";
  blocked "tag character does not start edit" "\u{e0041}";
  blocked "supplementary private use does not start edit" "\u{f0000}";
  blocked "plane-15 private use does not start edit" "\u{100000}";
  blocked "noncharacter does not start edit" "\u{fdd0}";
  blocked "plane-end noncharacter does not start edit" "\u{1fffe}";
  let view = typed "x" in
  check "plain char still starts edit" (view.editing && view.text = "x")

let () = print_endline "par413 ok"
