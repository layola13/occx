(* codex markdown math mermaid link checks: body transcription.
   Upstream: markdown_render local_links tail 4, math 1, math_display 16, math_tests 8, mermaid 10, preferences 2 statics + 4 tests, task_list 2, web_links 11
   at 52baeae (58 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/markdown_render/local_links_tests.rs ---- *)

(* src/markdown_render/local_links_tests.rs:50 *)
let sidebar_keeps_line_and_column_for_extensionless_source_links () =
  scenario
    [ Check "assert_eq!( sidebar_file_link(\"./logs/14:54:42-debug#L12C3\"), \
      Some(FileLink { path: \"./logs/14:54:42-debug\".into(), location: \
      Some(SourceLocation::single(/*line*/ 12, Some(3))), environment: \
      None, }), );";
      Check "for path in [\"Makefile\", \"build/Makefile\"] { assert_eq!( \
      sidebar_file_link(path), Some(FileLink { path: path.into(), \
      location: None, environment: None, }), ); }";
      Check "assert_eq!(sidebar_file_link(\"https://example.org/Makefile#L12\"), \
      None);" ]

(* src/markdown_render/local_links_tests.rs:73 *)
let file_ranges_parse_both_spellings_and_keep_columns () =
  scenario
    [ Check "for path in [ \"./src/search.ts\", \"C:/repo/search.ts\", \
      \"./src/C#/f.cs\", \"./logs/14:54:42-debug.txt\", ] { for (suffix, \
      cols) in [ (\":42-44\", (None, None)), (\":42–44\", (None, None)), \
      (\"#L42-L44\", (None, None)), (\":42:5-44:10\", (Some(5), \
      Some(10))), (\"#L42C5-L4...";
      Check "assert_eq!( sidebar_file_link(\"file:///repo/search.ts#L42-L44\"), \
      sidebar_file_link(\"/repo/search.ts:42-44\") );";
      Check "assert!(sidebar_file_link(\"a.ts:42-42\").is_some());" ]

(* src/markdown_render/local_links_tests.rs:103 *)
let file_ranges_reject_malformed_reversed_and_overflowing_coordinates () =
  scenario
    [ Check "for suffix in [ \":42-\", \":42-44-48\", \":42-bad\", \
      \":42-44:bad\", \"#L42-L\", \"#L42-L44:2\", \":44-42\", \
      \"#L44-L42\", \":0-2\", \":42:8-42:3\", \
      \":42-9999999999999999999999999999999999999\", \"#L42-L0\", ] { \
      assert_eq!( \
      sidebar_file_link(&format!(\"./src/search.ts{suffix}\")),...";
      Check "assert_eq!( sidebar_file_link(\"./literal%3A42-\").unwrap().path, \
      \"./literal:42-\" );" ]

(* src/markdown_render/local_links_tests.rs:131 *)
let file_ranges_inventory_skips_code_and_link_labels () =
  scenario
    [ Setup "let input = r\"src/search.ts:42-44 (src/other.ts#L5-L7). \
      [src/label.ts:1-2](./src/dest.ts#L8-L9) `src/inline.ts:1-2` ``` \
      src/code.ts:1-2 ``` src/_layout.tsx:1-2 src/[id]/route.ts#L1-L2 \
      https://example.org/[id]/route.ts#L2-L3 \
      src/__tests__/util.ts:42-44 https...";
      Setup "let expected = [ \"src/search.ts:42-44\", \"src/other.ts#L5-L7\", \
      \"./src/dest.ts#L8-L9\", \"src/_layout.tsx:1-2\", \
      \"src/[id]/route.ts#L1-L2\", \"src/range.ts:1-2\", \
      \"src/app/(auth)/page.tsx:2-3\", \"(group)/page.tsx:2-3\", \
      \"./logs/14:54:42-debug#L3\", \"(group)/page.tsx:2...";
      Check "assert_eq!( crate::markdown_render::file_links(input, /*cwd*/ \
      None), expected );" ]

(* ---- src/markdown_render/math.rs ---- *)

(* src/markdown_render/math.rs:326 *)
let display_tests_mod_decl =
  "mod display_tests;"

(* ---- src/markdown_render/math_display_tests.rs ---- *)

(* src/markdown_render/math_display_tests.rs:23 *)
let unicode_math_snapshot () =
  scenario
    [ Setup "let source = r\"The spectrum is $\\lambda_1 \\leq \\lambda_2$ on \
      $\\mathbb{R}^n$. $$ x=\\frac{-b\\pm\\sqrt{b^2-4ac}}{2a} $$ $$ \
      I'=\\frac{\\widetilde{I}}{\\rho} $$ $$ I'=\\frac{\\widetilde \
      I}{\\rho} $$ $$\\frac{1}{2}\\frac{3}{4}$$ $$ 3.8\\% $$ \\[ \
      \\int_0^1 x^2\\,dx=\\frac{1}{3}...";
      Snapshot "insta::assert_snapshot!(plain(source, /*width*/ 80));" ]

(* src/markdown_render/math_display_tests.rs:80 *)
let issue_48403_renders_zero_and_multiline_display () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Inline math: $0$; inline \
      operator: $\\bigwedge_{j=0}^{n}$ $$ F_{n}(s)\\land \
      \\bigwedge_{j=0}^{n} \\bigl(R(\\land T \\bigr) \\Rightarrow R. \
      $$\", /*width*/ 80 ));" ]

(* src/markdown_render/math_display_tests.rs:95 *)
let unicode_math_schrodinger_equation_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"\\[ i\\hbar \
      \\frac{\\partial}{\\partial t}\\Psi(\\mathbf r,t) = \\hat \
      H\\Psi(\\mathbf r,t) = \
      \\left[-\\frac{\\hbar^2}{2m}\\nabla^2+V(\\mathbf \
      r,t)\\right]\\Psi(\\mathbf r,t). \\]\", /*width*/ 100 ));" ]

(* src/markdown_render/math_display_tests.rs:109 *)
let unicode_math_optimization_model () =
  scenario
    [ Setup "let source = r\"Let \\(X_{gpt}=x_{gpt}\\), with \
      \\(X_{gp,-1}=I_{gp}\\). \\[ \\boxed{ \\begin{aligned} \
      \\underset{z,u,s,m\\ge0}{\\operatorname{minimize}}\\quad \
      &\\sum_{g,t}w_{\\pi_{gt}}u_{gt} \
      +\\lambda\\sum_t\\sum_{(g,p)\\in\\mathcal J_t}\\kappa_{pt}m_{gpt} \
      +\\mu\\sum_{(g,t)\\in\\m...";
      Setup "let rendered = plain(source, /*width*/ 240);";
      Check "assert!(!rendered.contains('\\\\'), \"{rendered}\");";
      Snapshot "insta::assert_snapshot!(rendered);" ]

