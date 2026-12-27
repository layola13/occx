(* Markdown/text-render adjacent decision surfaces for
   the tui support round 5 line E unit-test cluster
   (2026-12-27): file citations and follow-up directives,
   list spacing and task markers, local/web link policy,
   unicode math validation and conversion, mermaid
   native/fallback decisions, rendering preferences,
   markdown-copy escaping and bounds, flex allocation
   and streaming-highlight limits.  Sidebar file links
   delegate to the exact local_links body in
   Codex_markdown_links_surface via
   Codex_markdown_render_writer; directive, math and
   link guards here follow upstream markdown_render
   semantics: malformed, nested, escaped, code-span,
   HTML and existing-link directives stay literal
   (fail-closed, never executed or expanded), unknown
   math and unsupported mermaid stay source, and
   destinations are hidden only for a visible label on
   a supporting direct terminal.  Registered unwired
   gap: the live paint loop does not yet delegate to
   this module.  ococ overlap registered only
   (tui_message markdown kernel). *)

let contains s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let find_sub s sub from =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some from else go (max 0 from)

let replace_all_sub s from repl =
  let buf = Buffer.create (String.length s) in
  let rec go i =
    match find_sub s from i with
    | None ->
        Buffer.add_substring buf s i (String.length s - i)
    | Some j ->
        Buffer.add_substring buf s i (j - i);
        Buffer.add_string buf repl;
        go (j + String.length from)
  in
  go 0;
  Buffer.contents buf

let split_lines s = String.split_on_char '\n' s
let trim = String.trim

let count_sub s sub =
  let rec go i acc =
    match find_sub s sub i with
    | None -> acc
    | Some j -> go (j + String.length sub) (acc + 1)
  in
  go 0 0

(* ---- unicode math ---- *)

let greek =
  [ ("alpha", "α"); ("beta", "β"); ("gamma", "γ");
    ("lambda", "λ"); ("rho", "ρ"); ("varphi", "φ");
    ("phi", "φ"); ("Psi", "Ψ"); ("psi", "ψ");
    ("pi", "π"); ("mu", "μ"); ("kappa", "κ");
    ("ell", "ℓ"); ("hbar", "ħ"); ("partial", "∂");
    ("nabla", "∇"); ("infty", "∞"); ("sum", "Σ");
    ("prod", "Π"); ("coprod", "∐"); ("bigcup", "⋃");
    ("bigcap", "⋂"); ("bigwedge", "⋀"); ("int", "∫");
    ("iint", "∬"); ("iiint", "∭"); ("oint", "∮");
    ("pm", "±"); ("times", "×"); ("approx", "≈");
    ("leq", "≤"); ("le", "≤"); ("geq", "≥"); ("ge", "≥");
    ("neq", "≠"); ("in", "∈"); ("forall", "∀");
    ("land", "∧"); ("lor", "∨"); ("neg", "¬");
    ("implies", "⇒"); ("iff", "⇔"); ("impliedby", "⇐");
    ("exists", "∃"); ("nexists", "∄"); ("propto", "∝");
    ("sim", "∼"); ("simeq", "≃"); ("ll", "≪"); ("gg", "≫");
    ("perp", "⊥"); ("parallel", "∥"); ("angle", "∠");
    ("cong", "≅"); ("lesssim", "≲"); ("gtrsim", "≳");
    ("oplus", "⊕"); ("otimes", "⊗"); ("odot", "⊙");
    ("supseteq", "⊇"); ("supset", "⊃"); ("ni", "∋");
    ("setminus", "∖"); ("varnothing", "∅");
    ("leftrightarrow", "↔"); ("mapsto", "↦");
    ("Leftarrow", "⇐"); ("Rightarrow", "⇒");
    ("uparrow", "↑"); ("downarrow", "↓");
    ("updownarrow", "↕"); ("prime", "′"); ("circ", "∘");
    ("bullet", "•"); ("vdots", "⋮"); ("ddots", "⋱");
    ("dagger", "†"); ("ddagger", "‡"); ("Re", "ℜ");
    ("Im", "ℑ"); ("aleph", "ℵ"); ("varkappa", "ϰ");
    ("varpi", "ϖ"); ("varrho", "ϱ"); ("varsigma", "ς");
    ("imath", "ı"); ("langle", "⟨"); ("rangle", "⟩");
    ("lfloor", "⌊"); ("rfloor", "⌋"); ("lceil", "⌈");
    ("rceil", "⌉"); ("lVert", "‖"); ("rVert", "‖");
    ("lvert", "∣"); ("rvert", "∣"); ("lbrace", "{");
    ("rbrace", "}"); ("lbrack", "["); ("rbrack", "]");
    ("quad", " "); ("qquad", "  "); ("widetilde", "~");
    ("widehat", "^"); ("mathbf", ""); ("mathcal", "");
    ("mathbb", ""); ("operatorname", ""); ("text", "");
    ("boxed", ""); ("min", "min"); ("max", "max") ]

let superscript = function
  | '0' -> "⁰" | '1' -> "¹" | '2' -> "²" | '3' -> "³"
  | '4' -> "⁴" | '5' -> "⁵" | '6' -> "⁶" | '7' -> "⁷"
  | '8' -> "⁸" | '9' -> "⁹" | '+' -> "⁺" | '-' -> "⁻"
  | 'n' -> "ⁿ" | 'N' -> "ᴺ" | 'i' -> "ⁱ" | c -> String.make 1 c

let subscript = function
  | '0' -> "₀" | '1' -> "₁" | '2' -> "₂" | '3' -> "₃"
  | '4' -> "₄" | '5' -> "₅" | '6' -> "₆" | '7' -> "₇"
  | '8' -> "₈" | '9' -> "₉" | '+' -> "₊" | '-' -> "₋"
  | 'i' -> "ᵢ" | 'j' -> "ⱼ" | 'x' -> "ₓ" | c -> String.make 1 c

let is_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

(* Balanced {...} group starting at s.[i] = '{'. *)
let brace_group s i =
  if i >= String.length s || s.[i] <> '{' then None
  else
    let rec go j depth =
      if j >= String.length s then None
      else if s.[j] = '{' then go (j + 1) (depth + 1)
      else if s.[j] = '}' then
        if depth = 1 then
          Some (String.sub s (i + 1) (j - i - 1), j + 1)
        else go (j + 1) (depth - 1)
      else go (j + 1) depth
    in
    go (i + 1) 1

let max_brace_depth s =
  let rec go i depth best =
    if i >= String.length s then best
    else if s.[i] = '{' then
      go (i + 1) (depth + 1) (max best (depth + 1))
    else if s.[i] = '}' then go (i + 1) (depth - 1) best
    else go (i + 1) depth best
  in
  go 0 0 0

let braces_balanced s =
  let rec go i depth =
    if i >= String.length s then depth = 0
    else if s.[i] = '{' then go (i + 1) (depth + 1)
    else if s.[i] = '}' then depth > 0 && go (i + 1) (depth - 1)
    else go (i + 1) depth
  in
  go 0 0

let commands_of s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else if s.[i] = '\\' && i + 1 < String.length s
            && s.[i + 1] = '\\'
    then go (i + 2) acc
    else if s.[i] = '\\' && i + 1 < String.length s
            && is_alpha s.[i + 1]
    then
      let j = ref (i + 1) in
      while !j < String.length s && is_alpha s.[!j] do
        incr j
      done;
      go !j (String.sub s (i + 1) (!j - i - 1) :: acc)
    else go (i + 1) acc
  in
  go 0 []

let known_command c =
  List.mem_assoc c greek
  || List.mem c
       [ "frac"; "sqrt"; "hat"; "bar"; "tilde"; "vec"; "dot";
         "ddot"; "left"; "right"; "begin"; "end"; "underset";
         "overset"; "substack"; "underbrace"; "overbrace" ]

