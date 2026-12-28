(* Bash command syntax highlighting for exec cells and
   markdown bash fences.
   Upstream: codex-rs/tui/src/render/highlight.rs +
   exec_cell/render.rs (syntect bash grammar under the
   default catppuccin-mocha syntax theme; theme picker
   current entry). Syntect is reduced to a scanner with
   the same span categories the oracle esc frames show
   (differential fix round four, shellhl/mdturn frames):
   command word blue (137;180;250), flag dashes subtext
   (147;153;178) + flag letters maroon (235;160;172),
   operators teal (148;226;213), plain text
   (205;214;244), strings green (166;227;161) with the
   [$] of a variable pink (243;139;168) and the variable
   name in text color, comments subtext, numbers peach
   (250;179;135). All constants copied 1:1 from the
   oracle frame / catppuccin-mocha palette.
   ococ reuse: lib/tui_message.ml owns opencode code
   highlighting (different theme/scopes, not carried);
   span shape is Codex_style. *)

open Codex_style

let text_style = fg (Rgb (227, 234, 242)) default_style
let command_style = fg (Rgb (198, 153, 227)) default_style
let operator_style = fg (Rgb (233, 174, 126)) default_style
let string_style = fg (Rgb (145, 208, 118)) default_style
let variable_style = fg (Rgb (108, 184, 230)) default_style
let comment_style = fg (Rgb (141, 161, 185)) default_style
let flag_dash_style = comment_style
let flag_style = fg (Rgb (235, 160, 172)) default_style
let number_style = fg (Rgb (250, 179, 135)) default_style
let keyword_style = fg (Rgb (244, 173, 244)) default_style

let keywords =
  [ "if"; "then"; "else"; "elif"; "fi"; "for"; "while";
    "until"; "do"; "done"; "case"; "esac"; "function";
    "select"; "in"; "time"; "coproc"; "!" ]

let is_word_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '-' || c = '.'
  || c = '/' || c = ':' || c = '@' || c = '%' || c = '+'
  || c = ',' || c = '~' || c = '='

let is_name_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

(* Highlight one command line. [command_pos] tracks
   whether the next word is in command position (start
   of line or after |, &&, ||, ;, &, (, `). *)
let highlight_line line =
  let n = String.length line in
  let sub i j = String.sub line i (j - i) in
  (* variable at [$] position i: pink $, text name;
     returns (spans, next_i) *)
  let variable i =
    if i + 1 < n && line.[i + 1] = '{' then
      let j = ref (i + 2) in
      while !j < n && line.[!j] <> '}' do incr j done;
      let stop = min n (!j + 1) in
      ( [ span ~style:variable_style "$";
          span ~style:text_style (sub (i + 1) stop) ],
        stop )
    else if i + 1 < n && is_name_char line.[i + 1] then
      let j = ref (i + 1) in
      while !j < n && is_name_char line.[!j] do incr j done;
      ( [ span ~style:variable_style "$";
          span ~style:text_style (sub (i + 1) !j) ],
        !j )
    else ([ span ~style:variable_style "$" ], i + 1)
  in
  let rec go i command_pos acc =
    if i >= n then List.rev acc
    else
      match line.[i] with
      | ' ' | '\t' ->
          let j = ref i in
          while !j < n && (line.[!j] = ' ' || line.[!j] = '\t') do
            incr j
          done;
          (* oracle frame: the space before a flag takes
             the flag-dash subtext color *)
          let style =
            if
              (not command_pos) && !j < n && line.[!j] = '-'
              && !j + 1 < n && is_name_char line.[!j + 1]
            then flag_dash_style
            else text_style
          in
          go !j command_pos (span ~style (sub i !j) :: acc)
      | '#' when i = 0 || line.[i - 1] = ' ' || line.[i - 1] = '\t' ->
          List.rev
            (span ~style:comment_style (sub i n) :: acc)
      | ('"' | '\'') as q ->
          (* string: green, variables inside double quotes
             split pink/text (oracle frame) *)
          let rec scan j acc =
            if j >= n then (j, acc)
            else if line.[j] = q then (j + 1, acc)
            else if q = '"' && line.[j] = '$' then
              let spans, next = variable j in
              scan next (List.rev_append spans acc)
            else if line.[j] = '\\' && j + 1 < n then
              scan (j + 2)
                (span ~style:string_style (sub j (j + 2)) :: acc)
            else
              let k = ref j in
              while
                !k < n && line.[!k] <> q && line.[!k] <> '\\'
                && not (q = '"' && line.[!k] = '$')
              do
                incr k
              done;
              scan !k
                (span ~style:string_style (sub j !k) :: acc)
          in
          let stop, inner = scan (i + 1) [] in
          let spans =
            span ~style:string_style (String.make 1 q)
            :: List.rev inner
            @ (if stop > i + 1 && line.[stop - 1] = q then
                 [ span ~style:string_style
                     (String.make 1 q) ]
               else [])
          in
          go stop false (List.rev_append spans acc)
      | '$' ->
          let spans, next = variable i in
          go next false (List.rev_append spans acc)
      | '|' | '&' | ';' | '(' | ')' | '<' | '>' | '`' ->
          let j =
            if
              i + 1 < n
              && ((line.[i] = '|' && line.[i + 1] = '|')
                  || (line.[i] = '&' && line.[i + 1] = '&')
                  || (line.[i] = '>' && line.[i + 1] = '>'))
            then i + 2
            else i + 1
          in
          go j true
            (span ~style:operator_style (sub i j) :: acc)
      | '-' when not command_pos ->
          (* flag: dashes subtext, letters maroon *)
          let j = ref i in
          while !j < n && line.[!j] = '-' do incr j done;
          let k = ref !j in
          while !k < n && is_name_char line.[!k] do incr k done;
          if !k = !j then
            go !j false
              (span ~style:operator_style (sub i !j) :: acc)
          else
            go !k false
              (span ~style:flag_style (sub !j !k)
               :: span ~style:flag_dash_style (sub i !j)
               :: acc)
      | c when is_word_char c ->
          let j = ref i in
          while !j < n && is_word_char line.[!j] do incr j done;
          let word = sub i !j in
          let is_number =
            String.for_all
              (fun ch ->
                (ch >= '0' && ch <= '9') || ch = '.')
              word
            && word <> "." && word <> ".."
          in
          let style =
            if List.mem word keywords then keyword_style
            else if command_pos then command_style
            else if is_number then number_style
            else text_style
          in
          let next_command =
            List.mem word [ "then"; "do"; "else"; "elif" ]
          in
          go !j next_command (span ~style word :: acc)
      | _ ->
          go (i + 1) command_pos
            (span ~style:text_style (sub i (i + 1)) :: acc)
  in
  (* merge adjacent same-style spans for frame parity *)
  go 0 true []
  |> List.fold_left
       (fun acc s ->
         match acc with
         | prev :: rest when prev.style = s.style ->
             { prev with text = prev.text ^ s.text } :: rest
         | _ -> s :: acc)
       []
  |> List.rev

let highlight_block lines = List.map highlight_line lines