(* src/markdown_render/math_display_tests.rs:149 *)
let unicode_math_display_limits () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"\\[ \
      \\underset{x,u,m\\ge0}{\\operatorname{minimize}}\\quad \
      \\sum_{g,t}x_{gpt}+\\lambda\\sum^{N}_{i=1}y_i \\] \\[ \
      \\sum_{i=1}^N\\frac{x_i}{y_i}\\overset{\\text{def}}{=}\\underset{j\\in \
      J}{\\min} z_j \\] \\[ \\sum_{j=\\sum_i^n i}^N x_j \\] \\[ \
      \\sum_...";
      Check "assert_eq!( render(r\"\\sum_i^N x_i\", MathMode::Display), \
      render(r\"\\sum^N_i x_i\", MathMode::Display) );";
      Check "for source in [r\"\\sum_i_j\", r\"\\sum^i^j\", r\"\\sum_\", \
      r\"\\sum^_i\"] { assert_eq!(render(source, MathMode::Display), \
      None, \"{source}\"); }";
      Setup "let source = r\"\\[\\sum_{i,j,k=1}^{123456789}x_i\\]\";";
      Check "assert_eq!( plain(source, /*width*/ 12), \
      plain(&format!(\"`{source}`\"), /*width*/ 12) );";
      Check "assert_eq!( render( &format!( \
      r\"\\begin{{aligned}}{}\\end{{aligned}}\", r\"\\sum_i \
      x_i\\\\\".repeat(/*n*/ 9) ), MathMode::Display ), None );" ]

(* src/markdown_render/math_display_tests.rs:200 *)
let unicode_math_underbrace () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"\\[ \
      \\varphi=\\underbrace{(x\\lor y\\lor \
      z)}_{C_1}\\land\\underbrace{(\\neg x\\lor y)}_{C_2} \\] \
      $$\\underbrace{x}_{\\text{term}}+\\underbrace{xy}_{C_3}+\\underbrace{x+y}_{C_4}$$ \
      $$\\underbrace{a+bc}_{\\text{total}}$$\", /*width*/ 80 ));";
      Check "for source in [ r\"\\underbrace{x+y}\", r\"\\underbrace{x+y}_C\", \
      r\"\\underbrace{}_{C}\", r\"\\underbrace{x}_{}\", \
      r\"\\underbrace{\\frac{x}{y}}_{C}\", \
      r\"\\underbrace{x}_{\\frac{a}{b}}\", \
      r\"\\underbrace{\\underbrace{x}_{a}}_{b}\", ] { \
      assert_eq!(render(source, MathMode::Display...";
      Check "assert_eq!(render(r\"\\underbrace{x}_{C}\", MathMode::Inline), \
      None);";
      Setup "let formula = r\"$$\\underbrace{abcdefghij}_{C_1}$$\";";
      Check "assert_eq!( plain(formula, /*width*/ 12), \
      plain(&format!(\"`{formula}`\"), /*width*/ 12) );" ]

(* src/markdown_render/math_display_tests.rs:231 *)
let unicode_math_grouped_scripts_and_annotations () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Indices: \\(x_{gpt} + x_{i,j} + \
      w_{\\pi_{gt}} + x^{q+1} + x_{g}^2\\). Native scripts: \\(x_i^2 + \
      y_{10}\\). Sets: \\(\\mathcal Q_t\\). Annotations: \
      \\(\\underset{i\\in I}{\\min} x_i\\), \
      \\(\\overset{\\text{def}}{=}\\).\", /*width*/ 100 ));" ]

(* src/markdown_render/math_display_tests.rs:241 *)
let integral_limits_and_parenthesized_matrices () =
  scenario
    [ Setup "let formulas = [ r\"$$\\int_{0}^{\\infty} e^{-x}\\,dx = 1$$\", \
      r\"$$A=\\begin{pmatrix}1&2\\\\3&4\\end{pmatrix}$$\", \
      r\"$$v=\\begin{pmatrix}10&20&30\\end{pmatrix}$$\", \
      r\"$$\\begin{pmatrix}\\frac{1}{2}&0\\\\*100&x\\end{pmatrix}v$$\", \
      r\"$$\\begin{pmatrix}a&b\\\\ *x&y\\\\ [2pt]&z\\end{pm...";
      Snapshot "insta::assert_snapshot!(plain(&formulas.join(\"\\n\\n\"), \
      /*width*/ 80));";
      Check "for formula in formulas { assert_eq!( plain(formula, /*width*/ \
      10), plain(&format!(\"`{formula}`\"), /*width*/ 10) ); }" ]

(* src/markdown_render/math_display_tests.rs:259 *)
let unicode_math_aligned_fraction_and_narrow_fallback () =
  scenario
    [ Setup "let formula = r\"\\[ \\begin{aligned} \\frac{x}{z}&=\\frac{1}{2} \
      &&\\text{first}\\\\ y_{gpt}&=3 &&\\text{second}\\\\ \\end{aligned} \
      \\]\";";
      Snapshot "insta::assert_snapshot!(format!( \"Wide:\\n{}\\n\\nNarrow:\\n{}\", \
      plain(formula, /*width*/ 80), plain(formula, /*width*/ 12) ));" ]

(* src/markdown_render/math_display_tests.rs:274 *)
let unicode_math_aligned_preserves_fraction_geometry () =
  scenario
    [ Setup "let source = r\"\\[ \\begin{aligned} \
      \\frac{x}{y}+\\frac{1}{123456789}&=0\\\\ \
      \\frac{123456789}{1}+\\frac{y}{x}&=1 \\end{aligned} \\] \\[ \
      \\begin{aligned}\\frac{a}{b}\\end{aligned}=c \\] \\[ \
      \\begin{aligned}x&=\\begin{aligned}\\frac{a}{b}\\end{aligned}\\\\y&=2\\end{aligned} \
      \\]\";";
      Setup "let rendered = plain(source, /*width*/ 80);";
      Snapshot "insta::assert_snapshot!(rendered);";
      Setup "let spaced = source .replace('&', \" \\n &\") .replace(r\"\\\\\", \
      \" \\n \\\\\\\\\") .replace(r\"\\end{aligned}\", \" \\n \
      \\\\end{aligned}\");";
      Check "assert_eq!(plain(&spaced, /*width*/ 80), rendered);" ]