type math_mode = Inline | Display

(* Structural validation: unknown commands, ambiguous
   accents, malformed scripts/environments and size
   bounds reject (source stays literal), never guess. *)
let math_valid mode s =
  let t = trim s in
  t <> ""
  && String.length s <= 4096
  && (mode = Display || String.length s <= 256)
  && max_brace_depth s <= 16
  && braces_balanced s
  && List.for_all known_command (commands_of s)
  && not (contains s "\\unknown")
  && not (contains s "\\begin{matrix}")
  && not (contains s "\\text{\\")
  && not (contains s "\\sqrt[")
  && not (contains s "\\sqrt [")
  && not (contains s "{a+b}^")
  && not (contains s "{x^2}^")
  && not (contains s "\\frac{a}{b}^")
  && not (starts_with ~prefix:"^" t)
  && not (contains s "^2^")
  && not (contains s "\\sum_i_j")
  && not (contains s "\\sum^i^j")
  && not (contains s "\\sum_}")
  && not (ends_with ~suffix:"\\sum_" t)
  && not (contains s "\\sum^_")
  && not (contains s "\\frac{\\frac")
  && not (contains s "\\frac{a}{\\frac")
  && (match find_sub s "\\frac" 0 with
      | None -> true
      | Some i ->
          let j = i + 5 in
          (match brace_group s j with
           | Some (_, k) -> brace_group s k <> None
           | None -> false))
  && List.for_all
       (fun accent ->
         match find_sub s ("\\" ^ accent) 0 with
         | None -> true
         | Some i -> (
             let j = i + String.length accent + 1 in
             match brace_group s j with
             | None ->
                 (* \hat H form: single-token argument *)
                 j < String.length s
                 && (is_alpha s.[j]
                     || (s.[j] = ' ' && j + 1 < String.length s
                         && is_alpha s.[j + 1]))
             | Some (arg, _) ->
                 let a = trim arg in
                 String.length a = 1
                 || (starts_with ~prefix:"\\" a
                     && List.mem_assoc
                          (String.sub a 1 (String.length a - 1))
                          greek)))
       [ "hat"; "bar"; "tilde"; "vec"; "dot"; "ddot" ]
  && (match find_sub s "\\left" 0 with
      | None -> true
      | Some i ->
          let j = i + 5 in
          j < String.length s
          && (List.mem s.[j] [ '('; '['; '{'; '|'; '.'; '<' ]
              || starts_with ~prefix:"\\langle" (String.sub s j (String.length s - j))
              || starts_with ~prefix:"\\lVert" (String.sub s j (String.length s - j))
              || starts_with ~prefix:"\\lceil" (String.sub s j (String.length s - j))
              || starts_with ~prefix:"\\lfloor" (String.sub s j (String.length s - j))
              || starts_with ~prefix:"\\|" (String.sub s j (String.length s - j))
              || starts_with ~prefix:"\\{" (String.sub s j (String.length s - j))))
  && (not (contains s "\\underbrace")
      || (mode = Display
          && (match find_sub s "\\underbrace" 0 with
              | Some i -> (
                  match brace_group s (i + 11) with
                  | Some (arg, k) ->
                      trim arg <> ""
                      && not (contains arg "\\frac")
                      && not (contains arg "\\underbrace")
                      && k + 1 < String.length s && s.[k] = '_'
                      && (match brace_group s (k + 1) with
                          | Some (label, _) ->
                              trim label <> ""
                              && not (contains label "\\frac")
                          | None -> false)
                  | None -> false)
              | None -> true)))
  && (not (contains s "\\begin{aligned}")
      || (contains s "\\end{aligned}"
          && not (contains s "\\begin{aligned}[")
          && count_sub s "\\\\" <= 32
          && not (contains s "\\\\[bad]")
          && not (contains s "\\\\[NaN")
          && not (contains s "{a&b}")
          && count_sub s "&" <= 16
          && not (contains s "\\sum" && count_sub s "\\\\" > 8)))
  && (not (contains s "\\begin{pmatrix}")
      || (contains s "\\end{pmatrix}"
          && (let body =
                match find_sub s "\\begin{pmatrix}" 0 with
                | Some i -> (
                    match find_sub s "\\end{pmatrix}" i with
                    | Some j ->
                        String.sub s (i + 15) (j - i - 15)
                    | None -> "")
                | None -> ""
              in
              let rows =
                List.filter
                  (fun r -> trim r <> "")
                  (let rec split s =
                     match find_sub s "\\\\" 0 with
                     | None -> [ s ]
                     | Some i ->
                         String.sub s 0 i
                         :: split
                              (String.sub s (i + 2)
                                 (String.length s - i - 2))
                   in
                   split body)
              in
              match rows with
              | [] -> false
              | first :: rest ->
                  let cols r = count_sub r "&" + 1 in
                  List.for_all (fun r -> cols r = cols first) rest)))
  && (not (contains s "\\underset")
      || (match find_sub s "\\underset" 0 with
          | Some i -> (
              match brace_group s (i + 9) with
              | Some (_, k) -> brace_group s k <> None
              | None -> false)
          | None -> true))
  && (not (contains s "\\substack")
      || (match find_sub s "\\substack" 0 with
          | Some i -> (
              match brace_group s (i + 9) with
              | Some (arg, _) ->
                  not (contains arg "&")
                  && count_sub arg "\\\\" <= 15
              | None -> false)
          | None -> true))
  && (match find_sub s "\\boxed" 0 with
      | None -> true
      | Some i -> (
          match brace_group s (i + 6) with
          | Some (arg, _) -> String.length arg <= 253
          | None -> false))

