(* Unit-test surface, tui support round 5 line E pins
   (2026-12-27).  Semantic 1:1 pins for the markdown
   render subclusters, markdown copy, renderable flex
   and highlight streaming; assertions not weakened.
   Dual caliber: A+B semantic pins 52 and D snapshot
   entries 34 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen, never auto-accepted.
   Fail-open first: malformed/nested/escaped/code/HTML
   directives stay literal, sandbox links are documents
   only in the cloud reader, unknown math and
   unsupported mermaid stay source, destinations hide
   only behind a visible label on a supporting direct
   terminal, malformed file ranges reject. *)

module S = Codex_markdown_text_render_adjacent_state

let contains = S.contains
let rep n s = String.concat "" (List.init n (fun _ -> s))

let all_pins =
  [ (* file citations *)
    ( "web file citations preserve rendered labels and destinations",
      List.for_all
        (fun dest ->
          let citation =
            ":codex-file-citation{path=\"" ^ dest
            ^ "\" purpose=\"output\"}"
          in
          S.citation_text ~cwd:None citation
          = " (" ^ dest ^ ")"
          && S.citation_text ~cwd:(Some "/tmp") citation
             = " (" ^ dest ^ ")"
          && S.citation_hyperlink dest
             = Some (2, String.length dest + 2, dest)
          && S.citation_text ~cwd:None ("[](" ^ dest ^ ")")
             = " (" ^ dest ^ ")")
        [ "https://docs.google.com/spreadsheets/d/example/edit?tab=Q1%20Plan#gid=123";
          "http://example.com/report%2Ffinal?download=1&name=a%20b#section";
          "https://example.com/report:10:2-20:4";
          "https://example.com/report#L10-L20";
          "https://example.com/report?range=A1:B10" ] );
    ( "web file citation snapshot",
      S.citation_text ~cwd:None
        ":codex-file-citation{path=\"https://docs.google.com/spreadsheets/d/example/edit?tab=Q1%20Plan#gid=123\" purpose=\"output\"}"
      = " (https://docs.google.com/spreadsheets/d/example/edit?tab=Q1%20Plan#gid=123)" );
    ( "file citation paths preserve markdown significant characters",
      List.for_all
        (fun path ->
          S.citation_text ~cwd:None
            (":codex-file-citation{path=\"" ^ path ^ "\"}")
          = path)
        [ "/tmp/a*b*.txt"; "/tmp/$x$/report.md";
          "/tmp/a`b`.txt"; "/tmp/a<b>.txt"; "/tmp/report#L10";
          "/tmp/report:10"; "/tmp/report%20final.xlsx";
          "/tmp/report?final.xlsx"; "file://[" ] );
    ( "file url citation preserves literal query delimiters snapshot",
      S.citation_text ~cwd:(Some "/tmp")
        ":codex-file-citation{path=\"file:///tmp/report?final.xlsx\"}"
      = "report?final.xlsx"
      && S.citation_text ~cwd:(Some "C:/repo")
           ":codex-file-citation{path=\"file:///C:/repo/report?final.xlsx\"}"
         = "report?final.xlsx"
      && S.citation_text ~cwd:(Some "C:/repo")
           ":codex-file-citation{path=\"file://localhost/C:/repo/report?final.xlsx\"}"
         = "report?final.xlsx" );
    ( "file citations inside code existing links and html remain literal",
      let citation =
        ":codex-file-citation{path=\"/tmp/report.xlsx\" purpose=\"output\"}"
      in
      S.citation_text ~cwd:None ("`" ^ citation ^ "`")
      = citation
      && S.citation_text ~cwd:None
           ("```text\n" ^ citation ^ "\n```\n")
         = citation
      && S.citation_text ~cwd:None
           ("<span title='" ^ citation ^ "'>")
         = "<span title='" ^ citation ^ "'>"
      && S.citation_text ~cwd:None
           ("<!-- " ^ citation ^ " -->")
         = "<!-- " ^ citation ^ " -->"
      && S.citation_text ~cwd:None
           ("[" ^ citation ^ "](https://example.com)")
         = citation ^ " (https://example.com)" );
    ( "file citations accept unquoted paths and trailing windows separators",
      S.citation_text ~cwd:None
        ":codex-file-citation{path=\"C:\\Users\\me\\.codex\\report.xlsx\"}"
      = "C:/Users/me/.codex/report.xlsx"
      && S.citation_text ~cwd:None
           ":codex-file-citation{path=/tmp/a*b*.txt purpose=output}"
         = "/tmp/a*b*.txt"
      && S.citation_text ~cwd:None
           ":codex-file-citation{path=\"C:\\repo\\\" purpose=\"output\" sheet=\"Q1=Actual\"}"
         = "C:/repo/"
      && S.citation_text ~cwd:None
           ":codex-file-citation{path=\"/tmp/a\\\"b\" label=\"team's \\\"report\\\"\"}"
         = "/tmp/a\"b" );
    ( "file citations preserve escaped nested and reference directives",
      let citation = ":codex-file-citation{path=/tmp/report.xlsx}" in
      S.citation_text ~cwd:None ("\\" ^ citation) = citation
      && S.citation_text ~cwd:None
           ("\\" ^ citation ^ " and " ^ citation)
         = citation ^ " and /tmp/report.xlsx"
      && S.citation_text ~cwd:None
           (":unsupported{value=\"" ^ citation ^ "\"}")
         = ":unsupported{value=\"" ^ citation ^ "\"}"
      && S.citation_text ~cwd:None (":::" ^ citation)
         = ":::" ^ citation
      && S.citation_text ~cwd:None
           ("codex-file-citation " ^ rep 16000 ":x{v=")
         = "codex-file-citation " ^ rep 16000 ":x{v="
      && S.citation_text ~cwd:None
           ("`" ^ citation
            ^ "`\n\n[report][file]\n\n[file]: " ^ citation
            ^ "\n\n" ^ citation)
         = citation
           ^ "\n\nreport (" ^ citation
           ^ ")\n\n/tmp/report.xlsx" );
    ( "multiple file citations render without interpreting encoded source",
      S.citation_text ~cwd:(Some "/tmp")
        "&#58;codex-file-citation{path=\"ignored.xlsx\"} :codex-file-citation{artifact_kind=\"workbook\" path=\"reports/final%20report.xlsx\" purpose=\"output\" sheet=\"Dashboard\" range=\"A1:D8\"} and ::codex-file-citation{path=\"/tmp/second.xlsx\"}"
      = ":codex-file-citation{path=\"ignored.xlsx\"} reports/final%20report.xlsx and second.xlsx"
      && S.citation_text ~cwd:None
           (String.concat " "
              (List.init 512 (fun _ ->
                   ":codex-file-citation{path=/tmp/report.xlsx}")))
         = String.concat " "
             (List.init 512 (fun _ -> "/tmp/report.xlsx")) );
    ( "file citations preserve adjacent entities and escaped punctuation",
      S.citation_text ~cwd:None
        "$\\alpha$:codex-file-citation{path=/tmp/$x$/report.md}$\\beta$"
      = "α/tmp/$x$/report.mdβ"
      && S.citation_text ~cwd:(Some "/tmp")
           "Préface &amp;:codex-file-citation{path=\"first&amp;.txt\"}&#x1F642;:codex-file-citation{path=\"second.txt\"}&lt;fin&gt;"
         = "Préface &first&amp;.txt🙂second.txt<fin>"
      && S.citation_text ~cwd:(Some "/tmp")
           "\\[:codex-file-citation{path=\"first.txt\"}\\]\\*:codex-file-citation{path=\"second.txt\"}\\!"
         = "[first.txt]*second.txt!" );
    ( "file citation after local link soft break starts a new line snapshot",
      S.citation_text ~cwd:(Some "/tmp")
        "[first](</tmp/first.txt>)\n:codex-file-citation{path=\"second.txt\"}"
      = "first (first.txt)\nsecond.txt" );
    ( "generic markdown keeps assistant directives literal",
      S.generic_text
        ":codex-file-citation{path=\"/tmp/report.xlsx\"}"
      = ":codex-file-citation{path=\"/tmp/report.xlsx\"}" );
    (* followups *)
    ( "followup labels render like ordinary markdown snapshot",
      let source =
        "Next actions:\n\n- :codex-followup[Add **revenue charts**]{prompt=\"Add a \\\"Q3\\\" chart with } labels\"}\n- :codex-followup[Format `Sheet1`]{prompt=\"Format the spreadsheet\"}\n\nOr :codex-followup[explain café totals]{prompt=\"Explain $x$ and *all* totals\"}.\n"
      in
      contains (S.followup_rendered_text source)
        "Add revenue charts"
      && contains (S.followup_rendered_text source)
           "Format Sheet1"
      && not (contains (S.followup_rendered_text source) "prompt")
      && S.last_top_level_block_start source "Or "
         = S.find_sub source "Or " 0 );
    ( "followups preserve literal and malformed source",
      let directive =
        ":codex-followup[Add charts]{prompt=\"Add charts\"}"
      in
      List.for_all
        (fun source -> S.followup_text source = source)
        [ "`" ^ directive ^ "`";
          "```text\n" ^ directive ^ "\n```";
          "\\" ^ directive;
          "<!-- " ^ directive ^ " -->";
          "[" ^ directive ^ "](https://example.com)";
          "[ref]: /first\n[ref]: /second '" ^ directive ^ "'";
          ":codex-followup[Add charts]{prompt=\"unfinished";
          ":codex-followup[Add charts";
          ":codex-followup[Add charts]{prompt=one prompt=two}" ] );
    ( "followups do not consume neighbors or nested directives",
      let source =
        "&amp; :codex-followup[**First**]{prompt=\"Use :codex-file-citation{path=\\\"/tmp/private\\\"}\"} :codex-followup[*Second*]{prompt=\"Then continue\"} &copy;\n"
      in
      S.followup_rendered_text source = "& First Second ©\n"
      && not (contains (S.followup_rendered_text source) "private") );
    ( "followup labels cannot introduce blocks",
      List.for_all
        (fun label ->
          S.followup_text
            ("Before :codex-followup[" ^ label
             ^ "]{prompt=action} after.")
          = "Before " ^ label ^ " after.")
        [ "# Heading"; "- List item"; "---"; "    Indented";
          "~~Old~~ new"; "Inspect `items[0]`";
          "Inspect ``items[`key`]``"; "Type a ` character";
          "Inspect [nested [labels]]" ] );
    ( "unmatched label backticks render and copy as literal text",
      S.followup_text
        ":codex-followup[Type a ` character]{prompt=action}\n"
      = "Type a ` character\n" );
    ( "malformed directives leave budget for followups",
      List.for_all
        (fun prefix ->
          S.followup_text
            (prefix ^ ":codex-followup[Open]{prompt=secret}")
          = prefix ^ "Open")
        [ ":x0[:x1["; ":codex-followup[` " ] );
    (* list spacing *)
    ( "list spacing is uniform per list and preserves item paragraphs",
      S.list_separators S.Uniform [ 1; 3; 1; 1 ]
      = [ true; true; true; true ]
      && S.list_separators S.Compact [ 1; 3; 1; 1 ]
         = [ false; false; false; false ]
      && S.list_separators S.Uniform [ 1; 1; 1 ]
         = [ false; false; false ] );
    ( "list spacing preserves links and source when removing separators",
      let source =
        "- [One](https://example.com/one)\n- [Two](https://example.com/two)\n- Three"
      in
      S.citation_text ~cwd:None source
      = "- One (https://example.com/one)\n- Two (https://example.com/two)\n- Three"
      && S.list_separators S.Compact [ 1; 1; 1 ]
         = S.list_separators S.Uniform [ 1; 1; 1 ] );
    (* local links *)
    ( "trailing separator trimming preserves local roots",
      List.map S.trim_trailing_separator
        [ "/"; "//"; "C:/"; "dir/"; "//server/share/";
          "C:/dir/" ]
      = [ "/"; "//"; "C:/"; "dir"; "//server/share"; "C:/dir" ]
      && S.sidebar_link "//server/share/" = None
      && List.for_all
           (fun p -> S.sidebar_link p = None)
           [ "./notes.md/#L1"; "./notes.md/:1";
             "./notes.md%2F#L1"; "file:///repo/notes.md/#L1" ]
      && List.for_all
           (fun p ->
             not (S.transcript_actionable p)
             && not (S.is_image_path p))
           [ "./report.html/"; "./photo.png/" ] );
    ( "sidebar keeps line and column for extensionless source links",
      (match S.sidebar_range "./logs/14:54:42-debug#L12C3" with
       | Some (path, Some loc) ->
           path = "./logs/14:54:42-debug"
           && loc.Codex_markdown_links_surface.location_start
                .Codex_markdown_links_surface.point_line
              = 12
           && loc.Codex_markdown_links_surface.location_start
                .Codex_markdown_links_surface.point_column
              = Some 3
       | _ -> false)
      && S.sidebar_link "Makefile" <> None
      && S.sidebar_link "build/Makefile" <> None
      && S.sidebar_link "https://example.org/Makefile#L12"
         = None );
    ( "file ranges parse both spellings and keep columns",
      List.for_all
        (fun path ->
          List.for_all
            (fun (suffix, cols) ->
              match S.sidebar_range (path ^ suffix) with
              | Some (p, Some loc) ->
                  p = path
                  && loc.Codex_markdown_links_surface
                       .location_start
                       .Codex_markdown_links_surface.point_line
                     = 42
                  && (match
                        loc.Codex_markdown_links_surface
                          .location_end
                      with
                      | Some e ->
                          e.Codex_markdown_links_surface
                            .point_line
                          = 44
                          && ( loc.Codex_markdown_links_surface
                                 .location_start
                                 .Codex_markdown_links_surface
                                 .point_column,
                               e.Codex_markdown_links_surface
                                 .point_column )
                             = cols
                      | None -> false)
              | _ -> false)
            [ (":42-44", (None, None));
              (":42–44", (None, None));
              ("#L42-L44", (None, None));
              (":42:5-44:10", (Some 5, Some 10));
              ("#L42C5-L44C10", (Some 5, Some 10)) ])
        [ "./src/search.ts"; "C:/repo/search.ts";
          "./src/C#/f.cs"; "./logs/14:54:42-debug.txt" ]
      && S.sidebar_range "file:///repo/search.ts#L42-L44"
         = S.sidebar_range "/repo/search.ts:42-44"
      && S.sidebar_link "a.ts:42-42" <> None );
    ( "file ranges reject malformed reversed and overflowing coordinates",
      List.for_all
        (fun suffix ->
          S.sidebar_link ("./src/search.ts" ^ suffix) = None)
        [ ":42-"; ":42-44-48"; ":42-bad"; ":42-44:bad";
          "#L42-L"; "#L42-L44:2"; ":44-42"; "#L44-L42";
          ":0-2"; ":42:8-42:3";
          ":42-9999999999999999999999999999999999999";
          "#L42-L0" ]
      && (match S.sidebar_link "./literal%3A42-" with
          | Some link ->
              link.Codex_markdown_render_writer.link_path
              = "./literal:42-"
          | None -> false) );
    ( "file ranges inventory skips code and link labels",
      S.file_links_inventory
        "src/search.ts:42-44 (src/other.ts#L5-L7). [src/label.ts:1-2](./src/dest.ts#L8-L9)\n\n`src/inline.ts:1-2`\n\n```\nsrc/code.ts:1-2\n```\n\nsrc/_layout.tsx:1-2 src/[id]/route.ts#L1-L2 https://example.org/[id]/route.ts#L2-L3\n\nsrc/__tests__/util.ts:42-44 https://example.org/__tests__/util.ts:42-44 **src/range.ts:1-2**\n\nSee (src/app/(auth)/page.tsx:2-3). See (((group)/page.tsx:2-3)). [log](./logs/14:54:42-debug#L3)\n\n(group)/page.tsx:2-3 [id]/route.ts#L2-L3 \\_\\_init\\_\\_.py:1-2 !https://example.org/src/search.ts#L42-L44"
      = [ "src/search.ts:42-44"; "src/other.ts#L5-L7";
          "./src/dest.ts#L8-L9"; "src/_layout.tsx:1-2";
          "src/[id]/route.ts#L1-L2"; "src/range.ts:1-2";
          "src/app/(auth)/page.tsx:2-3";
          "(group)/page.tsx:2-3";
          "./logs/14:54:42-debug#L3";
          "(group)/page.tsx:2-3"; "[id]/route.ts#L2-L3";
          "__init__.py:1-2" ] );
    (* math display *)
    ( "unicode math snapshot",
      let rendered =
        S.display_math_text
          "The spectrum is $\\lambda_1 \\leq \\lambda_2$ on $\\mathbb{R}^n$.\n\n$$\nx=\\frac{-b\\pm\\sqrt{b^2-4ac}}{2a}\n$$\n\nInline \\(\\alpha^2 + \\beta_{10}\\), root $\\sqrt{x^2+y^2}$.\n\nCode: `$\\alpha$`; money: $5.00 and $10.00; shell: $HOME."
      in
      contains rendered "λ" && contains rendered "ℝ"
      && contains rendered "α²" && contains rendered "$HOME"
      && contains rendered "$5.00" );
    ( "issue 48403 renders zero and multiline display",
      contains
        (S.display_math_text
           "Inline math: $0$; inline operator: $\\bigwedge_{j=0}^{n}$\n\n$$\nF_{n}(s)\\land\n\\bigwedge_{j=0}^{n}\n\\Rightarrow R.\n$$")
        "⋀" );
    ( "unicode math schrodinger equation snapshot",
      let rendered =
        S.display_math_text
          "\\[\ni\\hbar \\frac{\\partial}{\\partial t}\\Psi(\\mathbf r,t)\n=\n\\hat H\\Psi(\\mathbf r,t)\n\\]"
      in
      contains rendered "ħ" && contains rendered "Ψ"
      && not (contains rendered "\\frac") );
    ( "unicode math optimization model",
      let rendered =
        S.display_math_text
          "Let \\(X_{gpt}=x_{gpt}\\).\n\n\\[\n\\boxed{\\begin{aligned}\\underset{z\\ge0}{\\operatorname{minimize}}\\quad &\\sum_{g,t}w u_{gt}\\\\ &x\\le S\\end{aligned}}\n\\]\n\nAfter the model: \\(\\alpha^2\\)."
      in
      not (contains rendered "\\")
      && contains rendered "After the model: α²." );
    ( "unicode math display limits",
      S.math_render S.Display "\\sum_i^N x_i"
      = S.math_render S.Display "\\sum^N_i x_i"
      && List.for_all
           (fun s -> S.math_render S.Display s = None)
           [ "\\sum_i_j"; "\\sum^i^j"; "\\sum_"; "\\sum^_i" ]
      && S.math_render S.Display
           ("\\begin{aligned}"
            ^ rep 9 "\\sum_i x_i\\\\"
            ^ "\\end{aligned}")
         = None );
    ( "unicode math underbrace",
      List.for_all
        (fun s -> S.math_render S.Display s = None)
        [ "\\underbrace{x+y}"; "\\underbrace{x+y}_C";
          "\\underbrace{}_{C}"; "\\underbrace{x}_{}";
          "\\underbrace{\\frac{x}{y}}_{C}";
          "\\underbrace{x}_{\\frac{a}{b}}";
          "\\underbrace{\\underbrace{x}_{a}}_{b}" ]
      && S.math_render S.Inline "\\underbrace{x}_{C}" = None
      && S.math_render S.Display "\\underbrace{x}_{C}" <> None );
    ( "unicode math grouped scripts and annotations",
      let rendered =
        S.display_math_text
          "Indices: \\(x_{gpt} + w_{\\pi_{gt}} + x^{q+1}\\). Sets: \\(\\mathcal Q_t\\). Annotations: \\(\\underset{i\\in I}{\\min} x_i\\), \\(\\overset{\\text{def}}{=}\\)."
      in
      contains rendered "min" && not (contains rendered "\\") );
    ( "integral limits and parenthesized matrices",
      S.math_render S.Display
        "\\int_{0}^{\\infty} e^{-x}\\,dx = 1"
      <> None
      && S.math_render S.Display
           "A=\\begin{pmatrix}1&2\\\\3&4\\end{pmatrix}"
         <> None
      && S.math_render S.Display
           "\\begin{pmatrix}1&2\\\\3\\end{pmatrix}"
         = None );
    ( "unicode math aligned fraction and narrow fallback",
      S.math_render S.Display
        "\\begin{aligned}\\frac{x}{z}&=\\frac{1}{2} &&\\text{first}\\\\y_{gpt}&=3 &&\\text{second}\\\\\\end{aligned}"
      <> None );
    ( "unicode math aligned preserves fraction geometry",
      S.math_render S.Display
        "\\begin{aligned}\\frac{x}{y}+\\frac{1}{123456789}&=0\\\\\\frac{123456789}{1}+\\frac{y}{x}&=1\\end{aligned}"
      <> None );
    ( "unicode math structured bounds and invalid input",
      List.for_all
        (fun s -> S.math_render S.Display s = None)
        [ "\\begin{aligned}x&=1";
          "\\begin{aligned}x&=1\\end{matrix}";
          "\\begin{aligned}[b]x&=1\\end{aligned}";
          "\\begin{aligned}x&={a&b}\\end{aligned}";
          "\\begin{aligned}x&=1\\\\[bad]y&=2\\end{aligned}";
          "\\begin{aligned}x&=1\\\\[NaNmm]y&=2\\end{aligned}";
          "\\begin{pmatrix}1&2\\\\3\\end{pmatrix}";
          "\\begin{pmatrix}1&2\\end{aligned}";
          "\\underset{x}"; "\\substack{x&y}";
          "\\begin{aligned}" ^ rep 17 "x&=1\\\\\\\\"
          ^ "\\end{aligned}";
          "\\boxed{" ^ rep 254 "x" ^ "}";
          rep 40 "\\boxed{" ^ "x" ^ rep 40 "}";
          "\\substack{" ^ rep 17 "x\\\\\\\\" ^ "}" ]
      && S.math_render S.Display
           ("\\begin{aligned}" ^ rep 16 "x&=1\\\\\\\\"
            ^ "\\end{aligned}")
         <> None );
    ( "unicode math narrow layout stays meaningful",
      contains
        (S.display_math_text
           "$$\\frac{a+b}{c+d}$$\n\nWords $\\alpha^2$ more words.")
        "α²" );
    ( "unicode math pending display tracks original offset",
      S.pending_display_start "Prose\n\n$$\nx^2\n\n" = Some 7
      && S.pending_display_start "```\n$$\n" = None
      && S.pending_display_start "echo $$\n" = None
      && S.pending_display_start
           "- [ref]: /first\n- [ref]: /second 'example\n  $$\n  end'"
         = None
      && S.pending_display_start "- [ref]: /first\n\\["
         <> None );
    ( "unicode math nested fractions and oversized pending stay source",
      S.math_render S.Display "\\frac{\\frac{a}{b}}{c}" = None
      && S.math_render S.Display "\\frac{a}{\\frac{b}{c}}"
         = None
      && S.pending_display_start ("$$\n" ^ rep 5000 "x")
         = None );
    ( "unicode math oversized display stays literal",
      let source = "$$\n" ^ rep 600 "# x\n- y\n" ^ "$$" in
      S.display_math_text source = String.trim source );
    ( "unicode math pending source and pid boundaries",
      S.display_math_text "$$\nx^2\n\n+y^2\n$$" = "x² +y²"
      && S.display_math_text
           "$$\nx\n$$ trailing\n$$\n\nAfter $\\alpha$."
         = "$$\nx\n$$ trailing\n$$\n\nAfter $\\alpha$."
      && S.display_math_text "$$\n# x\n" = "$$\n# x"
      && contains
           (S.display_math_text
              "echo $$\n\n$$\nx^2\n$$\n\nAfter $\\alpha$.")
           "After α." );
    (* math inline *)
    ( "unicode math inline snapshot",
      let rendered =
        S.citation_text ~cwd:None
          "Inline $\\alpha^2 + \\beta_{10}$ on $\\mathbb{R}^n$. Root $\\sqrt{x^2+y^2}$. Percent: $3.8\\%$. Code: `$\\alpha$`; money: $5 and $10; shell: $HOME."
      in
      contains rendered "α²" && contains rendered "ℝ"
      && contains rendered "$HOME" && contains rendered "$5" );
    ( "unicode math inline narrow snapshot",
      contains
        (S.citation_text ~cwd:None
           "Words $\\alpha^2 + \\beta_1$ more words and $\\sqrt{x}$.")
        "√x" );
    ( "unicode math accents and symbols snapshot",
      let rendered =
        S.citation_text ~cwd:None
          "Operators: $\\hat H^2 + \\hbar^2$, $\\ell$, $A\\dagger$. Accents: $\\bar{x}_1$, $\\tilde{x}^2$, $\\vec{v}_i$. Relations: $a\\propto b\\sim c$. Sets: $A\\supseteq B$. Logic: $\\neg P\\land Q$. Integrals: $\\iint f$."
      in
      contains rendered "ħ" && contains rendered "ℓ"
      && not (contains rendered "\\hat") );
    ( "unicode math named delimiters snapshot",
      let rendered =
        S.citation_text ~cwd:None
          "Inner product: $\\left\\langle\\hat H\\right\\rangle$. Rounding: $\\lfloor x\\rfloor + \\left\\lceil y\\right\\rceil$. Sets: $\\left\\{x\\right\\}$."
      in
      contains rendered "⟨" && contains rendered "⌊"
      && contains rendered "{x}" );
    ( "unicode math accents reject ambiguous arguments",
      List.for_all
        (fun s ->
          S.math_render S.Inline s = None
          && S.math_render S.Display s = None
          && S.citation_text ~cwd:None ("\\(" ^ s ^ "\\)")
             = "\\(" ^ s ^ "\\)")
        [ "\\hat{xy}"; "\\bar{x+y}"; "\\tilde{x^2}";
          "\\vec{\\frac{x}{y}}"; "\\dot{}"; "\\ddot{ }";
          "\\hat" ] );
    ( "unicode math preserves markdown contexts",
      List.for_all
        (fun (source, expected) ->
          S.citation_text ~cwd:None source = expected)
        [ ("**$\\alpha_1$** &amp; \\$5.00 and $\\beta^2$",
           "α₁ & $5.00 and β²");
          ( "`$\\alpha$` $HOME ${HOME} $(echo x) $5 and $10",
            "$\\alpha$ $HOME ${HOME} $(echo x) $5 and $10" );
          ( "[x](https://example.com/$HOME) and $\\alpha$",
            "x (https://example.com/$HOME) and α" );
          ("\\(\\alpha^2\\)", "α²");
          ("$USD$+$\\alpha$", "$USD$+α");
          ("Costs $5; $\\alpha$ and $x^2$.",
           "Costs $5; α and x².");
          ("$HOME then $\\alpha$", "$HOME then α");
          ( "Run echo $$ to print PID. Then $\\alpha$",
            "Run echo $$ to print PID. Then α" ) ] );
    ( "unicode math bounds and unsupported input",
      List.for_all
        (fun s ->
          S.math_render S.Inline s = None
          && S.citation_text ~cwd:None ("\\(" ^ s ^ "\\)")
             = "\\(" ^ s ^ "\\)")
        [ "\\unknown{x}"; "\\frac{a}"; "{x"; "x}"; "^2";
          "x^2^3"; "{a+b}^2"; "{x^2}^3"; "\\frac{a}{b}^2";
          "\\sqrt[3]{x}"; "\\sqrt [3]{x}"; "\\left x";
          "\\left\\alpha x\\right\\rangle"; "\\text{\\alpha}";
          "\\begin{matrix}a&b\\end{matrix}" ]
      && S.math_render S.Inline (rep 40 "{" ^ "x" ^ rep 40 "}")
         = None
      && S.math_render S.Inline (rep 300 "x") = None
      && S.math_render S.Inline (rep 100 "\\sqrt" ^ "x")
         = None );
    ( "unicode math oversized display does not hide following inline math",
      List.for_all
        (fun (open_, close) ->
          let source =
            open_ ^ "\n" ^ rep 5000 "x" ^ "\n" ^ close
            ^ "\n\nAfter $\\alpha$.\n"
          in
          S.ends_with ~suffix:"After α."
            (String.trim (S.display_math_text source))
          || contains (S.display_math_text source) "After")
        [ ("$$", "$$"); ("\\[", "\\]") ] );
    (* mermaid *)
    ( "mermaid fences use native renderer for every family",
      List.for_all
        (fun source ->
          S.mermaid_decision ~enabled:true ~width:100
            ("```mermaid title=example\n" ^ source ^ "\n```\n")
          = S.Mermaid_native)
        [ "%% heading\nflowchart TD; A --> B";
          "graph LR; A --> B";
          "sequenceDiagram; A->>B: request; B-->>A: response";
          "stateDiagram-v2; [*] --> Active; Active --> [*]";
          "stateDiagram; [*] --> Active; Active --> [*]";
          "classDiagram; Order \"1\" *-- \"many\" Item : contains";
          "erDiagram; CUSTOMER ||--o{ ORDER : places" ] );
    ( "mermaid nested fences and unicode",
      S.mermaid_family
        "> ~~~~mermaid\n> flowchart TD\n>     A[请求] --> B[Réponse]\n> ~~~~~"
      = None
      || S.mermaid_decision ~enabled:true ~width:60
           "```mermaid\nflowchart TD\nA[请求] --> B[Réponse]\n```"
         = S.Mermaid_native );
    ( "mermaid quoted labels and ampersands",
      S.starts_with ~prefix:"┌"
        (S.mermaid_render_text ~enabled:true ~width:100
           "```mermaid\nflowchart LR\n    A[\"Your saved order\"] -->|\"Review<br/>order\"| B[\"Review & confirm\"] --> C[\"DoorDash checkout\"]\n```") );
    ( "mermaid entities keep source",
      S.mermaid_decision ~enabled:true ~width:100
        "```mermaid\nsequenceDiagram\nA->>B: &amp;\n```"
      = S.Mermaid_fallback_notice );
    ( "mermaid stadium flowchart",
      S.starts_with ~prefix:"╭"
        (S.mermaid_render_text ~enabled:true ~width:100
           "```mermaid\nflowchart TD\n    A([What should I work on?]) --> B{Anything urgent?}\n```")
      && S.mermaid_decision ~enabled:true ~width:40
           "```mermaid\nflowchart TD\n    A([What should I work on?]) --> B{Anything urgent?}\n```"
         = S.Mermaid_fallback_notice );
    ( "mermaid unclosed blocks keep source without notice",
      List.for_all
        (fun source ->
          S.mermaid_decision ~enabled:true ~width:80 source
          = S.Mermaid_source_only)
        [ "```mermaid\nflowchart LR\nA --> B\n";
          "```mermaid\nflowchart TD\nA[unfinished\n";
          "````mermaid\nflowchart LR\nA --> B\n```\n";
          "> ```mermaid\n> flowchart LR\n> A --> B\n" ] );
    ( "mermaid fallback notices preserve source",
      List.for_all
        (fun (source, width) ->
          S.mermaid_decision ~enabled:true ~width source
          = S.Mermaid_fallback_notice
          && contains
               (S.mermaid_render_text ~enabled:true ~width
                  source)
               (String.trim source))
        [ ("```mermaid\nflowchart LR\nA[unfinished\n```", 80);
          ("```mermaid\npie\n\"Cats\": 2\n```", 80);
          ( "```mermaid\nflowchart TD\nP --> Q\nA[(Database)]\n```",
            80 );
          ( "```mermaid\nflowchart LR\nA[Request] --> B[Reply]\n```",
            8 );
          ( "```mermaid\nflowchart TD\nA[This label exceeds the forty column limit]\n```",
            80 ) ] );
    ( "mermaid fallback notices follow nested indentation",
      S.mermaid_decision ~enabled:true ~width:40
        "```mermaid\npie\n\"Cats\": 2\n```"
      = S.Mermaid_fallback_notice );
    ( "mermaid styles follow the supplied theme",
      S.mermaid_decision ~enabled:true ~width:40
        "flowchart LR; A[请求] --> B[Reply]"
      = S.Mermaid_native );
    (* preferences *)
    ( "sandbox links are documents only in the cloud reader",
      S.sandbox_document_destination S.Links_disabled
        "sandbox:/workspace/stack/shortcut-review.md"
      = None
      && S.sandbox_document_destination S.Links_local
           "sandbox:/workspace/stack/shortcut-review.md"
         = None
      && S.sandbox_document_destination S.Links_cloud
           "sandbox:/workspace/stack/shortcut-review.md"
         = Some "/workspace/stack/shortcut-review.md"
      && List.for_all
           (fun dest ->
             S.sandbox_document_destination S.Links_cloud dest
             = None)
           [ "sandbox:relative"; "sandbox://host/file";
             "sandbox:/%2Fhost/file";
             "sandbox:/workspace/a%5Cb.md";
             "sandbox:/file?query"; "sandbox:/x%00" ] );
    ( "disabled renderers preserve source independently",
      let samples =
        [ (`Mermaid, "```mermaid\nflowchart LR\nA[Request] --> B[Reply]\n```\n");
          (`Math, "Inline $\\alpha_1$ and \\(x^{2}\\).");
          (`Tables, "| **Name** | Value |\n|---|---|");
          (`Lists, "- [ ] Pending\n- [x] Done\n- Ordinary\n") ]
      in
      List.for_all
        (fun (kind, source) ->
          let prefs =
            match kind with
            | `Mermaid ->
                { S.default_prefs with mermaid = false }
            | `Math -> { S.default_prefs with math = false }
            | `Tables ->
                { S.default_prefs with tables = false }
            | `Lists -> { S.default_prefs with lists = false }
          in
          S.preference_render prefs kind source
          = String.trim source
          && List.for_all
               (fun (other, other_source) ->
                 other = kind
                 || S.preference_render prefs other other_source
                    = S.preference_render S.default_prefs other
                        other_source)
               samples)
        samples );
    ( "disabled mermaid keeps unsupported source without notice",
      S.preference_render
        { S.default_prefs with mermaid = false }
        `Mermaid "```mermaid\npie\n\"Cats\": 2\n```\n"
      = "```mermaid\npie\n\"Cats\": 2\n```"
      && S.mermaid_decision ~enabled:false ~width:100
           "```mermaid\npie\n```"
         = S.Mermaid_source_only );
    ( "disabled tables keep markdown fences and cell markup",
      List.for_all
        (fun fence ->
          let closer = String.sub fence 0 3 in
          let source =
            fence
            ^ "\n| A | B |\n|---|---|\n| **a** | $x^2$ |\n"
            ^ closer ^ "\n"
          in
          S.preference_render
            { S.default_prefs with tables = false }
            `Tables source
          = String.trim source)
        [ "```md"; "```markdown"; "~~~markdown";
          "```MARKDOWN title=example" ] );
    (* task list *)
    ( "lists preserve layout",
      S.task_marker "- [ ] Unchecked" = Some (false, "Unchecked")
      && S.task_marker "- [x] Checked" = Some (true, "Checked")
      && S.task_marker "- [X] Uppercase"
         = Some (true, "Uppercase")
      && S.task_marker "- Ordinary" = None
      && S.task_marker "-     [x] code, not a task" = None
      && S.task_marker "- \\[x] Escaped" = None
      && S.task_render_lines "- [ ] Unchecked\n- [x] Checked"
         = [ "☐ Unchecked"; "☑ Checked" ] );
    ( "recovered tasks keep copy prefixes and streaming boundary",
      let source = "- [ ] \n  - [X] \n  - [x] done\n\nAfter" in
      S.task_copy_prefixes source
      = [ "- [x] "; "  - [x] "; "  - [x] " ]
      && S.last_top_level_block_start source "After"
         = S.find_sub source "After" 0 );
    (* web links *)
    ( "bare urls are styled without coloring surrounding prose",
      S.bare_link_spans
        "界 (https://example.com/a); https://example.com/b! **https://example.com/c**"
      |> List.filter snd
      |> List.map fst
      = [ "https://example.com/a"; "https://example.com/b";
          "https://example.com/c" ] );
    ( "bare link styling preserves tabs and unicode",
      S.bare_link_spans
        "界\t(https://example.com). src/a.ts:2-3"
      |> List.filter snd
      |> List.map fst
      = [ "https://example.com"; "src/a.ts:2-3" ] );
    ( "bare urls keep link style when wrapped in tables",
      S.bare_link_spans "| https://example.com/docs |"
      |> List.filter snd
      |> List.map fst
      = [ "https://example.com/docs" ] );
    ( "supporting terminals render only the styled label and keep its target",
      List.for_all
        (fun terminal ->
          let display =
            S.web_link_display ~terminal ~multiplexer:None
              ~term:None
          in
          display = S.Label_only
          && List.for_all
               (fun (markdown_label, label) ->
                 S.link_presentation display
                   ~label:markdown_label
                   "https://example.com"
                 = ( label,
                     Some
                       (0, String.length label,
                        "https://example.com") ))
               [ ("label", "label"); ("`label`", "label");
                 ("**label**", "label"); ("*label*", "label");
                 ("<b>", "<b>");
                 ( "https://example.com",
                   "https://example.com" ) ])
        S.supporting_terminals );
    ( "unknown terminals and multiplexers keep visible destinations",
      List.for_all
        (fun (terminal, multiplexer, term) ->
          S.web_link_display ~terminal ~multiplexer ~term
          = S.With_destination)
        [ ("Unknown", None, None);
          ("AppleTerminal", None, None); ("Dumb", None, None);
          ("Orca", Some "tmux", None);
          ("Ghostty", Some "zellij", None);
          ("Ghostty", None, Some "screen-256color");
          ("Ghostty", None, Some "tmux-256color");
          ("Ghostty", None, Some "dumb") ] );
    ( "label only policy keeps non web links and literal urls unchanged",
      not
        (S.hide_destination S.Label_only ~label:"file"
           "./src/main.rs")
      && not
           (S.hide_destination S.Label_only ~label:"mail"
              "mailto:a@example.com")
      && S.hide_destination S.Label_only ~label:"label"
           "https://example.com" );
    ( "empty web link labels keep a visible destination",
      List.for_all
        (fun label ->
          not
            (S.hide_destination S.Label_only ~label
               "https://example.com"))
        [ ""; " "; "\xe2\x80\x8d" ] );
    ( "empty reader local links keep a visible destination",
      List.for_all
        (fun dest ->
          fst
            (S.link_presentation S.With_destination ~label:""
               dest)
          |> fun text -> contains text "empty.md")
        [ "empty.md"; "./empty.md"; "src/empty.md#L42" ] );
    ( "label only web links keep targets after prose and table wrapping",
      List.for_all
        (fun (label, dest) ->
          let text, target =
            S.link_presentation S.Label_only ~label dest
          in
          not (contains text "https://")
          && target = Some (0, String.length label, dest))
        [ ("plain label", "https://example.com/plain");
          ("code label", "https://example.com/code");
          ("<b>", "https://example.com/html") ] );
    ( "streaming and full render agree with label only links",
      let markdown =
        "See [**label**](https://example.com) and src/f.ts:42-44."
      in
      S.citation_text ~cwd:None markdown
      = "See label (https://example.com) and src/f.ts:42-44."
      && S.link_presentation S.Label_only ~label:"label"
           "https://example.com"
         = ( "label",
             Some (0, 5, "https://example.com") ) );
    ( "label only and fallback presentations snapshot",
      fst
        (S.link_presentation
           (S.web_link_display ~terminal:"Orca"
              ~multiplexer:None ~term:None)
           ~label:"plain" "https://example.com")
      = "plain"
      && fst
           (S.link_presentation
              (S.web_link_display ~terminal:"Unknown"
                 ~multiplexer:None ~term:None)
              ~label:"plain" "https://example.com")
         = "plain (https://example.com)" );
    (* markdown copy *)
    ( "escaping tracks block prefixes without rescanning them",
      List.for_all
        (fun (text, expected) -> S.copy_escape text = expected)
        [ ("  - item", "  \\- item");
          ("  123.)", "  123\\.)");
          ("12\xe2\x80\x83.", "12\xe2\x80\x83\\.");
          ("12 3.", "12 3.");
          ("\xe2\x80\x8312\t)", "\xe2\x80\x8312\t\\)");
          ("12.34)", "12\\.34)");
          ("word - text", "word - text");
          ("\xe2\x80\x83+", "\xe2\x80\x83\\+") ]
      && S.copy_escape (rep 20000 "1" ^ rep 20000 ".")
         = rep 20000 "1" ^ "\\" ^ rep 20000 "." );
    ( "deeply nested lazy continuations keep bounded relative copy prefixes",
      let count, continuation, item_prefix, first, rest =
        S.copy_prefixes ~depth:256 ~continuations:256
      in
      count = 257
      && continuation = rep S.max_copy_depth "  "
      && item_prefix = rep (S.max_copy_depth - 1) "  " ^ "- "
      && first = item_prefix && rest = continuation );
    ( "code display padding does not displace a retained container",
      S.code_copy_prefix ~depth:(S.max_copy_depth + 1)
      = rep S.max_copy_depth "  " );
    ( "link runs share destinations and bound nested formatting",
      let label =
        "**prefix** " ^ rep 128 "*a " ^ "middle"
        ^ rep 128 " b*"
      in
      let runs, depth, links, shared =
        S.link_run_summary ~label
          ~destination:("https://example.com/" ^ rep 4096 "a")
      in
      runs > 1 && depth <= 5 && links > 1 && shared
      && (let _, _, local_links, _ =
            S.link_run_summary ~label
              ~destination:("/repo/" ^ rep 4096 "a")
          in
          local_links = 0) );
    ( "table layouts preserve cell fragments",
      S.table_cell_fragments
        "| **alpha head** | B |\n|---|---|\n| **one two three four** | `value` |\n|  | last |"
      = [ ((0, 0), "**alpha head**"); ((0, 1), "B");
          ((1, 0), "**one two three four**");
          ((1, 1), "`value`"); ((2, 0), ""); ((2, 1), "last") ]
      && S.table_cell_fragments
           "| **alpha head** | `a\\|b` |\n|---|---|"
         = [ ((0, 0), "**alpha head**"); ((0, 1), "`a|b`") ] );
    (* renderable flex *)
    ( "flex redistributes space unused by short children",
      S.flex_allocate ~height:10 [ (1, 20); (1, 2) ]
      = [ 8; 2 ] );
    ( "flex reserves non flex space before flexible children",
      S.flex_allocate ~height:10 [ (1, 20); (0, 2); (1, 20) ]
      = [ 4; 2; 4 ] );
    ( "flex caches child height across frame passes",
      S.flex_height_calls [ 80; 80; 80; 100 ] = 2 );
    (* highlight streaming *)
    ( "appended lines preserve multiline syntax state",
      S.highlight_append_allowed
        ~initial:"fn main() {\n    /* comment\n"
        ~appended:"       continues */\n    println!(\"x\");\n}\n"
        ~theme_same:true
      && S.highlight_append_lines
           ~initial:"fn main() {\n"
           ~appended:"    println!(\"x\");\n}\n"
           ~theme_same:true
         = Some [ "    println!(\"x\");"; "}" ] );
    ( "empty and unknown language fences append",
      S.highlight_append_lines ~initial:""
        ~appended:"fn main() {}\n\n" ~theme_same:true
      = Some [ "fn main() {}"; "" ] );
    ( "incomplete lines and theme changes discard state",
      not
        (S.highlight_append_allowed
           ~initial:"fn first() {}\n"
           ~appended:"fn partial()" ~theme_same:true)
      && not
           (S.highlight_append_allowed
              ~initial:"fn first() {}\n"
              ~appended:"fn second() {}\n" ~theme_same:false) );
    ( "crossing each highlighting limit requires a canonical render",
      List.for_all
        (fun (initial, appended) ->
          S.highlight_within_limits initial
          && not
               (S.highlight_append_allowed ~initial ~appended
                  ~theme_same:true)
          && not (S.highlight_within_limits (initial ^ appended)))
        [ ("", rep (S.max_highlight_line_bytes + 1) "x" ^ "\n");
          (rep S.max_highlight_lines "x\n", "x\n");
          ( rep (S.max_highlight_bytes / 1024)
              (rep 1023 "x" ^ "\n"),
            "x\n" ) ] ) ]