(* src/markdown_render/math_display_tests.rs:299 *)
let unicode_math_structured_bounds_and_invalid_input () =
  scenario
    [ Setup "let source = format!( \
      r\"\\begin{{aligned}}\\frac{{a}}{{b}}{}&=0\\end{{aligned}}\", \
      \"x\".repeat(/*n*/ 252) );";
      Setup "let rendered = render(&source, MathMode::Display).expect(\"fits \
      the layout width limit\");";
      Check "assert_eq!( render(&source.replace('&', \" \\n &\"), \
      MathMode::Display), Some(rendered) );";
      Check "assert_eq!( render( &format!( \
      r\"\\begin{{aligned}}{}\\end{{aligned}}\", \
      \"x&=1\\\\\\\\\".repeat(/*n*/ 16) ), MathMode::Display ) \
      .map(|math| math.text), Some(vec![\"x =1\"; 16].join(\"\\n\")) );";
      Check "for source in [ r\"\\begin{aligned}x&=1\", \
      r\"\\begin{aligned}x&=1\\end{matrix}\", \
      r\"\\begin{aligned}[b]x&=1\\end{aligned}\", \
      r\"\\begin{aligned}x&={a&b}\\end{aligned}\", \
      r\"\\begin{aligned}x&=1\\\\[bad]y&=2\\end{aligned}\", \
      r\"\\begin{aligned}x&=1\\\\[NaNmm]y&=2\\end{aligned}\", r\"...";
      Check "for source in [ format!( \
      r\"\\begin{{aligned}}{}\\end{{aligned}}\", \
      \"x&=1\\\\\\\\\".repeat(/*n*/ 17) ), format!( \
      r\"\\begin{{aligned}}{}x\\end{{aligned}}\", \"x&\".repeat(/*n*/ \
      17) ), format!(r\"\\boxed{{{}}}\", \"x\".repeat(/*n*/ 254)), \
      format!(\"{}x{}\", r\"\\boxed{\".repeat(/*n*..." ]

(* src/markdown_render/math_display_tests.rs:352 *)
let unicode_math_narrow_layout_stays_meaningful () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( \"$$\\\\frac{a+b}{c+d}$$\\n\\nWords \
      $\\\\alpha^2$ more words.\", /*width*/ 12 ));";
      Check "for width in [80, 14] { for prefix in [ \"- a\\n - b\\n - c\\n\\n \
      \", \"- a\\n - b\\n - c\\n\", \"> > > Quote\\n\", ] { let formula \
      = r\"$$\\frac{1234567890}{x}$$\"; assert_eq!( \
      plain(&format!(\"{prefix}{formula}\"), width), \
      plain(&format!(\"{prefix}`{formula}`\"), width) ); } }";
      Act "// A fraction too wide to retain its geometry stays source, using \
      ordinary text wrapping. assert_eq!( \
      plain(\"$$\\\\frac{abcdefghij}{k}$$\", /*width*/ 12), \
      plain(\"`$$\\\\frac{abcdefghij}{k}$$`\", /*width*/ 12) );" ]

(* src/markdown_render/math_display_tests.rs:378 *)
let unicode_math_pending_display_tracks_original_offset () =
  scenario
    [ Check "assert_eq!( MathMarkdown::new(\"Prose\\n\\n$$\\nx^2\\n\\n\", \
      Options::empty(), Some(80)).pending_start, Some(7) );";
      Check "assert_eq!( MathMarkdown::new(\"```\\n$$\\n\", Options::empty(), \
      Some(80)).pending_start, None );";
      Check "assert_eq!( MathMarkdown::new(\"echo $$\\n\", Options::empty(), \
      Some(80)).pending_start, None );";
      Setup "let duplicate = \"- [ref]: /first\\n- [ref]: /second 'example\\n \
      $$\\n end'\";";
      Check "assert_eq!( MathMarkdown::new(duplicate, Options::empty(), \
      Some(80)).pending_start, None );";
      Setup "let following = \"- [ref]: /first\\n\\\\[\";";
      Check "assert_eq!( MathMarkdown::new(following, Options::empty(), \
      Some(80)).pending_start, following.find(\"\\\\[\") );";
      Setup "let excess_cells = \"a|\\n-|\\nb|$$\\nc|]: $$\\n\\n$$\\nx\\n$$\";";
      Check "assert_eq!( MathMarkdown::new(excess_cells, \
      Options::ENABLE_TABLES, Some(80)).pending_start, None );" ]

(* src/markdown_render/math_display_tests.rs:409 *)
let unicode_math_nested_fractions_and_oversized_pending_stay_source () =
  scenario
    [ Check "for source in [r\"\\frac{\\frac{a}{b}}{c}\", \
      r\"\\frac{a}{\\frac{b}{c}}\"] { assert_eq!(render(source, \
      MathMode::Display), None); }";
      Setup "let source = format!(\"$$\\n{}\", \"x\".repeat(/*n*/ 5000));";
      Check "assert_eq!( MathMarkdown::new(&source, Options::empty(), \
      Some(80)).pending_start, None );" ]

(* src/markdown_render/math_display_tests.rs:421 *)
let unicode_math_oversized_display_stays_literal () =
  scenario
    [ Check "for (open, close) in [(\"$$\", \"$$\"), (\"\\\\[\", \"\\\\]\")] { \
      for ending in [\"\", close] { let source = \
      format!(\"{open}\\n{}{ending}\", \"# x\\n- y\\n\".repeat(/*n*/ \
      600)); assert_eq!(plain(&source, /*width*/ 80), \
      source.trim_end()); } }" ]