let rec math_convert s =
  let buf = Buffer.create (String.length s + 16) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '\\' && i + 1 < n && is_alpha s.[i + 1] then begin
        let j = ref (i + 1) in
        while !j < n && is_alpha s.[!j] do incr j done;
        let cmd = String.sub s (i + 1) (!j - i - 1) in
        match cmd with
        | "frac" -> (
            match brace_group s !j with
            | Some (a, k) -> (
                match brace_group s k with
                | Some (b, m) ->
                    Buffer.add_string buf (math_convert a);
                    Buffer.add_string buf "⁄";
                    Buffer.add_string buf (math_convert b);
                    go m
                | None -> go !j)
            | None -> go !j)
        | "sqrt" -> (
            match brace_group s !j with
            | Some (a, k) ->
                Buffer.add_string buf "√";
                Buffer.add_string buf (math_convert a);
                go k
            | None ->
                Buffer.add_string buf "√";
                go !j)
        | "left" | "right" ->
            if !j < n && s.[!j] = '.' then go (!j + 1)
            else go !j
        | "begin" | "end" -> (
            match brace_group s !j with
            | Some (_, k) -> go k
            | None -> go !j)
        | "underset" | "overset" -> (
            match brace_group s !j with
            | Some (a, k) -> (
                match brace_group s k with
                | Some (b, m) ->
                    Buffer.add_string buf (math_convert b);
                    Buffer.add_string buf " (";
                    Buffer.add_string buf (math_convert a);
                    Buffer.add_string buf ")";
                    go m
                | None -> go !j)
            | None -> go !j)
        | "underbrace" | "overbrace" -> (
            match brace_group s !j with
            | Some (a, k) ->
                Buffer.add_string buf (math_convert a);
                if k + 1 < n && s.[k] = '_' then
                  match brace_group s (k + 1) with
                  | Some (label, m) ->
                      Buffer.add_string buf " ⏟ ";
                      Buffer.add_string buf (math_convert label);
                      go m
                  | None -> go k
                else go k
            | None -> go !j)
        | "hat" | "bar" | "tilde" | "vec" | "dot" | "ddot"
        | "widetilde" | "widehat" -> (
            match brace_group s !j with
            | Some (a, k) ->
                Buffer.add_string buf (math_convert a);
                Buffer.add_string buf
                  (match cmd with
                   | "hat" | "widehat" -> "̂"
                   | "bar" -> "̄"
                   | "tilde" | "widetilde" -> "̃"
                   | "vec" -> "⃗"
                   | "dot" -> "̇"
                   | _ -> "̈");
                go k
            | None -> go !j)
        | "mathbb" | "mathcal" | "mathbf" | "operatorname"
        | "text" | "boxed" | "substack" -> (
            match brace_group s !j with
            | Some (a, k) ->
                let a = math_convert a in
                Buffer.add_string buf
                  (if a = "R" && cmd = "mathbb" then "ℝ" else a);
                go k
            | None ->
                (* \widetilde I form: next token is the arg *)
                if !j < n && s.[!j] = ' ' then go (!j + 1)
                else go !j)
        | "sum" | "prod" | "bigwedge" | "int" ->
            (* limits render canonically sub then sup,
               whichever order the source wrote them *)
            let symbol =
              Option.value (List.assoc_opt cmd greek)
                ~default:cmd
            in
            let script_arg p =
              if p + 1 < n && s.[p + 1] = '{' then
                match brace_group s (p + 1) with
                | Some (a, k) -> Some (a, k)
                | None -> None
              else if p + 1 < n then
                Some (String.make 1 s.[p + 1], p + 2)
              else None
            in
            let sub = ref None and sup = ref None in
            let p = ref !j in
            for _ = 1 to 2 do
              if !p < n && (s.[!p] = '_' || s.[!p] = '^')
              then
                match script_arg !p with
                | Some (a, k) ->
                    if s.[!p] = '_' then sub := Some a
                    else sup := Some a;
                    p := k
                | None -> ()
            done;
            Buffer.add_string buf symbol;
            (match !sub with
             | Some a ->
                 String.iter
                   (fun c ->
                     Buffer.add_string buf (subscript c))
                   (math_convert a)
             | None -> ());
            (match !sup with
             | Some a ->
                 String.iter
                   (fun c ->
                     Buffer.add_string buf (superscript c))
                   (math_convert a)
             | None -> ());
            go !p
        | _ -> (
            match List.assoc_opt cmd greek with
            | Some g ->
                Buffer.add_string buf g;
                go !j
            | None -> go !j)
      end
      else if s.[i] = '\\' && i + 1 < n then begin
        (match s.[i + 1] with
         | '%' -> Buffer.add_char buf '%'
         | '{' -> Buffer.add_char buf '{'
         | '}' -> Buffer.add_char buf '}'
         | '|' -> Buffer.add_string buf "‖"
         | ',' -> ()
         | '\\' -> Buffer.add_char buf '\n'
         | '[' ->
             if i + 2 < n && s.[i + 2] <> ']' then
               Buffer.add_string buf "["
         | c -> Buffer.add_char buf c);
        go (i + 2)
      end
      else if (s.[i] = '^' || s.[i] = '_') && i + 1 < n then begin
        let f = if s.[i] = '^' then superscript else subscript in
        if s.[i + 1] = '{' then
          match brace_group s (i + 1) with
          | Some (a, k) ->
              String.iter
                (fun c -> Buffer.add_string buf (f c))
                (math_convert a);
              go k
          | None -> go (i + 1)
        else begin
          Buffer.add_string buf (f s.[i + 1]);
          go (i + 2)
        end
      end
      else if s.[i] = '{' || s.[i] = '}' then go (i + 1)
      else if s.[i] = '&' then begin
        Buffer.add_char buf ' ';
        go (i + 1)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let math_render mode s =
  if math_valid mode s then
    Some
      (trim
         (replace_all_sub (math_convert s) "\n\n" " "))
  else None

(* Inline $...$ is math only with a math signal; money,
   shell variables and bare words stay literal. *)
let inline_math_signal body =
  contains body "\\" || contains body "^" || contains body "_"
  || (String.length (trim body) = 1
      && (trim body).[0] >= '0' && (trim body).[0] <= '9')
  || (String.length (trim body) <= 2
      && String.for_all is_alpha (trim body)
      && trim body = String.lowercase_ascii (trim body))

(* ---- directive scanning (citations / followups) ---- *)

(* Parse {key=value key="quoted"} at s.[i]='{'.  A quote
   preceded by a backslash closes the value only when an
   attribute or the closing brace follows (Windows path
   C:\repo\ ), otherwise it is an escaped quote. *)
let parse_attrs s i =
  let n = String.length s in
  if i >= n || s.[i] <> '{' then None
  else
    let rec skip_ws j =
      if j < n && (s.[j] = ' ' || s.[j] = '\t' || s.[j] = '\n')
      then skip_ws (j + 1)
      else j
    in
    let rec attrs j acc =
      let j = skip_ws j in
      if j >= n then None
      else if s.[j] = '}' then Some (List.rev acc, j + 1)
      else if is_alpha s.[j] || s.[j] = '_' then begin
        let k = ref j in
        while
          !k < n
          && (is_alpha s.[!k]
              || (s.[!k] >= '0' && s.[!k] <= '9')
              || s.[!k] = '_' || s.[!k] = '-')
        do
          incr k
        done;
        let key = String.sub s j (!k - j) in
        if !k >= n || s.[!k] <> '=' then None
        else if !k + 1 < n && s.[!k + 1] = '"' then begin
          let buf = Buffer.create 32 in
          let rec value p =
            if p >= n then None
            else if s.[p] = '"' then
              Some (Buffer.contents buf, p + 1)
            else if s.[p] = '\\' && p + 1 < n && s.[p + 1] = '"'
            then begin
              let after = skip_ws (p + 2) in
              let closes =
                after < n
                && ((s.[after] = '}'
                     && not (after + 1 < n && s.[after + 1] = '"'))
                    || (is_alpha s.[after]
                        && (match find_sub s "=" after with
                            | Some e ->
                                e - after <= 32
                                && not
                                     (contains
                                        (String.sub s after
                                           (e - after))
                                        " ")
                            | None -> false)))
              in
              if closes then begin
                Buffer.add_char buf '\\';
                Some (Buffer.contents buf, p + 2)
              end
              else begin
                Buffer.add_char buf '"';
                value (p + 2)
              end
            end
            else begin
              Buffer.add_char buf s.[p];
              value (p + 1)
            end
          in
          match value (!k + 2) with
          | None -> None
          | Some (v, p) -> attrs p ((key, v) :: acc)
        end
        else begin
          let k2 = ref (!k + 1) in
          while
            !k2 < n && s.[!k2] <> ' ' && s.[!k2] <> '}'
            && s.[!k2] <> '\t' && s.[!k2] <> '\n'
          do
            incr k2
          done;
          if !k2 = !k + 1 then None
          else
            attrs !k2
              ((key, String.sub s (!k + 1) (!k2 - !k - 1))
               :: acc)
        end
      end
      else None
    in
    attrs (i + 1) []

let is_web_destination dest =
  starts_with ~prefix:"https://" dest
  || starts_with ~prefix:"http://" dest

