(* par320: transcript/tool/markdown rescan vs opencode v2.6.6 TS TUI
   (routes/session/index.tsx parseApplyPatchFiles; CommonMark HTML
   blocks as rendered by the native markdown in message-parts.tsx;
   read as text only).

   Gaps fixed:
   - parseApplyPatchFiles drops a file when !type || !relativePath
     || !filePath: empty strings are falsy there (the ?? fallbacks
     keep them, so type="" beside status="added" and file="" beside
     a relativePath still drop), while patch=""/counts 0 render.
     This corrects par316's reading of that guard as
     undefined-only.
   - CommonMark HTML block type 1 (pre/script/style/textarea)
     requires whitespace, '>' or end of line after the tag name:
     <prefix>/<scriptx>/</prex> are not HTML blocks and must not
     swallow the rest of the message waiting for a closing tag.
   - HTML block type 6 tag list includes <search>. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par320: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let join = String.concat "\n"
let str k v = (k, Message.String v)

let tool ?(id = "tool-1") name state =
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state;
      time_created = 0L;
      time_ran = None;
      time_completed = None;
    }

let completed ?metadata ?(content = []) input =
  Message.Completed { input; content; metadata }

let patch_text files =
  join
    (Tui_message.tool_part_lines ~color:false ~width:80
       (tool "apply_patch"
          (completed
             ~metadata:[ ("files", Message.Array files) ]
             [ str "patchText" "*** Update File: a.ml" ])))

let file fields =
  Message.Object
    (fields
    @ [
        str "patch" "@@ -1 +1 @@\n-a\n+b";
        ("additions", Message.Int 1);
        ("deletions", Message.Int 1);
      ])

(* --- parseApplyPatchFiles: empty type/path/filePath drop --- *)
let () =
  let text =
    patch_text
      [ file [ str "type" ""; str "relativePath" "a.ml"; str "filePath" "a.ml" ] ]
  in
  check "empty type drops to patching fallback"
    (contains text "Patching" && not (contains text "← Patched"));
  (* type="" is kept by ?? over the status fallback, then dropped *)
  let text =
    patch_text
      [
        file
          [
            str "type" "";
            str "status" "added";
            str "relativePath" "a.ml";
            str "filePath" "a.ml";
          ];
      ]
  in
  check "empty type beside status still drops"
    (contains text "Patching" && not (contains text "# Created"));
  (* file="" is kept by ?? over relativePath, then dropped *)
  let text =
    patch_text
      [
        file
          [
            str "type" "update";
            str "file" "";
            str "relativePath" "a.ml";
            str "filePath" "a.ml";
          ];
      ]
  in
  check "empty file beside relativePath still drops"
    (contains text "Patching" && not (contains text "← Patched"));
  let text =
    patch_text
      [
        file
          [ str "type" "update"; str "relativePath" "a.ml"; str "filePath" "" ];
      ]
  in
  check "empty filePath drops"
    (contains text "Patching" && not (contains text "← Patched"));
  (* a well-formed file still renders its patched block *)
  let text =
    patch_text
      [
        file
          [ str "type" "update"; str "relativePath" "a.ml"; str "filePath" "a.ml" ];
      ]
  in
  check "well-formed file renders patched block"
    (contains text "← Patched a.ml" && not (contains text "Patching"));
  (* status-derived type still renders *)
  let text =
    patch_text
      [
        file
          [ str "status" "added"; str "relativePath" "a.ml"; str "filePath" "a.ml" ];
      ]
  in
  check "status-derived type renders created block"
    (contains text "# Created a.ml")

(* --- CommonMark HTML block type 1 tag-name boundary --- *)
let () =
  let md text = join (Tui_message.markdown_lines ~color:false ~width:60 text) in
  let text = md "<prefix>\n\nhello **world**\n" in
  check "prefix is not a pre block"
    (contains text "hello world" && not (contains text "**world**"));
  let text = md "<scriptx>\n\nhello **world**\n" in
  check "scriptx is not a script block"
    (contains text "hello world" && not (contains text "**world**"));
  let text = md "</prex>\n\nhello **world**\n" in
  check "closing prex is not a pre block"
    (contains text "hello world" && not (contains text "**world**"));
  let text = md "<pre>\n**raw**\n</pre>\n\nhello **world**\n" in
  check "real pre block stays verbatim"
    (contains text "**raw**" && contains text "hello world");
  let text = md "<pre class=\"x\">\n**raw**\n</pre>\n" in
  check "pre with attributes stays verbatim" (contains text "**raw**")

(* --- CommonMark HTML block type 6 includes <search> --- *)
let () =
  let md text = join (Tui_message.markdown_lines ~color:false ~width:60 text) in
  let text = md "<search>\n**raw**\n\nhello **world**\n" in
  check "search is a type-6 html block"
    (contains text "**raw**" && contains text "hello world");
  let text = md "<div>\n**raw**\n\nhello **world**\n" in
  check "div type-6 block unchanged"
    (contains text "**raw**" && contains text "hello world")