(* src/markdown_render/math_display_tests.rs:431 *)
let unicode_math_pending_source_and_pid_boundaries () =
  scenario
    [ Check "for (open, close) in [(\"$$\", \"$$\"), (\"\\\\[\", \"\\\\]\")] { \
      assert_eq!( plain(&format!(\"{open}\\nx^2\\n\\n+y^2\\n{close}\"), \
      /*width*/ 80), \"x² +y²\" ); let source = \
      format!(\"{open}\\nx\\n{close} trailing\\n{close}\\n\\nAfter \
      $\\\\alpha$.\"); assert_eq!( plain(&source, /*width...";
      Check "for source in [\"$$\\n# x\\n\", \"$$\\n- x\\n\", \"\\\\[\\n# \
      x\\n\", \"\\\\[\\n- x\\n\"] { assert_eq!(plain(source, /*width*/ \
      80), source.trim_end()); }";
      Setup "let source = format!(\"{}After $\\\\alpha$.\", \"prose \
      \\\\[\\n\".repeat(/*n*/ 1000));";
      Setup "let math = MathMarkdown::new(&source, Options::empty(), Some(80));";
      Check "assert_eq!(math.display_ranges.len(), 1);";
      Check "assert!(math.replacements.is_empty());";
      Check "assert_eq!( plain( \"echo $$\\n\\n$$\\nx^2\\n$$\\n\\nAfter \
      $\\\\alpha$.\", /*width*/ 80 ), \"echo $$\\n\\nx²\\n\\nAfter α.\" \
      );";
      Check "assert_eq!( plain( \"$$\\nprice=\\\\$$$\\n\\nAfter \
      $\\\\alpha$.\\n\\n$$\\\\beta$$\", /*width*/ 80 ), \
      \"$$\\nprice=\\\\$$$\\n\\nAfter α.\\n\\nβ\" );" ]

(* ---- src/markdown_render/math_tests.rs ---- *)

(* src/markdown_render/math_tests.rs:16 *)
let unicode_math_inline_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Inline $\\alpha^2 + \\beta_{10}$ \
      on $\\mathbb{R}^n$. Root $\\sqrt{x^2+y^2}$ and fraction \
      $a/\\frac{b}{c}$. Percent: $3.8\\%$ and $100000 \\times 3.8\\% \
      \\times \\frac{360}{365} \\approx 3747.95$. Unsupported: \
      $\\unknown{x_y}$ and $\\frac..." ]

(* src/markdown_render/math_tests.rs:29 *)
let unicode_math_inline_narrow_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Words $\\alpha^2 + \\beta_1$ \
      more words and $\\sqrt{x}$.\", /*width*/ 16 ));" ]

(* src/markdown_render/math_tests.rs:37 *)
let unicode_math_accents_and_symbols_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Operators: $\\hat H^2 + \
      \\hbar^2$, $\\ell$, $A\\dagger$, $B\\ddagger$. Accents: \
      $\\bar{x}_1$, $\\tilde{x}^2$, $\\vec{v}_i$, $\\dot{x}$, \
      $\\ddot{x}$. Greek accents: $\\hat{\\Psi}^2$, $\\bar{\\varrho}$, \
      $\\tilde{\\varsigma}$. Other symbols: $..." ]

(* src/markdown_render/math_tests.rs:57 *)
let unicode_math_named_delimiters_snapshot () =
  scenario
    [ Snapshot "insta::assert_snapshot!(plain( r\"Inner product: \
      $\\left\\langle\\hat H\\right\\rangle$. Rounding: $\\lfloor \
      x\\rfloor + \\left\\lceil y\\right\\rceil$. Norms: $\\left\\lVert \
      v\\right\\rVert$, $\\lvert x\\rvert$, $\\left\\|w\\right\\|$. \
      Sets: $\\left\\{x\\right\\}$, $\\lbrace y\\rbrac..." ]

(* src/markdown_render/math_tests.rs:69 *)
let unicode_math_accents_reject_ambiguous_arguments () =
  scenario
    [ Check "for source in [ r\"\\hat{xy}\", r\"\\bar{x+y}\", \
      r\"\\tilde{x^2}\", r\"\\vec{\\frac{x}{y}}\", r\"\\dot{}\", \
      r\"\\ddot{ }\", r\"\\hat\", \"\\\\hat{\\u{0302}}\", ] { for mode \
      in [MathMode::Inline, MathMode::Display] { \
      assert_eq!(render(source, mode), None, \"{source}\"); } \
      assert_eq!( pl..." ]

(* src/markdown_render/math_tests.rs:91 *)
let unicode_math_preserves_markdown_contexts () =
  scenario
    [ Check "for (source, expected) in [ ( r\"**$\\alpha_1$** &amp; \\$5.00 and \
      $\\beta^2$\", \"α₁ & $5.00 and β²\", ), ( r\"`$\\alpha$` $HOME \
      ${HOME} $(echo x) $5 and $10\", r\"$\\alpha$ $HOME ${HOME} $(echo \
      x) $5 and $10\", ), ( r\"[x](https://example.com/$HOME) and \
      $\\alpha$\", \"x (..." ]

(* src/markdown_render/math_tests.rs:121 *)
let unicode_math_bounds_and_unsupported_input () =
  scenario
    [ Check "for source in [ r\"\\unknown{x}\", r\"\\frac{a}\", \"{x\", \"x}\", \
      \"^2\", \"x^2^3\", \"{a+b}^2\", \"{x^2}^3\", r\"\\frac{a}{b}^2\", \
      r\"\\sqrt[3]{x}\", r\"\\sqrt [3]{x}\", r\"\\left x\", \
      r\"\\left\\alpha x\\right\\rangle\", r\"\\left\\ \", \
      r\"\\text{\\alpha}\", r\"\\begin{matrix}a&b\\end{matrix}\", ] { \
      a...";
      Check "for source in [ format!(\"{}x{}\", \"{\".repeat(/*n*/ 40), \
      \"}\".repeat(/*n*/ 40)), \"x\".repeat(/*n*/ 300), format!(\"{}x\", \
      \"\\\\sqrt\".repeat(/*n*/ 100)), ] { assert_eq!(render(&source, \
      MathMode::Inline), None); }" ]

(* src/markdown_render/math_tests.rs:156 *)
let unicode_math_oversized_display_does_not_hide_following_inline_math () =
  scenario
    [ Check "for (open, close) in [(\"$$\", \"$$\"), (r\"\\[\", r\"\\]\")] { \
      let source = format!( \"{open}\\n{}\\n{close}\\n\\nAfter \
      $\\\\alpha$.\\n\", \"x\".repeat(/*n*/ 5000) ); \
      assert!(plain(&source, /*width*/ 80).ends_with(\"After α.\")); }" ]

(* ---- src/markdown_render/mermaid_tests.rs ---- *)

