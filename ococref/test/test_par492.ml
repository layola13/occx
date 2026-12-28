(* par492: transcript/tool rendering rescan vs opencode v2.6.6
   (read as text only: routes/session/index.tsx WebSearch +
   util/tool-display.ts webSearchProviderName).

   Gap fixed: webSearchProviderName is
   `${provider[0].toUpperCase()}${provider.slice(1)}` -- the JS
   Unicode uppercase of the first UTF-16 unit.  ococ's hand table
   covered Latin/Greek/Cyrillic/Armenian/Georgian/Cherokee/Coptic/
   Glagolitic and the multi-code-point specials, but whole blocks
   whose uppercase is the inverse of a simple lowercase mapping
   fell through unchanged: Greek Extended (ἀ -> Ἀ, ὰ -> Ὰ),
   Latin Extended-B (ƀ -> Ƀ), Latin Extended-D (ꜳ -> Ꜳ), IPA
   (ɑ -> Ɑ), archaic Greek (ͻ -> Ͻ, ϳ -> Ϳ), Roman numerals
   (ⅰ -> Ⅰ), circled letters (ⓐ -> Ⓐ), and the full mappings
   ǰ -> J + combining caron, ŉ -> ʼN, ẚ -> Aʾ.  A websearch row
   for such a provider read "Web Search via ἀbc" where the
   original reads "Web Search via Ἀbc".  The fallback now uses
   the inverse simple-lowercase table (Fuzzy.uppercase_cp) for a
   BMP first character; an astral first character still stays as
   typed, because provider[0] is one UTF-16 unit (a lone
   surrogate, which toUpperCase leaves alone). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par492: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let name provider = Tui_message.web_search_provider_name (Some provider)

let () =
  (* blocks that fell through the hand table *)
  check "greek extended" (name "\u{1f00}bc" = "\u{1f08}bc");
  check "greek extended tonos" (name "\u{1f70}bc" = "\u{1fba}bc");
  check "greek extended oxia" (name "\u{1f73}bc" = "\u{1fc9}bc");
  check "latin extended-b" (name "\u{180}bc" = "\u{243}bc");
  check "latin extended-b pair" (name "\u{1a1}bc" = "\u{1a0}bc");
  check "latin extended-d" (name "\u{a733}bc" = "\u{a732}bc");
  check "ipa alpha" (name "\u{251}bc" = "\u{2c6d}bc");
  check "archaic greek" (name "\u{37b}bc" = "\u{3fd}bc");
  check "greek yot" (name "\u{3f3}bc" = "\u{37f}bc");
  check "cyrillic pair" (name "\u{461}bc" = "\u{460}bc");
  check "roman numeral" (name "\u{2170}bc" = "\u{2160}bc");
  check "circled letter" (name "\u{24d0}bc" = "\u{24b6}bc");
  (* full mappings with no single-code-point uppercase *)
  check "j caron" (name "\u{1f0}bc" = "J\u{30c}bc");
  check "n apostrophe" (name "\u{149}bc" = "\u{2bc}Nbc");
  check "a ring half" (name "\u{1e9a}bc" = "A\u{2be}bc");
  check "h line below" (name "\u{1e96}bc" = "H\u{331}bc");
  check "upsilon psili" (name "\u{1f50}bc" = "\u{3a5}\u{313}bc");
  check "alpha oxia ypogegrammeni"
    (name "\u{1fb4}bc" = "\u{386}\u{399}bc");
  check "alpha perispomeni" (name "\u{1fb6}bc" = "\u{391}\u{342}bc");
  check "alpha prosgegrammeni titlecase"
    (name "\u{1fbc}bc" = "\u{391}\u{399}bc");
  check "rho psili" (name "\u{1fe4}bc" = "\u{3a1}\u{313}bc");
  (* already-covered behaviour stays *)
  check "plain" (name "exa" = "Exa");
  check "opencode" (name "opencode" = "OpenCode");
  check "sharp s" (name "\u{df}eta" = "SSeta");
  check "final sigma" (name "\u{3c2}bc" = "\u{3a3}bc");
  check "digraph" (name "\u{1f3}bc" = "\u{1f1}bc");
  check "ypogegrammeni" (name "\u{1f80}bc" = "\u{1f08}\u{399}bc");
  check "astral stays" (name "\u{10428}bc" = "\u{10428}bc");
  check "empty" (name "" = "");
  check "none" (Tui_message.web_search_provider_name None = "");
  (* an uppercase or uncased first character is not remapped to
     some other character whose lowercase it happens to be *)
  check "capital stays" (name "Exa" = "Exa");
  check "kelvin stays" (name "\u{212a}bc" = "\u{212a}bc");
  check "ohm stays" (name "\u{2126}bc" = "\u{2126}bc");
  check "digit stays" (name "3bc" = "3bc")

(* the websearch tool row itself *)
let () =
  let part =
    Message.Tool
      {
        id = "tool-1";
        name = "websearch";
        executed = None;
        native = None;
        state =
          Message.Completed
            {
              input = [ ("query", Message.String "q") ];
              content = [];
              metadata =
                Some [ ("provider", Message.String "\u{1f00}bc") ];
            };
        time_created = 0L;
        time_ran = None;
        time_completed = None;
      }
  in
  let text =
    String.concat "\n"
      (Tui_message.tool_part_lines ~color:false ~width:80 part)
  in
  check "websearch row provider"
    (contains text "Web Search via \u{1f08}bc \"q\"")
