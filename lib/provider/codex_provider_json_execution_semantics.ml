(* Completeness deepening round 61 (2026-12-26):
   JSON value execution本体, semantic 1:1 at 52baeae.
   Upstream provider crates parse and emit serde_json::Value
   everywhere (codex-api SSE payloads and request bodies,
   login token responses, models catalog, backend-client);
   several workspace crates enable arbitrary_precision, so a
   parsed number keeps its raw spelling.  Earlier rounds
   transcribed Codex_json as a shaping layer; this module
   executes it the way serde_json drives it: the strict
   number grammar, string escapes with surrogate-pair rules,
   raw control-character and UTF-8 validation, the default
   128-container recursion limit, whitespace and trailing
   input rules, ryu float spelling, compact/pretty/ASCII
   printing and duplicate-key lookup.  Overlap registered
   only: shaping from Codex_json; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module J = Codex_json

let registry =
  [
    "number grammar integers and zero";
    "number grammar fraction exponent forms";
    "number leading zeros rejected";
    "number bare minus rejected";
    "number trailing decimal point rejected";
    "number empty exponent rejected";
    "number plus sign and bare fraction rejected";
    "number raw spelling retained";
    "number big integer spelling retained";
    "literals true false null";
    "literal prefixes and case rejected";
    "whitespace set space tab lf cr only";
    "trailing characters rejected";
    "empty and whitespace only rejected";
    "string escapes all short forms";
    "string unicode escape bmp";
    "string surrogate pair astral";
    "string lone high surrogate rejected";
    "string lone low surrogate rejected";
    "string high surrogate wrong pair rejected";
    "string hex escape strict digits";
    "string raw control character rejected";
    "string raw utf8 multibyte accepted";
    "string invalid utf8 rejected";
    "string overlong utf8 rejected";
    "string utf8 surrogate bytes rejected";
    "string unterminated rejected";
    "string invalid escape rejected";
    "array object nesting and empties";
    "array trailing comma rejected";
    "object trailing comma rejected";
    "object unquoted key rejected";
    "object missing colon comma rejected";
    "recursion limit 128 containers accepted";
    "recursion limit 129 containers rejected";
    "duplicate keys lookup last wins";
    "duplicate keys fields preserved for struct decode";
    "object field order preserved on print";
    "compact print escapes and slash";
    "compact print control unicode escape";
    "pretty print nested two space";
    "pretty print empty containers inline";
    "pretty print float respelling";
    "ascii print bmp and astral escapes";
    "ascii print controls and del";
    "float spelling integral keeps point zero";
    "float spelling exponent thresholds";
    "float spelling negative zero";
    "float spelling shortest roundtrip";
    "get accessors typed strict";
    "roundtrip generated values stable";
  ]

let registry_count = List.length registry

let parses_to text expected =
  match J.of_string text with Ok v -> v = expected | Error _ -> false

let rejects text =
  match J.of_string text with Ok _ -> false | Error _ -> true

let nest n =
  String.make n '[' ^ String.make n ']'

let production_agrees () =
  registry_count = 51
  (* number grammar *)
  && parses_to "0" (J.Num "0")
  && parses_to "-0" (J.Num "-0")
  && parses_to "123456789" (J.Num "123456789")
  && parses_to "-42" (J.Num "-42")
  && parses_to "1.5" (J.Num "1.5")
  && parses_to "1e2" (J.Num "1e2")
  && parses_to "1E+2" (J.Num "1E+2")
  && parses_to "-2.5e-10" (J.Num "-2.5e-10")
  && parses_to "0.0e0" (J.Num "0.0e0")
  && List.for_all rejects
       [
         "01"; "-01"; "00"; "-"; "1."; "1.e5"; "1e"; "1e+"; "1e-";
         "+1"; ".5"; "-.5"; "0x10"; "1_000"; "NaN"; "Infinity";
         "-Infinity";
       ]
  (* arbitrary_precision spelling retention *)
  && parses_to "1.50" (J.Num "1.50")
  && parses_to "123456789012345678901234567890"
       (J.Num "123456789012345678901234567890")
  && (match J.of_string "1.50" with
     | Ok v -> J.to_string v = "1.50"
     | Error _ -> false)
  (* literals and whitespace *)
  && parses_to "true" (J.Bool true)
  && parses_to "false" (J.Bool false)
  && parses_to "null" J.Null
  && List.for_all rejects [ "tru"; "truex"; "True"; "nul"; "nulll"; "fals" ]
  && parses_to " \t\r\n [ 1 ,\t2 ] \n"
       (J.Arr [ J.Num "1"; J.Num "2" ])
  && List.for_all rejects
       [ "\x0b1"; "\x0c1"; "\xEF\xBB\xBF1"; "1 2"; "1]"; "{}x"; ""; "  " ]
  (* strings *)
  && parses_to "\"a\\\"b\\\\c\\/d\\be\\ff\\ng\\rh\\ti\""
       (J.Str "a\"b\\c/d\be\012f\ng\rh\ti")
  && parses_to "\"\\u0041\\u00e9\\u4e2d\""
       (J.Str "A\xc3\xa9\xe4\xb8\xad")
  && parses_to "\"\\ud83d\\ude00\"" (J.Str "\xf0\x9f\x98\x80")
  && parses_to "\"\\uD83D\\uDE00\"" (J.Str "\xf0\x9f\x98\x80")
  && List.for_all rejects
       [
         "\"\\ud83d\"";
         "\"\\ud83d\\u0041\"";
         "\"\\ud83dx\"";
         "\"\\ude00\"";
         "\"\\u12_4\"";
         "\"\\u12g4\"";
         "\"\\u123\"";
         "\"a\x01b\"";
         "\"a\nb\"";
         "\"a\tb\"";
         "\"\xff\"";
         "\"\xc0\x80\"";
         "\"\xed\xa0\x80\"";
         "\"\xf4\x90\x80\x80\"";
         "\"\xe4\xb8\"";
         "\"abc";
         "\"\\x\"";
         "\"\\";
       ]
  && parses_to "\"\xc3\xa9\xe4\xb8\xad\xf0\x9f\x98\x80\""
       (J.Str "\xc3\xa9\xe4\xb8\xad\xf0\x9f\x98\x80")
  (* containers *)
  && parses_to "[]" (J.Arr [])
  && parses_to "{}" (J.Obj [])
  && parses_to "{\"a\":[1,{\"b\":null}],\"c\":{}}"
       (J.Obj
          [
            ("a", J.Arr [ J.Num "1"; J.Obj [ ("b", J.Null) ] ]);
            ("c", J.Obj []);
          ])
  && List.for_all rejects
       [
         "[1,]"; "{\"a\":1,}"; "{a:1}"; "{\"a\" 1}"; "{\"a\":1 \"b\":2}";
         "[1 2]"; "[,"; "{,"; "["; "{"; "]"; "}";
       ]
  (* recursion limit *)
  && (match J.of_string (nest 128) with Ok _ -> true | Error _ -> false)
  && rejects (nest 129)
  && rejects (nest 10000)
  (* duplicate keys: Value lookup is last-wins, the field
     list stays intact so struct decoders can still reject
     duplicate known fields as upstream serde derive does *)
  && (match J.of_string "{\"a\":1,\"b\":2,\"a\":3}" with
     | Ok (J.Obj fields as v) ->
         List.length fields = 3 && J.get "a" v = Some (J.Num "3")
     | _ -> false)
  (* printing *)
  && J.to_string
       (J.Obj [ ("b", J.Num "1"); ("a", J.Str "x/y\"z\\") ])
     = "{\"b\":1,\"a\":\"x/y\\\"z\\\\\"}"
  && J.to_string (J.Str "a\x01\x1fb") = "\"a\\u0001\\u001fb\""
  && J.to_string (J.Str "\xc3\xa9") = "\"\xc3\xa9\""
  && J.to_string_pretty
       (J.Obj
          [
            ("a", J.Arr [ J.Num "1"; J.Obj [ ("b", J.Bool true) ] ]);
            ("c", J.Arr []);
            ("d", J.Obj []);
          ])
     = "{\n  \"a\": [\n    1,\n    {\n      \"b\": true\n    }\n  ],\n  \
        \"c\": [],\n  \"d\": {}\n}"
  && J.to_string_pretty (J.Obj [ ("a", J.Num "1e2") ])
     = "{\n  \"a\": 100.0\n}"
  && J.to_string_pretty (J.Arr []) = "[]"
  && J.to_ascii_string (J.Str "a\xc3\xa9\xf0\x9f\x98\x80")
     = "\"a\\u00e9\\ud83d\\ude00\""
  && J.to_ascii_string (J.Str "\x01\x7f") = "\"\\u0001\x7f\""
  (* ryu float spelling *)
  && J.float_to_string 0.0 = "0.0"
  && J.float_to_string (-0.0) = "-0.0"
  && J.float_to_string 1.0 = "1.0"
  && J.float_to_string 100.0 = "100.0"
  && J.float_to_string 1.5 = "1.5"
  && J.float_to_string 0.000001 = "0.000001"
  && J.float_to_string 1.5e-7 = "1.5e-7"
  && J.float_to_string 1e20 = "100000000000000000000.0"
  && J.float_to_string 1e21 = "1e21"
  && J.float_to_string (-2.5e21) = "-2.5e21"
  && List.for_all
       (fun f -> float_of_string (J.float_to_string f) = f)
       [ 0.1; 1.0 /. 3.0; 123456.789; 5e-324; 1.7976931348623157e308 ]
  (* accessors *)
  && (let v =
        J.Obj
          [
            ("s", J.Str "x");
            ("b", J.Bool true);
            ("i", J.Num "42");
            ("f", J.Num "1e2");
            ("l", J.Arr [ J.Null ]);
          ]
      in
      J.get_string "s" v = Some "x"
      && J.get_string "i" v = None
      && J.get_bool "b" v = Some true
      && J.get_int "i" v = Some 42
      && J.get_int "f" v = None
      && J.get_int64 "i" v = Some 42L
      && J.get_list "l" v = Some [ J.Null ]
      && J.get "missing" v = None
      && J.get "s" (J.Arr []) = None)
  (* roundtrip over generated shapes *)
  && List.for_all
       (fun v ->
         match J.of_string (J.to_string v) with
         | Ok v' -> v' = v
         | Error _ -> false)
       [
         J.Null;
         J.Bool false;
         J.Num "-0.5e+10";
         J.Str "tab\tnewline\n\xc3\xa9";
         J.Arr [ J.Arr []; J.Obj [ ("k", J.Arr [ J.Num "1" ]) ] ];
         J.Obj [ ("", J.Str ""); ("a", J.Obj []) ];
       ]