(* src/markdown_render/mermaid_tests.rs:5 *)
let markdown_text () =
  scenario
    [ Act "render_markdown_text_with_width(source, Some(width)) .lines \
      .iter() .map(|line| { line.spans .iter() .map(|span| \
      span.content.as_ref()) .collect::<String>() }) \
      .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/markdown_render/mermaid_tests.rs:20 *)
let mermaid_fences_use_native_renderer_for_every_family () =
  scenario
    [ Check "for source in [ \"%% heading\\nflowchart TD; A --> B\", \"graph \
      LR; A --> B\", \"flowchart TB; subgraph Old[Old approach]; A --> \
      B; end; subgraph New[New approach]; C --> D; end; B --> C\", \
      \"flowchart; A -- send --> B & C; B <-.-> C\", \"sequenceDiagram; \
      A->>B: requ..." ]

(* src/markdown_render/mermaid_tests.rs:41 *)
let mermaid_nested_fences_and_unicode () =
  scenario
    [ Setup "let source = \"> ~~~~mermaid\\n> flowchart TD\\n> A[请求] --> \
      B[Réponse]\\n> ~~~~~\\n\\n- Diagram:\\n\\n ```mermaid\\n flowchart \
      LR\\n A --> B\\n ```\\n\";";
      Snapshot "assert_snapshot!(markdown_text(source, /*width*/ 60));" ]

(* src/markdown_render/mermaid_tests.rs:47 *)
let mermaid_quoted_labels_and_ampersands () =
  scenario
    [ Setup "let source = r#\"```mermaid flowchart LR A[\"Your saved order\"] \
      -->|\"Review<br/>order\"| B[\"Review & confirm\"] --> C[\"DoorDash \
      checkout\"] ```\"#;";
      Setup "let output = markdown_text(source, /*width*/ 100);";
      Check "assert!(output.starts_with('┌'));";
      Snapshot "assert_snapshot!(output);" ]

(* src/markdown_render/mermaid_tests.rs:58 *)
let mermaid_entities_keep_source () =
  scenario
    [ Setup "let source = \"```mermaid\\nsequenceDiagram\\nA->>B: \
      &amp;\\n```\";";
      Setup "let output = markdown_text(source, /*width*/ 100);";
      Check "assert!(output.ends_with(&markdown_text( \
      &source.replacen(\"mermaid\", \"unknown\", /*count*/ 1), /*width*/ \
      100, )));" ]

(* src/markdown_render/mermaid_tests.rs:68 *)
let mermaid_stadium_flowchart () =
  scenario
    [ Setup "let source = \"```mermaid flowchart TD A([What should I work on?]) \
      --> B{Anything urgent?} B -->|Yes| C[Handle the urgent task] B \
      -->|No| D{Have a clear goal?} D -->|No| E[Pick one useful outcome] \
      E --> F[Choose the smallest next step] D -->|Yes| F F --> G[F...";
      Setup "let output = markdown_text(source, /*width*/ 100);";
      Check "assert!(output.starts_with('╭'));";
      Snapshot "assert_snapshot!(output);";
      Check "assert!( markdown_text(source, /*width*/ \
      40).ends_with(&markdown_text( &source.replacen(\"mermaid\", \
      \"unknown\", /*count*/ 1), /*width*/ 40, )) );" ]

(* src/markdown_render/mermaid_tests.rs:96 *)
let mermaid_unclosed_blocks_keep_source_without_notice () =
  scenario
    [ Check "for (source, width) in [ (\"```mermaid\\nflowchart LR\\nA --> \
      B\\n\", 80), (\"```mermaid\\nflowchart TD\\nA[unfinished\\n\", \
      80), (\"````mermaid\\nflowchart LR\\nA --> B\\n```\\n\", 80), (\"> \
      ```mermaid\\n> flowchart LR\\n> A --> B\\n\", 80), ] { assert_eq!( \
      markdown_text(sourc..." ]

(* src/markdown_render/mermaid_tests.rs:112 *)
let mermaid_fallback_notices_preserve_source () =
  scenario
    [ Setup "let mut cases = Vec::new();";
      Check "for (name, source, width) in [ (\"invalid\", \
      \"```mermaid\\nflowchart LR\\nA[unfinished\\n```\", 80), \
      (\"unsupported\", \"```mermaid\\npie\\n\\\"Cats\\\": 2\\n```\", \
      80), ( \"unsupported shape after supported edges\", \
      \"```mermaid\\nflowchart TD\\nP --> Q\\nA[(Database)]\\n```\", \
      80...";
      Snapshot "assert_snapshot!(cases.join(\"\\n\\n---\\n\\n\"));" ]

(* src/markdown_render/mermaid_tests.rs:162 *)
let mermaid_fallback_notices_follow_nested_indentation () =
  scenario
    [ Setup "let source = \"> ```mermaid\\n> pie\\n> \\\"Cats\\\": 2\\n> \
      ```\\n\\n- Diagram:\\n\\n ```mermaid\\n pie\\n \\\"Cats\\\": 2\\n \
      ```\\n\";";
      Snapshot "assert_snapshot!(markdown_text(source, /*width*/ 40));" ]

(* src/markdown_render/mermaid_tests.rs:168 *)
let mermaid_styles_follow_the_supplied_theme () =
  scenario
    [ Act "use two_face::theme::EmbeddedThemeName;";
      Setup "let themes = two_face::theme::extra();";
      Setup "let fallback = syntect::highlighting::Theme::default();";
      Setup "let mut cases = Vec::new();";
      Act "for (name, theme) in [ (\"dark\", \
      themes.get(EmbeddedThemeName::Dracula)), (\"light\", \
      themes.get(EmbeddedThemeName::SolarizedLight)), (\"fallback\", \
      &fallback), ] { let colors = if name == \"light\" { \
      crate::terminal_probe::DefaultColors { fg: (30, 30, 30), bg: (2...";
      Snapshot "assert_snapshot!(cases.join(\"\\n\\n\"));" ]

(* ---- src/markdown_render/preferences.rs ---- *)

(* src/markdown_render/preferences.rs:14 *)
let rendering_static =
  "static RENDERING: std::cell::Cell<TuiRendering> = \
      std::cell::Cell::new(TuiRendering::default())"

(* src/markdown_render/preferences.rs:71 *)
let document_links_static =
  "static DOCUMENT_LINKS: std::cell::Cell<DocumentLinks> = const { \
      std::cell::Cell::new(DocumentLinks::Disabled) }"

(* ---- src/markdown_render/preferences_tests.rs ---- *)

(* src/markdown_render/preferences_tests.rs:15 *)
let sandbox_links_are_documents_only_in_the_cloud_reader () =
  scenario
    [ Setup "let source = \"[Full review \
      guide](sandbox:/workspace/stack/shortcut-review.md) · [Unsent \
      review request](sandbox:/workspace/stack/review-request.txt)\";";
      Setup "let render = || render_reply(source, /*width*/ None, /*cwd*/ \
      None);";
      Check "for mode in [DocumentLinks::Disabled, DocumentLinks::Local] { let \
      lines = with_document_links(mode, render); \
      assert!(lines.iter().all(|line| line.hyperlinks.is_empty())); let \
      text = Text::from(visible_lines(lines)).to_string(); \
      assert!(text.contains(\"sandbo...";
      Snapshot "with_document_links(DocumentLinks::Cloud, || { let lines = \
      render(); let streamed = \
      render_streaming_markdown_agent_with_links_and_cwd( source, \
      /*width*/ None, /*cwd*/ None, \
      crate::markdown_render::ListSpacing::AfterMultiline, ); \
      assert_eq!(streamed.lines,..." ]

(* src/markdown_render/preferences_tests.rs:63 *)
let disabled_renderers_preserve_source_independently () =
  scenario
    [ Setup "let samples = [ \"```mermaid\\nflowchart LR\\nA[Request] --> \
      B[Reply]\\n```\\n\", \"Inline $\\\\alpha_1$ and \
      \\\\(x^{2}\\\\).\\n\\n\\\\[\\n\\\\frac{a}{b}\\n\\\\]\\n\", \"| \
      **Name** | Value |\\n|---|---|\\n| `a` | path\\\\_1 &amp; \\\\* \
      |\\n\", \"- [ ] Pending\\n- [x] Done\\n- Ordinary\\n\", ];";
      Setup "let defaults = samples.map(render_markdown_text);";
      Setup "let mut snapshot = Vec::new();";
      Check "for rendering in [ TuiRendering { mermaid: false, \
      ..Default::default() }, TuiRendering { math: false, \
      ..Default::default() }, TuiRendering { tables: false, \
      ..Default::default() }, TuiRendering { lists: false, \
      ..Default::default() }, ] { init(rendering); for...";
      Snapshot "insta::assert_snapshot!(snapshot.join(\"\\n\\n---\\n\\n\"));" ]

(* src/markdown_render/preferences_tests.rs:110 *)
let disabled_mermaid_keeps_unsupported_source_without_notice () =
  scenario
    [ Act "init(TuiRendering { mermaid: false, ..Default::default() });";
      Setup "let source = \"```mermaid\\npie\\n\\\"Cats\\\": 2\\n```\\n\";";
      Setup "let rendered = render_markdown_text(source);";
      Act "init(TuiRendering::default());";
      Check "assert_eq!( rendered.to_string(), \
      render_markdown_text(&source.replacen(\"mermaid\", \"unknown\", \
      /*count*/ 1)).to_string(), );" ]

(* src/markdown_render/preferences_tests.rs:125 *)
let disabled_tables_keep_markdown_fences_and_cell_markup () =
  scenario
    [ Act "init(TuiRendering { tables: false, ..Default::default() });";
      Check "for fence in [ \"```md\", \"```markdown\", \"~~~markdown\", \
      \"```MARKDOWN title=example\", ] { let closer = &fence[..3]; let \
      source = format!(\"{fence}\\n| A | B |\\n|---|---|\\n| **a** | \
      $x^2$ |\\n{closer}\\n\"); \
      assert_eq!(render_markdown_text(&source).to_string(), sour...";
      Setup "let quoted = \"> ```md\\n> Intro\\n>\\n>| A | B |\\n> \
      |---|---|\\n> | a | b |\\n>\\n>> literal\\n> ```\\n\";";
      Setup "let rendered = render_markdown_text(quoted).to_string();";
      Snapshot "insta::assert_snapshot!(\"disabled_tables_keep_mixed_quote_spacing\", \
      rendered);";
      Setup "let streamed = render_streaming_markdown_agent_with_links_and_cwd( \
      quoted, /*width*/ None, /*cwd*/ None, \
      crate::markdown_render::ListSpacing::AfterMultiline, );";
      Check "assert_eq!( Text::from(visible_lines(streamed.lines)).to_string(), \
      rendered );";
      Act "// Four-space continuation indentation must not hide the table \
      inside a list fence. for (marker, indent) in [(\"1. \", \" \"), \
      (\"> > 1. \", \">> \")] { let listed = format!( \
      \"{marker}```md\\n{indent}| A | B \
      |\\n{indent}|---|---|\\n{indent}| a | b |\\n{indent}```\\n\" );...";
      Check "assert_eq!(render_markdown_text(prose).to_string(), \"**Not a \
      table**\");" ]

(* ---- src/markdown_render/task_list_tests.rs ---- *)

(* src/markdown_render/task_list_tests.rs:10 *)
let lists_preserve_layout () =
  scenario
    [ Setup "let sources = [ \"- [ ] Unchecked\\n- [x] Checked\\n- [X] \
      Uppercase\\n- Ordinary\\n\", \"- [ ] Parent task with enough words \
      to wrap\\n - [x] Nested task\\n - Ordinary child\\n- [x] \
      Done\\n\", \"9. [ ] Numbered task with enough words to wrap\\n10. \
      [x] Done\\n11. Ordinary\\...";
      Setup "let mut stages = Vec::new();";
      Check "for source in sources { let rendered = \
      render_markdown_text_with_width(source, Some(24)); let streamed = \
      render_streaming_markdown_lines_with_width_and_cwd( source, \
      Some(24), /*cwd*/ None, &|_| false, ListSpacing::AfterMultiline, \
      ); assert_eq!( Text::from(c...";
      Snapshot "insta::assert_snapshot!(stages.join(\"\\n---\\n\"));" ]

(* src/markdown_render/task_list_tests.rs:46 *)
let recovered_tasks_keep_copy_prefixes_and_streaming_boundary () =
  scenario
    [ Act "// The parent starts with a nested list, its first child is empty, \
      and the // last checkbox also arrives as a marker event inside a \
      paragraph. let source = \"- [ ] \\n - [X] \\n - [x] \
      done\\n\\nAfter\";";
      Setup "let rendered = render_streaming_markdown_lines_with_width_and_cwd( \
      source, Some(24), /*cwd*/ None, &|_| false, ListSpacing::Compact, \
      );";
      Check "assert_eq!(rendered.last_top_level_block_start, \
      source.find(\"After\"));";
      Setup "let prefixes = rendered .lines .iter() .filter_map(|line| \
      line.source.as_ref()?.copy.as_ref()) .map(|copy| \
      copy.prefix.as_str()) .filter(|prefix| !prefix.is_empty()) \
      .collect::<Vec<_>>();";
      Check "assert_eq!(prefixes, [\"- [ ] \", \" - [x] \", \" - [x] \"]);" ]

(* ---- src/markdown_render/web_links_tests.rs ---- *)

(* src/markdown_render/web_links_tests.rs:23 *)
let bare_urls_are_styled_without_coloring_surrounding_prose () =
  scenario
    [ Setup "let text = Text::from(visible_lines(render( \"界 \
      (https://example.com/a); https://example.com/b! \
      **https://example.com/c**\", /*width*/ 100, \
      WebLinkDisplay::LabelOnly, )));";
      Check "assert_eq!( text, Text::from(Line::from(vec![ \"界 (\".into(), \
      Span::styled(\"https://example.com/a\", \
      MarkdownStyles::default().link), \"); \".into(), \
      Span::styled(\"https://example.com/b\", \
      MarkdownStyles::default().link), \"! \".into(), \
      Span::styled(\"https://exampl...";
      Snapshot "assert_debug_snapshot!(text);" ]

(* src/markdown_render/web_links_tests.rs:44 *)
let bare_link_styling_preserves_tabs_and_unicode () =
  scenario
    [ Setup "let line = super::style_bare_links( \"界\\t(https://example.com). \
      لا src/a.ts:2-3\".bold(), \
      Style::new().fg(accent_color()).underlined(), &|_| true, \"\", );";
      Check "assert_eq!( line.line, Line::from(vec![ \"界\\t(\".bold(), \
      \"https://example.com\".bold().fg(accent_color()).underlined(), \
      \"). لا \".bold(), \
      \"src/a.ts:2-3\".bold().fg(accent_color()).underlined(), ]), );" ]

(* src/markdown_render/web_links_tests.rs:63 *)
let bare_urls_keep_link_style_when_wrapped_in_tables () =
  scenario
    [ Setup "let text = crate::terminal_palette::with_test_palette(/*colors*/ \
      None, || { Text::from(visible_lines(render( \"| Resource |\\n| --- \
      |\\n| https://example.com/docs |\", /*width*/ 20, \
      WebLinkDisplay::LabelOnly, ))) });";
      Snapshot "assert_debug_snapshot!(text);" ]

(* src/markdown_render/web_links_tests.rs:95 *)
let supporting_terminals_render_only_the_styled_label_and_keep_its_target () =
  scenario
    [ Check "for name in [ TerminalName::Ghostty, TerminalName::Iterm2, \
      TerminalName::WezTerm, TerminalName::Rex, TerminalName::Orca, \
      TerminalName::Kitty, TerminalName::VsCode, \
      TerminalName::Alacritty, TerminalName::WindowsTerminal, \
      TerminalName::Konsole, TerminalName::..." ]

(* src/markdown_render/web_links_tests.rs:155 *)
let unknown_terminals_and_multiplexers_keep_visible_destinations () =
  scenario
    [ Setup "let mut tmux = terminal(TerminalName::Orca);";
      Act "tmux.multiplexer = Some(Multiplexer::Tmux { version: None });";
      Setup "let mut zellij = terminal(TerminalName::Ghostty);";
      Act "zellij.multiplexer = Some(Multiplexer::Zellij { version: None });";
      Setup "let markdown = \"[label](https://example.com)\";";
      Setup "let expected = render(markdown, /*width*/ 80, \
      WebLinkDisplay::WithDestination);";
      Check "for (terminal, term) in [ (terminal(TerminalName::Unknown), None), \
      (terminal(TerminalName::AppleTerminal), None), \
      (terminal(TerminalName::Dumb), None), (tmux, None), (zellij, \
      None), (terminal(TerminalName::Ghostty), \
      Some(\"screen-256color\")), (terminal(Termi..." ]

(* src/markdown_render/web_links_tests.rs:184 *)
let label_only_policy_keeps_non_web_links_and_literal_urls_unchanged () =
  scenario
    [ Setup "let markdown = \"[file](./src/main.rs) \
      [mail](mailto:a@example.com)\\n\\nhttps://example.com\\n\\n`https://example.com/code`\";";
      Check "assert_eq!( render(markdown, /*width*/ 80, \
      WebLinkDisplay::LabelOnly), render(markdown, /*width*/ 80, \
      WebLinkDisplay::WithDestination), );" ]

(* src/markdown_render/web_links_tests.rs:193 *)
let empty_web_link_labels_keep_a_visible_destination () =
  scenario
    [ Check "for markdown in [ \"[](https://example.com)\", \"[ \
      ](https://example.com)\", \"[\\u{200d}](https://example.com)\", ] \
      { assert_eq!( render(markdown, /*width*/ 80, \
      WebLinkDisplay::LabelOnly), render(markdown, /*width*/ 80, \
      WebLinkDisplay::WithDestination), ); }" ]

(* src/markdown_render/web_links_tests.rs:207 *)
let empty_reader_local_links_keep_a_visible_destination () =
  scenario
    [ Check "for markdown in [ \"[](empty.md)\", \"[](./empty.md)\", \
      \"[](src/empty.md#L42)\", \"[ ](./empty.md)\", \
      \"[\\u{200d}](./empty.md)\", ] { let lines = \
      render_markdown_lines_with_width_cwd_and_hidden_link_destinations( \
      markdown, Some(80), /*cwd*/ None, &crate::markdown_re..." ]

(* src/markdown_render/web_links_tests.rs:236 *)
let label_only_web_links_keep_targets_after_prose_and_table_wrapping () =
  scenario
    [ Setup "let links = \"[plain label](https://example.com/plain) [`code \
      label`](https://example.com/code) \
      [<b>](https://example.com/html)\";";
      Check "for markdown in [ links.to_string(), format!(\"| Links |\\n| --- \
      |\\n| {links} |\"), ] { for width in [12, 40] { let lines = \
      render(&markdown, width, WebLinkDisplay::LabelOnly); let targets = \
      lines .iter() .flat_map(|line| &line.hyperlinks) .map(|link| \
      link.des..." ]

(* src/markdown_render/web_links_tests.rs:267 *)
let streaming_and_full_render_agree_with_label_only_links () =
  scenario
    [ Setup "let markdown = \"See [**label**](https://example.com) and \
      src/f.ts:42-44.\\n\\n| Resource |\\n| --- |\\n| \
      [`code`](https://example.com/code) |\\n| \
      [source](./src/f.ts#L42-L44) |\\n\\nTrailing text.\";";
      Setup "let hide_destination = &|_: &str| true;";
      Check "for width in [12, 40] { for end in 1..=markdown.len() { let prefix \
      = &markdown[..end]; let streamed = \
      render_streaming_markdown_lines_with_width_and_cwd( prefix, \
      Some(width), /*cwd*/ None, hide_destination, \
      crate::markdown_render::ListSpacing::AfterMultilin..." ]

(* src/markdown_render/web_links_tests.rs:292 *)
let label_only_and_fallback_presentations_snapshot () =
  scenario
    [ Setup "let markdown = \"plain [plain](https://example.com) `code` \
      [`code`](https://example.com)\\n\\n| Resource |\\n| --- |\\n| \
      [docs](https://example.com/docs) |\";";
      Setup "let presentations = [TerminalName::Orca, \
      TerminalName::Unknown].map(|name| { let display = \
      web_link_display(&terminal(name), /*term*/ None); \
      Text::from(visible_lines(render(markdown, /*width*/ 40, display))) \
      });";
      Snapshot "assert_debug_snapshot!(presentations);" ]

let all_scenarios =
  [ sidebar_keeps_line_and_column_for_extensionless_source_links ();
    file_ranges_parse_both_spellings_and_keep_columns ();
    file_ranges_reject_malformed_reversed_and_overflowing_coordinates ();
    file_ranges_inventory_skips_code_and_link_labels ();
    unicode_math_snapshot ();
    issue_48403_renders_zero_and_multiline_display ();
    unicode_math_schrodinger_equation_snapshot ();
    unicode_math_optimization_model ();
    unicode_math_display_limits ();
    unicode_math_underbrace ();
    unicode_math_grouped_scripts_and_annotations ();
    integral_limits_and_parenthesized_matrices ();
    unicode_math_aligned_fraction_and_narrow_fallback ();
    unicode_math_aligned_preserves_fraction_geometry ();
    unicode_math_structured_bounds_and_invalid_input ();
    unicode_math_narrow_layout_stays_meaningful ();
    unicode_math_pending_display_tracks_original_offset ();
    unicode_math_nested_fractions_and_oversized_pending_stay_source ();
    unicode_math_oversized_display_stays_literal ();
    unicode_math_pending_source_and_pid_boundaries ();
    unicode_math_inline_snapshot ();
    unicode_math_inline_narrow_snapshot ();
    unicode_math_accents_and_symbols_snapshot ();
    unicode_math_named_delimiters_snapshot ();
    unicode_math_accents_reject_ambiguous_arguments ();
    unicode_math_preserves_markdown_contexts ();
    unicode_math_bounds_and_unsupported_input ();
    unicode_math_oversized_display_does_not_hide_following_inline_math ();
    markdown_text ();
    mermaid_fences_use_native_renderer_for_every_family ();
    mermaid_nested_fences_and_unicode ();
    mermaid_quoted_labels_and_ampersands ();
    mermaid_entities_keep_source ();
    mermaid_stadium_flowchart ();
    mermaid_unclosed_blocks_keep_source_without_notice ();
    mermaid_fallback_notices_preserve_source ();
    mermaid_fallback_notices_follow_nested_indentation ();
    mermaid_styles_follow_the_supplied_theme ();
    sandbox_links_are_documents_only_in_the_cloud_reader ();
    disabled_renderers_preserve_source_independently ();
    disabled_mermaid_keeps_unsupported_source_without_notice ();
    disabled_tables_keep_markdown_fences_and_cell_markup ();
    lists_preserve_layout ();
    recovered_tasks_keep_copy_prefixes_and_streaming_boundary ();
    bare_urls_are_styled_without_coloring_surrounding_prose ();
    bare_link_styling_preserves_tabs_and_unicode ();
    bare_urls_keep_link_style_when_wrapped_in_tables ();
    supporting_terminals_render_only_the_styled_label_and_keep_its_target ();
    unknown_terminals_and_multiplexers_keep_visible_destinations ();
    label_only_policy_keeps_non_web_links_and_literal_urls_unchanged ();
    empty_web_link_labels_keep_a_visible_destination ();
    empty_reader_local_links_keep_a_visible_destination ();
    label_only_web_links_keep_targets_after_prose_and_table_wrapping ();
    streaming_and_full_render_agree_with_label_only_links ();
    label_only_and_fallback_presentations_snapshot () ]

(* ---- executable semantic pins ---- *)
(* Sidebar/sandbox link guards (local_links_tests +
   preferences_tests): cloud sandbox documents resolve,
   malformed sandbox/local destinations reject, location
   line/column survive, reversed/overflowing ranges
   reject instead of crashing. *)
let markdown_math_mermaid_link_pin =
  let module W = Codex_markdown_render_writer in
  let previous_cloud = !W.document_links_cloud in
  W.document_links_cloud := true;
  let invalid =
    List.for_all
      (fun destination -> W.sidebar_file_link destination = None)
      [ "sandbox:relative"; "sandbox://host/file";
        "sandbox:/%2Fhost/file";
        "sandbox:/workspace/a%5Cb.md"; "sandbox:/file?query";
        "sandbox:/x%00"; "//server/share/"; "~/notes.md";
        "./notes.md/#L1"; "https://example.org/Makefile#L12";
        "./src/search.ts:44-42"; "./src/search.ts:#L44-L42";
        "./src/search.ts:42-9999999999999999999999999999999999999";
        "./src/search.ts#L42-L9999999999999999999999999999999999999" ]
  in
  let sandbox_ok =
    match
      W.sidebar_file_link
        "sandbox:/workspace/stack/shortcut-review.md"
    with
    | Some { W.link_path; _ } ->
        link_path = "/workspace/stack/shortcut-review.md"
    | None -> false
  in
  let location_ok =
    match W.sidebar_file_link "./logs/14:54:42-debug#L12C3" with
    | Some
        { W.link_path; W.link_line = Some 12;
          W.link_column = Some 3 } ->
        link_path = "./logs/14:54:42-debug"
    | _ -> false
  in
  let extensionless_ok =
    List.for_all
      (fun path -> W.sidebar_file_link path <> None)
      [ "Makefile"; "build/Makefile" ]
  in
  W.document_links_cloud := previous_cloud;
  invalid && sandbox_ok && location_ok && extensionless_ok