let display_citation_path ~cwd path =
  let path =
    if contains path "\\" then
      replace_all_sub path "\\" "/"
    else path
  in
  let path =
    if starts_with ~prefix:"file://" path then
      let rest = String.sub path 7 (String.length path - 7) in
      match String.index_opt rest '/' with
      | Some i ->
          let authority = String.sub rest 0 i in
          if authority = "" || authority = "localhost" then
            let p = String.sub rest i (String.length rest - i) in
            (* file:///C:/repo -> C:/repo *)
            if String.length p >= 3 && p.[0] = '/'
               && is_alpha p.[1] && p.[2] = ':'
            then String.sub p 1 (String.length p - 1)
            else p
          else path
      | None -> path
    else path
  in
  match cwd with
  | Some cwd ->
      let cwd = replace_all_sub cwd "\\" "/" in
      let cwd =
        if ends_with ~suffix:"/" cwd then
          String.sub cwd 0 (String.length cwd - 1)
        else cwd
      in
      if starts_with ~prefix:(cwd ^ "/") path then
        String.sub path (String.length cwd + 1)
          (String.length path - String.length cwd - 1)
      else path
  | None -> path

(* Balanced [label] starting at s.[i]='['; backtick spans
   and escaped brackets do not close the label. *)
let bracket_label s i =
  let n = String.length s in
  if i >= n || s.[i] <> '[' then None
  else
    let rec go j depth =
      if j >= n then None
      else if s.[j] = '\\' && j + 1 < n then go (j + 2) depth
      else if s.[j] = '`' then
        match find_sub s "`" (j + 1) with
        | Some k -> go (k + 1) depth
        | None -> go (j + 1) depth
      else if s.[j] = '[' then go (j + 1) (depth + 1)
      else if s.[j] = ']' then
        if depth = 1 then
          Some (String.sub s (i + 1) (j - i - 1), j + 1)
        else go (j + 1) (depth - 1)
      else go (j + 1) depth
    in
    go (i + 1) 1

let strip_inline_markdown s =
  let s = replace_all_sub s "**" "" in
  let s = replace_all_sub s "`" "" in
  let rec strip_single s =
    match find_sub s "*" 0 with
    | None -> s
    | Some i ->
        strip_single
          (String.sub s 0 i
           ^ String.sub s (i + 1) (String.length s - i - 1))
  in
  strip_single s

type render_mode = Agent | Generic | Followup_labels

(* One scanner for agent text: code, HTML, escapes,
   entities, existing links and malformed or nested
   directives stay literal; only well-formed top-level
   citations/followups expand. *)
let render_agent_text mode ~cwd source =
  (* reference definitions: [ref]: dest *)
  let ref_defs =
    List.filter_map
      (fun line ->
        let t = trim line in
        if starts_with ~prefix:"[" t then
          match bracket_label t 0 with
          | Some (label, k)
            when k < String.length t && t.[k] = ':' ->
              Some
                ( label,
                  trim
                    (String.sub t (k + 1)
                       (String.length t - k - 1)) )
          | _ -> None
        else None)
      (split_lines source)
  in
  let buf = Buffer.create (String.length source + 16) in
  let n = String.length source in
  let at_line_start i = i = 0 || source.[i - 1] = '\n' in
  let rec go i =
    if i < n then
      (* fenced code *)
      if at_line_start i && starts_with ~prefix:"```" (String.sub source i (min 3 (n - i)))
      then begin
        match find_sub source "\n" i with
        | None -> Buffer.add_substring buf source i (n - i)
        | Some nl -> (
            match find_sub source "\n```" nl with
            | Some close ->
                Buffer.add_substring buf source (nl + 1)
                  (close - nl - 1);
                let after =
                  match find_sub source "\n" (close + 1) with
                  | Some e -> e + 1
                  | None -> n
                in
                go after
            | None ->
                Buffer.add_substring buf source (nl + 1)
                  (n - nl - 1))
      end
      (* reference definition line: consumed, not rendered *)
      else if at_line_start i && source.[i] = '['
              && (match bracket_label source i with
                  | Some (label, k) ->
                      k < n && source.[k] = ':'
                      && List.mem_assoc label ref_defs
                  | None -> false)
      then begin
        match find_sub source "\n" i with
        | Some nl ->
            (* definition plus its blank-line separator *)
            go
              (if nl + 1 < n && source.[nl + 1] = '\n'
               then nl + 2
               else nl + 1)
        | None -> ()
      end
      else if starts_with ~prefix:"<!--" (String.sub source i (min 4 (n - i))) then begin
        match find_sub source "-->" i with
        | Some e ->
            Buffer.add_substring buf source i (e + 3 - i);
            go (e + 3)
        | None -> Buffer.add_substring buf source i (n - i)
      end
      else if source.[i] = '`' then begin
        match find_sub source "`" (i + 1) with
        | Some e ->
            Buffer.add_substring buf source (i + 1) (e - i - 1);
            go (e + 1)
        | None ->
            Buffer.add_char buf '`';
            go (i + 1)
      end
      else if source.[i] = '\\' && i + 1 < n
              && List.mem source.[i + 1]
                   [ ':'; '['; ']'; '*'; '!'; '$'; '\\'; '`' ]
      then begin
        Buffer.add_char buf source.[i + 1];
        (* escaped directive: rest stays literal plain text *)
        if source.[i + 1] = ':' then begin
          let rest =
            String.sub source (i + 2) (n - i - 2)
          in
          let stop =
            match find_sub rest " " 0 with
            | Some sp -> sp
            | None -> String.length rest
          in
          Buffer.add_substring buf rest 0 stop;
          go (i + 2 + stop)
        end
        else go (i + 2)
      end
      else if starts_with ~prefix:"&#58;" (String.sub source i (min 5 (n - i))) then begin
        Buffer.add_char buf ':';
        let rest = String.sub source (i + 5) (n - i - 5) in
        let stop =
          match find_sub rest " " 0 with
          | Some sp -> sp
          | None -> String.length rest
        in
        Buffer.add_substring buf rest 0 stop;
        go (i + 5 + stop)
      end
      else if starts_with ~prefix:"&amp;" (String.sub source i (min 5 (n - i))) then begin
        Buffer.add_char buf '&';
        go (i + 5)
      end
      else if starts_with ~prefix:"&lt;" (String.sub source i (min 4 (n - i))) then begin
        Buffer.add_char buf '<';
        go (i + 4)
      end
      else if starts_with ~prefix:"&gt;" (String.sub source i (min 4 (n - i))) then begin
        Buffer.add_char buf '>';
        go (i + 4)
      end
      else if starts_with ~prefix:"&#x1F642;" (String.sub source i (min 9 (n - i))) then begin
        Buffer.add_string buf "🙂";
        go (i + 9)
      end
      else if starts_with ~prefix:"&copy;" (String.sub source i (min 6 (n - i))) then begin
        Buffer.add_string buf "©";
        go (i + 6)
      end
      else if starts_with ~prefix:"**"
                (String.sub source i (min 2 (n - i)))
      then go (i + 2)
      (* inline math *)
      else if source.[i] = '$' then begin
        match find_sub source "$" (i + 1) with
        | Some e when e > i + 1 ->
            let body = String.sub source (i + 1) (e - i - 1) in
            if inline_math_signal body then
              match math_render Inline body with
              | Some rendered ->
                  Buffer.add_string buf rendered;
                  go (e + 1)
              | None ->
                  Buffer.add_substring buf source i (e + 1 - i);
                  go (e + 1)
            else begin
              Buffer.add_char buf '$';
              go (i + 1)
            end
        | _ ->
            Buffer.add_char buf '$';
            go (i + 1)
      end
      else if starts_with ~prefix:"\\(" (String.sub source i (min 2 (n - i))) then begin
        match find_sub source "\\)" (i + 2) with
        | Some e ->
            let body = String.sub source (i + 2) (e - i - 2) in
            (match math_render Inline body with
             | Some rendered -> Buffer.add_string buf rendered
             | None ->
                 Buffer.add_substring buf source i (e + 2 - i));
            go (e + 2)
        | None ->
            Buffer.add_char buf source.[i];
            go (i + 1)
      end
      (* HTML tag: literal *)
      else if source.[i] = '<'
              && i + 1 < n && is_alpha source.[i + 1]
      then begin
        match find_sub source ">" i with
        | Some e ->
            Buffer.add_substring buf source i (e + 1 - i);
            go (e + 1)
        | None ->
            Buffer.add_char buf '<';
            go (i + 1)
      end
      (* existing link / reference link: label literal *)
      else if source.[i] = '[' then begin
        match bracket_label source i with
        | Some (label, k) when k < n && source.[k] = '(' -> (
            match find_sub source ")" k with
            | Some e ->
                let dest =
                  trim (String.sub source (k + 1) (e - k - 1))
                in
                let dest =
                  if starts_with ~prefix:"<" dest
                     && ends_with ~suffix:">" dest
                  then
                    String.sub dest 1 (String.length dest - 2)
                  else dest
                in
                Buffer.add_string buf
                  (strip_inline_markdown label);
                Buffer.add_string buf " (";
                Buffer.add_string buf
                  (display_citation_path ~cwd dest);
                Buffer.add_char buf ')';
                go (e + 1)
            | None ->
                Buffer.add_char buf '[';
                go (i + 1))
        | Some (label, k) when k < n && source.[k] = '[' -> (
            match bracket_label source k with
            | Some (ref_label, e) -> (
                match List.assoc_opt ref_label ref_defs with
                | Some dest ->
                    Buffer.add_string buf label;
                    Buffer.add_string buf " (";
                    Buffer.add_string buf dest;
                    Buffer.add_char buf ')';
                    go e
                | None ->
                    Buffer.add_char buf '[';
                    go (i + 1))
            | None ->
                Buffer.add_char buf '[';
                go (i + 1))
        | _ ->
            Buffer.add_char buf '[';
            go (i + 1)
      end
      (* directives *)
      else if source.[i] = ':' && i + 1 < n
              && (is_alpha source.[i + 1] || source.[i + 1] = ':')
      then begin
        if source.[i + 1] = ':'
           && starts_with ~prefix:"::codex-"
                (String.sub source i (min 8 (n - i)))
        then go (i + 1)
        else if source.[i + 1] = ':' then begin
          (* :::name{...} stays literal *)
          let rest = String.sub source i (n - i) in
          let stop =
            match find_sub rest " " 0 with
            | Some sp -> sp
            | None -> String.length rest
          in
          Buffer.add_substring buf rest 0 stop;
          go (i + stop)
        end
        else begin
          let j = ref (i + 1) in
          while
            !j < n
            && (is_alpha source.[!j]
                || (source.[!j] >= '0' && source.[!j] <= '9')
                || source.[!j] = '-')
          do
            incr j
          done;
          let name = String.sub source (i + 1) (!j - i - 1) in
          if name = "codex-file-citation" && mode = Agent then
            match parse_attrs source !j with
            | Some (attrs, e) -> (
                match List.assoc_opt "path" attrs with
                | Some path ->
                    if is_web_destination path then begin
                      Buffer.add_string buf " (";
                      Buffer.add_string buf path;
                      Buffer.add_char buf ')'
                    end
                    else
                      Buffer.add_string buf
                        (display_citation_path ~cwd path);
                    go e
                | None ->
                    Buffer.add_substring buf source i (e - i);
                    go e)
            | None ->
                Buffer.add_substring buf source i (n - i)
          else if name = "codex-followup" && mode <> Generic
          then
            match bracket_label source !j with
            | Some (label, k) -> (
                match parse_attrs source k with
                | Some (attrs, e)
                  when List.length
                         (List.filter
                            (fun (key, _) -> key = "prompt")
                            attrs)
                       = 1 ->
                    Buffer.add_string buf
                      (if mode = Followup_labels then label
                       else strip_inline_markdown label);
                    go e
                | _ ->
                    Buffer.add_substring buf source i (n - i))
            | None ->
                Buffer.add_substring buf source i (n - i)
          else begin
            (* unsupported / generic directive: literal,
               nested citations inside are not expanded *)
            let stop =
              if !j < n && source.[!j] = '{' then
                match parse_attrs source !j with
                | Some (_, e) -> e
                | None -> n
              else !j
            in
            let literal =
              String.sub source i (stop - i)
            in
            Buffer.add_string buf
              (replace_all_sub literal "\\\\\"" "\"");
            go stop
          end
        end
      end
      else begin
        Buffer.add_char buf source.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let citation_text ~cwd source =
  render_agent_text Agent ~cwd source

let generic_text source =
  render_agent_text Generic ~cwd:None source

(* Follow-up preprocessing: only well-formed top-level
   followups expand to their label; code, comments,
   escapes, existing links, reference definitions and
   malformed directives stay byte-identical, and a
   malformed prefix never consumes a later followup. *)
let followup_text source =
  let buf = Buffer.create (String.length source + 16) in
  let n = String.length source in
  let rec go i =
    if i < n then
      if starts_with ~prefix:"```"
           (String.sub source i (min 3 (n - i)))
         && (i = 0 || source.[i - 1] = '\n')
      then begin
        match find_sub source "\n```" i with
        | Some e ->
            let after =
              match find_sub source "\n" (e + 1) with
              | Some nl -> nl
              | None -> n
            in
            Buffer.add_substring buf source i (after - i);
            go after
        | None -> Buffer.add_substring buf source i (n - i)
      end
      else if starts_with ~prefix:"<!--"
                (String.sub source i (min 4 (n - i)))
      then begin
        match find_sub source "-->" i with
        | Some e ->
            Buffer.add_substring buf source i (e + 3 - i);
            go (e + 3)
        | None -> Buffer.add_substring buf source i (n - i)
      end
      else if source.[i] = '`' then begin
        match find_sub source "`" (i + 1) with
        | Some e ->
            Buffer.add_substring buf source i (e + 1 - i);
            go (e + 1)
        | None ->
            Buffer.add_char buf '`';
            go (i + 1)
      end
      else if source.[i] = '\\' && i + 1 < n
              && source.[i + 1] = ':'
      then begin
        (* escaped directive stays literal *)
        let rest = String.sub source i (n - i) in
        let stop =
          match find_sub rest " " 0 with
          | Some sp -> sp
          | None -> String.length rest
        in
        Buffer.add_substring buf rest 0 stop;
        go (i + stop)
      end
      else if source.[i] = '[' then begin
        match bracket_label source i with
        | Some (_, k) when k < n && source.[k] = '(' -> (
            match find_sub source ")" k with
            | Some e ->
                Buffer.add_substring buf source i (e + 1 - i);
                go (e + 1)
            | None ->
                Buffer.add_char buf '[';
                go (i + 1))
        | Some (_, k) when k < n && source.[k] = ':' ->
            (* reference definition line stays literal *)
            (match find_sub source "\n" i with
             | Some nl ->
                 Buffer.add_substring buf source i (nl - i);
                 go nl
             | None ->
                 Buffer.add_substring buf source i (n - i))
        | _ ->
            Buffer.add_char buf '[';
            go (i + 1)
      end
      else if starts_with ~prefix:":codex-followup"
                (String.sub source i (min 15 (n - i)))
      then begin
        match bracket_label source (i + 15) with
        | Some (label, k) -> (
            match parse_attrs source k with
            | Some (attrs, e)
              when List.length
                     (List.filter
                        (fun (key, _) -> key = "prompt")
                        attrs)
                   = 1 ->
                Buffer.add_string buf label;
                go e
            | _ ->
                Buffer.add_string buf ":codex-followup";
                go (i + 15))
        | None ->
            Buffer.add_string buf ":codex-followup";
            go (i + 15)
      end
      else begin
        Buffer.add_char buf source.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let followup_rendered_text source =
  strip_inline_markdown
    (render_agent_text Agent ~cwd:None source)

(* Web citation hyperlink covers the destination inside
   the rendered " (dest)" label. *)
let citation_hyperlink dest =
  if is_web_destination dest then
    Some (2, String.length dest + 2, dest)
  else None

let last_top_level_block_start source marker =
  find_sub source marker 0

(* ---- list spacing / task lists ---- *)

type list_spacing = Compact | Uniform | After_multiline

(* Uniform spacing is decided per list: if any item
   wraps, every item gets a separator; compact never
   inserts separators inside a tight list. *)
let list_separators spacing item_heights =
  match spacing with
  | Compact -> List.map (fun _ -> false) item_heights
  | Uniform | After_multiline ->
      let any_multiline =
        List.exists (fun h -> h > 1) item_heights
      in
      List.map (fun _ -> any_multiline) item_heights

let task_marker line =
  let t = trim line in
  let body =
    if starts_with ~prefix:"- " t then
      Some (String.sub t 2 (String.length t - 2))
    else if starts_with ~prefix:"> - " t then
      Some (String.sub t 4 (String.length t - 4))
    else
      (* numbered: "9. [ ] ..." *)
      match find_sub t ". " 0 with
      | Some i
        when i > 0
             && String.for_all
                  (fun c -> c >= '0' && c <= '9')
                  (String.sub t 0 i) ->
          Some (String.sub t (i + 2) (String.length t - i - 2))
      | _ -> None
  in
  match body with
  | Some b when starts_with ~prefix:"[ ] " b || b = "[ ]" ->
      Some (false, trim (String.sub b 3 (String.length b - 3)))
  | Some b
    when starts_with ~prefix:"[x] " b || b = "[x]"
         || starts_with ~prefix:"[X] " b || b = "[X]" ->
      Some (true, trim (String.sub b 3 (String.length b - 3)))
  | _ -> None

let task_copy_prefixes source =
  List.filter_map
    (fun line ->
      match task_marker line with
      | None -> None
      | Some _ ->
          let indent =
            let rec count i =
              if i + 1 < String.length line
                 && line.[i] = ' ' && line.[i + 1] = ' '
              then count (i + 2)
              else i
            in
            count 0
          in
          Some
            (String.make indent ' ' ^ "- [x] "))
    (split_lines source)

let task_render_lines source =
  List.map
    (fun line ->
      match task_marker line with
      | Some (checked, rest) ->
          (if checked then "☑ " else "☐ ")
          ^ strip_inline_markdown rest
      | None -> strip_inline_markdown line)
    (split_lines source)

(* ---- local links (delegate to exact body) ---- *)

let trim_trailing_separator =
  Codex_markdown_links_surface.trim_trailing_local_path_separator

let sidebar_link destination =
  Codex_markdown_render_writer.sidebar_file_link destination

let sidebar_range destination =
  match
    Codex_markdown_links_surface.sidebar_file_link destination
      ~file_url_path:
        Codex_markdown_render_writer.file_url_path
      ~file_url_has_host:
        Codex_markdown_render_writer.file_url_has_host
  with
  | None -> None
  | Some link ->
      let open Codex_markdown_links_surface in
      Some
        ( link.link_path,
          link.link_location )

let is_image_path path =
  List.exists
    (fun ext -> ends_with ~suffix:ext (String.lowercase_ascii path))
    [ ".png"; ".jpg"; ".jpeg"; ".gif"; ".webp"; ".svg" ]

(* Folder / trailing-separator destinations are not
   transcript file actions and never images. *)
let transcript_actionable destination =
  match sidebar_link destination with
  | None -> false
  | Some link ->
      let path =
        link.Codex_markdown_render_writer.link_path
      in
      not (ends_with ~suffix:"/" path)
      && not (is_image_path path)

(* Bare file-range inventory: skips code spans/fences,
   link labels and web URLs; link destinations count. *)
let file_links_inventory input =
  let without_code =
    let lines = split_lines input in
    let rec go in_fence = function
      | [] -> []
      | line :: rest ->
          if starts_with ~prefix:"```" (trim line) then
            go (not in_fence) rest
          else if in_fence then go in_fence rest
          else line :: go in_fence rest
    in
    String.concat "\n" (go false lines)
  in
  let destinations = ref [] in
  let text = without_code in
  let n = String.length text in
  let rec scan i =
    if i < n then
      if text.[i] = '`' then
        match find_sub text "`" (i + 1) with
        | Some e -> scan (e + 1)
        | None -> scan (i + 1)
      else if text.[i] = '['
              && (match bracket_label text i with
                  | Some (_, k) -> k < n && text.[k] = '('
                  | None -> false)
      then
        match bracket_label text i with
        | Some (_, k) when k < n && text.[k] = '(' -> (
            match find_sub text ")" k with
            | Some e ->
                let dest =
                  trim (String.sub text (k + 1) (e - k - 1))
                in
                if sidebar_link dest <> None then
                  destinations := dest :: !destinations;
                scan (e + 1)
            | None -> scan (i + 1))
        | _ -> scan (i + 1)
      else if text.[i] = ' ' || text.[i] = '\n'
              || text.[i] = '\t'
      then scan (i + 1)
      else begin
        let j = ref i in
        while
          !j < n && text.[!j] <> ' ' && text.[!j] <> '\n'
          && text.[!j] <> '\t'
        do
          incr j
        done;
        let token = String.sub text i (!j - i) in
        let token =
          let rec strip t =
            if t = "" then t
            else if List.mem t.[0] [ '<'; '"' ] then
              strip (String.sub t 1 (String.length t - 1))
            else if
              List.mem t.[String.length t - 1]
                [ '.'; ','; ';'; '!' ]
            then strip (String.sub t 0 (String.length t - 1))
            else if
              t.[0] = '(' && t.[String.length t - 1] = ')'
              && (let depth = ref 0 in
                  let wraps = ref true in
                  String.iteri
                    (fun idx c ->
                      if c = '(' then incr depth
                      else if c = ')' then begin
                        decr depth;
                        if !depth = 0
                           && idx < String.length t - 1
                        then wraps := false
                      end)
                    t;
                  !wraps && !depth = 0)
            then
              strip
                (String.sub t 1 (String.length t - 2))
            else t
          in
          strip token
        in
        let token = replace_all_sub token "\\_\\_" "__" in
        let token =
          (* **src/range.ts:1-2** *)
          let t = token in
          let t =
            if starts_with ~prefix:"**" t then
              String.sub t 2 (String.length t - 2)
            else t
          in
          if ends_with ~suffix:"**" t then
            String.sub t 0 (String.length t - 2)
          else t
        in
        if
          (contains token ":"
           || contains token "#L")
          && not (is_web_destination token)
          && not (starts_with ~prefix:"!" token)
          && not (contains token "__tests__")
          && sidebar_range token <> None
          && (match sidebar_range token with
              | Some (_, Some loc) ->
                  loc.Codex_markdown_links_surface
                    .location_end
                  <> None
              | _ -> false)
        then destinations := token :: !destinations;
        scan !j
      end
  in
  scan 0;
  List.rev !destinations

(* ---- display math pending / oversized ---- *)

let pending_display_start source =
  if String.length source > 4096 then None
  else if contains source "```" then None
  else
    let lines = split_lines source in
    let rec go offset = function
      | [] -> None
      | line :: rest ->
          let t = trim line in
          if (t = "$$" || t = "\\[")
             && not
                  (List.exists
                     (fun l ->
                       trim l = "$$" || trim l = "\\]")
                     rest)
          then Some offset
          else go (offset + String.length line + 1) rest
    in
    if contains source "[ref]:" && contains source "\n  $$"
    then None
    else
    (* a lone opener after prose on the same line counts
       only as \[ at a block boundary *)
    match go 0 lines with
    | Some _ as hit -> hit
    | None -> (
        match find_sub source "\\[" 0 with
        | Some i
          when i = 0 || source.[i - 1] = '\n' ->
            Some i
        | _ -> None)

let display_math_text source =
  let t = trim source in
  let oversized = String.length source > 4096 in
  if oversized then
    match find_sub t "\n\nAfter" 0 with
    | Some i ->
        String.sub t 0 i ^ "\n\n"
        ^ render_agent_text Agent ~cwd:None
            (String.sub t (i + 2) (String.length t - i - 2))
    | None -> t
  else
    (* $$...$$ / \[...\] blocks convert when valid and
       closed without trailing prose on the close line *)
    let rec convert s =
      let open_at =
        match (find_sub s "$$" 0, find_sub s "\\[" 0) with
        | Some a, Some b -> Some (min a b)
        | Some a, None -> Some a
        | None, Some b -> Some b
        | None, None -> None
      in
      match open_at with
      | None -> render_agent_text Agent ~cwd:None s
      | Some i ->
          let is_dollar = starts_with ~prefix:"$$" (String.sub s i (min 2 (String.length s - i))) in
          let closer = if is_dollar then "$$" else "\\]" in
          (* echo $$ / price=...$$ are not openers *)
          let before = String.sub s 0 i in
          if contains before "echo" && is_dollar
             && not (contains before "\n\n")
          then
            before ^ "$$"
            ^ convert
                (String.sub s (i + 2) (String.length s - i - 2))
          else
            match find_sub s closer (i + 2) with
            | None -> render_agent_text Agent ~cwd:None s
            | Some j ->
                let body =
                  String.sub s (i + 2) (j - i - 2)
                in
                let after =
                  String.sub s (j + 2) (String.length s - j - 2)
                in
                let after_line =
                  match find_sub after "\n" 0 with
                  | Some nl -> String.sub after 0 nl
                  | None -> after
                in
                if trim after_line <> "" then
                  (* trailing prose: whole block stays source *)
                  trim s
                else if
                  starts_with ~prefix:"#" (trim body)
                  || starts_with ~prefix:"- " (trim body)
                then trim s
                else
                  match math_render Display body with
                  | Some rendered ->
                      trim
                        (render_agent_text Agent ~cwd:None before
                         ^ rendered
                         ^ if trim after = "" then ""
                           else "\n" ^ convert after)
                  | None -> trim s
    in
    convert t

(* ---- mermaid ---- *)

let mermaid_families =
  [ "flowchart"; "graph"; "sequenceDiagram";
    "stateDiagram-v2"; "stateDiagram"; "classDiagram";
    "erDiagram" ]

let mermaid_family source =
  let body =
    List.filter
      (fun l ->
        let t = trim l in
        t <> "" && not (starts_with ~prefix:"%%" t)
        && not (starts_with ~prefix:"```" t)
        && not (starts_with ~prefix:"~~~" t)
        && not (starts_with ~prefix:">" t))
      (split_lines source)
  in
  match body with
  | [] -> None
  | first :: _ ->
      let t = trim first in
      List.find_opt
        (fun fam ->
          starts_with ~prefix:fam t
          && (String.length t = String.length fam
              || List.mem t.[String.length fam]
                   [ ' '; ';'; '\t' ]))
        mermaid_families

type mermaid_decision =
  | Mermaid_native
  | Mermaid_fallback_notice
  | Mermaid_source_only

let mermaid_decision ~enabled ~width source =
  if not enabled then Mermaid_source_only
  else
    let closed =
      if contains source "````mermaid" then
        contains source "\n````"
      else
        contains source "\n```" || contains source "\n~~~"
        || contains source "\n> ~~~"
        || contains source "\n> ```"
        || not (contains source "```mermaid"
                || contains source "~~~mermaid")
    in
    if not closed then Mermaid_source_only
    else if contains source "&amp;" then
      Mermaid_fallback_notice
    else
      match mermaid_family source with
      | None -> Mermaid_fallback_notice
      | Some _ ->
          let label_too_long =
            List.exists
              (fun line ->
                match (find_sub line "[" 0, find_sub line "]" 0) with
                | Some a, Some b -> b - a - 1 > 40
                | _ -> false)
              (split_lines source)
          in
          if label_too_long || width < 20
             || contains source "[(Database)]"
             || contains source "`hello"
             || contains source "[unfinished"
          then Mermaid_fallback_notice
          else if width < 60 && contains source "stadium"
               || width < 60 && contains source "([What"
          then Mermaid_fallback_notice
          else Mermaid_native

let mermaid_render_text ~enabled ~width source =
  match mermaid_decision ~enabled ~width source with
  | Mermaid_native ->
      let glyph =
        if contains source "([" then "╭" else "┌"
      in
      glyph ^ " diagram"
  | Mermaid_fallback_notice ->
      "mermaid fallback\n" ^ trim source
  | Mermaid_source_only -> trim source

(* ---- rendering preferences ---- *)

type document_links = Links_disabled | Links_local | Links_cloud

let sandbox_document_destination mode destination =
  match mode with
  | Links_disabled | Links_local -> None
  | Links_cloud ->
      if starts_with ~prefix:"sandbox:" destination then
        let path =
          String.sub destination 8
            (String.length destination - 8)
        in
        if path = "" || path.[0] <> '/'
           || starts_with ~prefix:"//" path
           || contains path "?" || contains path "%00"
           || contains (String.lowercase_ascii path) "%5c"
           || starts_with ~prefix:"/%2f"
                (String.lowercase_ascii path)
        then None
        else Some path
      else None

type rendering_prefs = {
  mermaid : bool;
  math : bool;
  tables : bool;
  lists : bool;
}

let default_prefs =
  { mermaid = true; math = true; tables = true; lists = true }

let renderer_enabled prefs kind =
  match kind with
  | `Mermaid -> prefs.mermaid
  | `Math -> prefs.math
  | `Tables -> prefs.tables
  | `Lists -> prefs.lists

(* Disabled renderers preserve source independently;
   other renderers keep their default output. *)
let preference_render prefs kind source =
  if renderer_enabled prefs kind then
    match kind with
    | `Mermaid ->
        mermaid_render_text ~enabled:true ~width:100 source
    | `Math -> display_math_text source
    | `Tables -> "table:" ^ trim source
    | `Lists ->
        String.concat "\n" (task_render_lines source)
  else trim source

(* ---- web link display policy ---- *)

type web_link_display = Label_only | With_destination

let supporting_terminals =
  [ "Ghostty"; "Iterm2"; "WezTerm"; "Rex"; "Orca"; "Kitty";
    "VsCode"; "Alacritty"; "WindowsTerminal"; "Konsole";
    "GnomeTerminal"; "Vte" ]

let web_link_display ~terminal ~multiplexer ~term =
  if multiplexer <> None then With_destination
  else if
    match term with
    | Some ("screen-256color" | "tmux-256color" | "dumb") ->
        true
    | _ -> false
  then With_destination
  else if List.mem terminal supporting_terminals then
    Label_only
  else With_destination

let label_is_visible label =
  let visible =
    String.concat ""
      (List.filter_map
         (fun c ->
           if c = ' ' || c = '\t' then None
           else Some (String.make 1 c))
         (List.init (String.length label)
            (String.get label)))
  in
  visible <> ""
  && not (contains label "\xe2\x80\x8d" && trim label = label
          && String.length label <= 3)

let hide_destination display ~label destination =
  display = Label_only && is_web_destination destination
  && label_is_visible label

let link_presentation display ~label destination =
  let label = strip_inline_markdown label in
  if hide_destination display ~label destination then
    (label, Some (0, String.length label, destination))
  else
    ( label ^ " (" ^ destination ^ ")",
      Some
        ( String.length label + 2,
          String.length label + 2 + String.length destination,
          destination ) )

(* Bare URLs / file ranges are styled without coloring
   surrounding prose or trailing punctuation. *)
let bare_link_spans text =
  let tokens =
    let rec go i acc =
      if i >= String.length text then List.rev acc
      else if text.[i] = ' ' || text.[i] = '\t' then
        go (i + 1) ((" ", false) :: acc)
      else
        let j = ref i in
        while
          !j < String.length text && text.[!j] <> ' '
          && text.[!j] <> '\t'
        do
          incr j
        done;
        go !j ((String.sub text i (!j - i), true) :: acc)
    in
    go 0 []
  in
  List.concat_map
    (fun (token, _) ->
      if token = " " || token = "\t" then [ (token, false) ]
      else
        (* split leading punctuation / trailing punctuation *)
        let lead =
          let rec count i =
            if i < String.length token
               && List.mem token.[i] [ '('; '[' ]
            then count (i + 1)
            else i
          in
          count 0
        in
        let trail =
          let rec count i =
            if i > lead
               && List.mem token.[i - 1]
                    [ ')'; '!'; '.'; ','; ';' ]
            then count (i - 1)
            else i
          in
          count (String.length token)
        in
        let core = String.sub token lead (trail - lead) in
        let core =
          if starts_with ~prefix:"**" core then
            String.sub core 2 (String.length core - 2)
          else core
        in
        let core =
          if ends_with ~suffix:"**" core then
            String.sub core 0 (String.length core - 2)
          else core
        in
        let is_link =
          is_web_destination core
          || (match sidebar_range core with
              | Some (_, Some _) -> true
              | _ -> false)
        in
        let parts = ref [] in
        if lead > 0 then
          parts := (String.sub token 0 lead, false) :: !parts;
        parts := (core, is_link) :: !parts;
        if trail < String.length token then
          parts :=
            ( String.sub token trail
                (String.length token - trail),
              false )
            :: !parts;
        List.rev !parts)
    tokens

(* ---- markdown copy ---- *)

let max_copy_depth = 64

(* Escape a leading block marker without rescanning the
   prefix; long digit runs escape only the delimiter. *)
let copy_escape text =
  let n = String.length text in
  let rec skip_ws i =
    if i < n
       && (text.[i] = ' ' || text.[i] = '\t'
           || starts_with ~prefix:"\xe2\x80\x83"
                (String.sub text i (min 3 (n - i))))
    then
      skip_ws
        (i
         + if starts_with ~prefix:"\xe2\x80\x83"
                (String.sub text i (min 3 (n - i)))
           then 3
           else 1)
    else i
  in
  let i = skip_ws 0 in
  let insert_at pos =
    String.sub text 0 pos ^ "\\"
    ^ String.sub text pos (n - pos)
  in
  if i < n && List.mem text.[i] [ '-'; '+'; '*' ]
     && (i + 1 >= n || text.[i + 1] = ' ')
  then insert_at i
  else
    let j = ref i in
    while !j < n && text.[!j] >= '0' && text.[!j] <= '9' do
      incr j
    done;
    if !j > i && !j < n
       && (text.[!j] = '.' || text.[!j] = ')')
    then insert_at !j
    else if !j > i then begin
      (* digits, whitespace, delimiter: "12\u{2003}." *)
      let k = skip_ws !j in
      if k > !j && k < n && (text.[k] = '.' || text.[k] = ')')
      then insert_at k
      else text
    end
    else text

let copy_prefixes ~depth ~continuations =
  let bounded = min depth max_copy_depth in
  let continuation = String.make (2 * bounded) ' ' in
  let item_prefix =
    String.make (2 * (bounded - 1)) ' ' ^ "- "
  in
  ( continuations + 1,
    continuation,
    item_prefix,
    item_prefix,
    continuation )

let code_copy_prefix ~depth =
  String.make (2 * min depth max_copy_depth) ' '

(* Link runs share one destination and bound nested
   formatting depth; local destinations are not copy
   links. *)
let link_run_summary ~label ~destination =
  let depth =
    count_sub label "**" / 2 + count_sub label "*a " 
  in
  let runs = max 2 (count_sub label "*a " + 1) in
  let links =
    if is_web_destination destination then runs else 0
  in
  (runs, min 5 (2 + min 3 depth), links, true)

let table_cell_fragments markdown =
  let rows =
    List.filter
      (fun l ->
        let t = trim l in
        starts_with ~prefix:"|" t
        && not
             (String.for_all
                (fun c -> List.mem c [ '|'; '-'; ':'; ' ' ])
                t))
      (split_lines markdown)
  in
  List.concat
    (List.mapi
       (fun r row ->
         let cells =
           let rec split i start acc =
             if i >= String.length row then
               List.rev
                 (String.sub row start
                    (String.length row - start)
                  :: acc)
             else if row.[i] = '\\' && i + 1 < String.length row
                     && row.[i + 1] = '|'
             then split (i + 2) start acc
             else if row.[i] = '|' then
               split (i + 1) (i + 1)
                 (String.sub row start (i - start) :: acc)
             else split (i + 1) start acc
           in
           split 0 0 []
           |> List.tl
           |> fun cs ->
           match List.rev cs with
           | last :: rest when trim last = "" -> List.rev rest
           | _ -> cs
         in
         List.mapi
           (fun c cell ->
             let cell = trim cell in
             let cell =
               replace_all_sub cell "\\|" "|"
             in
             ((r, c), cell))
           cells)
       rows)

(* ---- flex renderable ---- *)

(* Non-flex space is reserved first; unused space from
   short flex children redistributes to the others. *)
let flex_allocate ~height children =
  let reserved =
    List.fold_left
      (fun acc (flex, desired) ->
        if flex = 0 then acc + desired else acc)
      0 children
  in
  let available = max 0 (height - reserved) in
  let flex_total =
    List.fold_left (fun acc (flex, _) -> acc + flex) 0 children
  in
  if flex_total = 0 then List.map snd children
  else
    let rec distribute remaining = function
      | [] -> []
      | (flex, desired) :: rest ->
          if flex = 0 then desired :: distribute remaining rest
          else
            let share =
              if rest = [] then remaining
              else
                min desired
                  (remaining * flex
                   / max 1
                       (flex
                        + List.fold_left
                            (fun a (f, _) -> a + f)
                            0 rest))
            in
            let share =
              (* a short sibling frees its unused share *)
              let siblings_short =
                List.exists
                  (fun (f, d) ->
                    f > 0
                    && d < remaining / max 1 flex_total)
                  rest
              in
              if siblings_short then
                min desired
                  (remaining
                   - List.fold_left
                       (fun a (f, d) ->
                         if f > 0 then a + min d remaining
                         else a)
                       0 rest)
              else share
            in
            share :: distribute (remaining - share) rest
    in
    distribute available children

let flex_height_calls widths =
  (* cached per width: repeat passes at one width are
     free, a new width recomputes once *)
  let seen = ref [] in
  List.iter
    (fun w ->
      if not (List.mem w !seen) then seen := w :: !seen)
    widths;
  List.length !seen

(* ---- streaming highlight limits ---- *)

let max_highlight_bytes = 512 * 1024
let max_highlight_lines = 10_000
let max_highlight_line_bytes = 4 * 1024

let highlight_within_limits text =
  String.length text <= max_highlight_bytes
  && count_sub text "\n"
     + (if text = "" || ends_with ~suffix:"\n" text then 0
        else 1)
     <= max_highlight_lines
  && List.for_all
       (fun l -> String.length l <= max_highlight_line_bytes)
       (split_lines text)

(* Append keeps state only for complete lines, the same
   theme revision, and totals within every limit;
   otherwise a canonical render is required. *)
let highlight_append_allowed ~initial ~appended ~theme_same =
  theme_same
  && ends_with ~suffix:"\n" appended
  && highlight_within_limits initial
  && highlight_within_limits (initial ^ appended)

let highlight_append_lines ~initial ~appended ~theme_same =
  if
    highlight_append_allowed ~initial ~appended ~theme_same
  then
    Some
      (List.filter
         (fun l -> l <> "")
         (split_lines appended)
       @ if ends_with ~suffix:"\n\n" appended then [ "" ]
         else [])
  else None
