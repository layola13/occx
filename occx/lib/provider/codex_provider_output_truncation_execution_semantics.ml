(* Completeness deepening round 59 (2026-12-25):
   utils/output-truncation execution本体, semantic 1:1 at
   52baeae.  Earlier rounds transcribed output-truncation/
   src/lib.rs as budgeting helpers over supplied items
   (Codex_output_truncation_budget); this module executes
   the layer that shaping left as registered checks — the
   ErrorContextBudget charged across successive errors,
   the mixed-item budgeting core driven item by item with
   boundary remapping through truncation edits, the
   text-only merge with join-offset boundary shifts, and
   the MCP preview loop (plain vs rich preview, auth-
   challenge stripping, resource-link half-budget
   admission, escape-driven preview rescaling) over
   serialized results.  Overlap registered only: shaping
   from Codex_output_truncation_budget,
   Codex_string_truncation and Codex_json; nothing
   replaced.  DEMO web_search/default tool supply and the
   permissions bridge are untouched.  ococ overlap
   unchanged. *)

module J = Codex_json
module B = Codex_output_truncation_budget

let registry =
  [
    "error budget charges prefix only successive";
    "error budget detail cap before total cap";
    "error budget char boundary floor leftover";
    "error budget exhausted returns empty";
    "allowance ceil bytes and tokens";
    "policy mul zero negative nan infinite";
    "policy byte token budget conversions";
    "policy from config mode arms";
    "formatted bytes below placeholder marker";
    "formatted tokens below placeholder marker";
    "formatted under limit original";
    "formatted header line count trailing newline";
    "formatted header line count crlf";
    "truncate text bytes middle chars";
    "truncate text tokens plan marker";
    "truncate text tokens under plan unchanged";
    "items budget order text charged bytes";
    "items empty text dropped uncharged";
    "items zero budget omission notice";
    "items oversized text snippet then budget zero";
    "items image encrypted preserved uncharged";
    "items audio token charge fits and omits";
    "items audio bytes policy converts charge";
    "items omission notices text before audio";
    "items tokens cost approx count";
    "measured charge metadata retained kept";
    "measured truncated emit zero default metadata";
    "measured omission emit default metadata";
    "boundaries normalize clamp floor monotonic";
    "boundaries normalize non text offset zero";
    "boundaries mixed remap through edit";
    "boundaries end before omission notice";
    "boundaries formatted merge join offset header";
    "boundaries formatted zero stays before header";
    "boundaries formatted after last item merged end";
    "formatted text only merge single newline";
    "formatted empty first item no separator";
    "formatted within budget items unchanged";
    "formatted non text routes mixed core";
    "payload text body truncated success kept";
    "payload items body budgeted success kept";
    "mcp small result borrowed";
    "mcp large result compacted fits budget";
    "mcp auth challenge stripped from preview";
    "mcp plain output preview recognizable";
    "mcp rich result serialized preview";
    "mcp error result no plain preview";
    "mcp resource link half budget admission";
    "mcp resource link non string uri rejected";
    "mcp preview escape rescaling fits";
    "mcp serialized number respelling";
    "mcp plain output text gate arms";
    "mcp without auth challenge arms";
    "approx i64 non positive zero";
    "approx i64 ceil division";
    "approx i64 full range above ocaml int";
  ]

let registry_count = List.length registry

let text_item text = B.Input_text text
let no_audio _ = 0

let mcp_result content structured is_error meta =
  {
    B.result_content = content;
    B.result_structured_content = structured;
    B.result_is_error = is_error;
    B.result_meta = meta;
  }

let preview_text result =
  match result.B.result_content with
  | block :: _ -> J.get_string "text" block
  | [] -> None

let contains haystack needle =
  Codex_assistant_stream_parsing.find_substring haystack needle <> None

let production_agrees () =
  registry_count = 56
  && (let budget = B.error_context_budget_default () in
      let first = B.error_context_budget_take budget (String.make 300 'a') in
      let second = B.error_context_budget_take budget (String.make 300 'b') in
      let third = B.error_context_budget_take budget "ccc" in
      String.length first = 256 && String.length second = 256
      && third = "" && budget.B.remaining_bytes = 0)
  && (let budget = B.error_context_budget_default () in
      let taken = B.error_context_budget_take budget (String.make 100 'a') in
      String.length taken = 100 && budget.B.remaining_bytes = 412)
  && (let budget = B.error_context_budget_default () in
      let error = String.make 255 'a' ^ "\xc3\xa9" ^ String.make 100 'b' in
      let taken = B.error_context_budget_take budget error in
      String.length taken = 255 && budget.B.remaining_bytes = 257)
  && B.with_serialization_allowance (B.Bytes 100) = B.Bytes 120
  && B.with_serialization_allowance (B.Tokens 3) = B.Tokens 4
  && B.truncation_policy_mul (B.Bytes 100) 0.0 = B.Bytes 0
  && B.truncation_policy_mul (B.Bytes 100) (-1.5) = B.Bytes 0
  && B.truncation_policy_mul (B.Tokens 100) nan = B.Tokens 0
  && B.truncation_policy_mul (B.Bytes 100) infinity = B.Bytes max_int
  && B.truncation_policy_byte_budget (B.Tokens 10) = 40
  && B.truncation_policy_byte_budget (B.Bytes 7) = 7
  && B.truncation_policy_token_budget (B.Bytes 41) = 11
  && B.truncation_policy_token_budget (B.Tokens 9) = 9
  && B.truncation_policy_of_config B.Truncation_mode_bytes 5 = B.Bytes 5
  && B.truncation_policy_of_config B.Truncation_mode_tokens 5 = B.Tokens 5
  && B.formatted_truncate_text "example output" (B.Bytes 1)
     = "Warning: truncated output (original token count: 4)\n\
        Total output lines: 1\n\n\
        \xe2\x80\xa613 chars truncated\xe2\x80\xa6t"
  && B.formatted_truncate_text "example output" (B.Tokens 1)
     = "Warning: truncated output (original token count: 4)\n\
        Total output lines: 1\n\n\
        ex\xe2\x80\xa63 tokens truncated\xe2\x80\xa6ut"
  && B.formatted_truncate_text "example output" (B.Tokens 10)
     = "example output"
  && B.formatted_truncate_text "example output" (B.Bytes 20)
     = "example output"
  && B.formatted_truncate_text "a\nb\n" (B.Bytes 1)
     = "Warning: truncated output (original token count: 1)\n\
        Total output lines: 2\n\n\
        \xe2\x80\xa63 chars truncated\xe2\x80\xa6\n"
  && contains
       (B.formatted_truncate_text "a\r\nb\r\n" (B.Bytes 1))
       "Total output lines: 2\n"
  && B.truncate_text "abcdefghij" (B.Bytes 4)
     = "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij"
  && B.truncate_text "example output" (B.Tokens 1)
     = "ex\xe2\x80\xa63 tokens truncated\xe2\x80\xa6ut"
  && B.truncate_text "short" (B.Tokens 10) = "short"
  && B.truncate_function_output_items_with_policy
       [ text_item "aaaa"; text_item "bbbb" ]
       (B.Bytes 4) no_audio
     = [ text_item "aaaa"; text_item "[omitted 1 text items ...]" ]
  && B.truncate_function_output_items_with_policy
       [ text_item ""; text_item "ab" ]
       (B.Bytes 2) no_audio
     = [ text_item "ab" ]
  && B.truncate_function_output_items_with_policy
       [ text_item "abcd" ] (B.Bytes 0) no_audio
     = [ text_item "[omitted 1 text items ...]" ]
  && (let out =
        B.truncate_function_output_items_with_policy
          [ text_item "abcdefghij"; text_item "kl" ]
          (B.Bytes 4) no_audio
      in
      out
      = [
          text_item "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij";
          text_item "[omitted 1 text items ...]";
        ])
  && B.truncate_function_output_items_with_policy
       [
         B.Input_image (J.Obj [ ("type", J.Str "input_image") ]);
         B.Encrypted_content "blob";
         text_item "abcd";
       ]
       (B.Bytes 0) no_audio
     = [
         B.Input_image (J.Obj [ ("type", J.Str "input_image") ]);
         B.Encrypted_content "blob";
         text_item "[omitted 1 text items ...]";
       ]
  && B.truncate_function_output_items_with_policy
       [ B.Input_audio (J.Obj []); B.Input_audio (J.Obj []) ]
       (B.Tokens 10) (fun _ -> 6)
     = [
         B.Input_audio (J.Obj []);
         text_item "[omitted 1 audio items ...]";
       ]
  && B.truncate_function_output_items_with_policy
       [ B.Input_audio (J.Obj []) ]
       (B.Bytes 23) (fun _ -> 6)
     = [ text_item "[omitted 1 audio items ...]" ]
  && B.truncate_function_output_items_with_policy
       [ B.Input_audio (J.Obj []) ]
       (B.Bytes 24) (fun _ -> 6)
     = [ B.Input_audio (J.Obj []) ]
  && B.truncate_function_output_items_with_policy
       [ B.Input_audio (J.Obj []); text_item "abcd" ]
       (B.Tokens 0) (fun _ -> 1)
     = [
         text_item "[omitted 1 text items ...]";
         text_item "[omitted 1 audio items ...]";
       ]
  && B.truncate_function_output_items_with_policy
       [ text_item "12345"; text_item "1234" ]
       (B.Tokens 2) no_audio
     = [ text_item "12345"; text_item "[omitted 1 text items ...]" ]
  && B.truncate_measured_tool_output
       [ (B.Input_audio (J.Obj []), 6); (text_item "ab", 0) ]
       (B.Tokens 10)
     = [ (B.Input_audio (J.Obj []), 6); (text_item "ab", 0) ]
  && (let out =
        B.truncate_measured_tool_output_with_metadata
          [
            (text_item "abcdefghij", 3, "meta-a");
            (text_item "kl", 0, "meta-b");
          ]
          (B.Bytes 4) "default"
      in
      out
      = [
          ( text_item "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij",
            0,
            "default" );
          (text_item "[omitted 1 text items ...]", 0, "default");
        ])
  && (let boundaries =
        [
          B.output_boundary 99 99;
          B.output_boundary 0 3;
          B.output_boundary 1 2;
        ]
      in
      B.normalize_boundaries [ text_item "a\xc3\xa9b" ] boundaries;
      List.map
        (fun b -> (b.B.boundary_item_index, b.B.boundary_text_offset))
        boundaries
      = [ (1, 0); (1, 0); (1, 0) ])
  && (let boundaries =
        [ B.output_boundary 0 5; B.output_boundary 1 3 ]
      in
      B.normalize_boundaries
        [ B.Input_image (J.Obj []); text_item "abcd" ]
        boundaries;
      List.map
        (fun b -> (b.B.boundary_item_index, b.B.boundary_text_offset))
        boundaries
      = [ (0, 0); (1, 3) ])
  (* Mixed boundaries remap through the token plan edit:
     "example output" at Tokens 1 keeps "ex" + marker + "ut";
     offset 2 is the kept-prefix edge, offset 10 lands after
     prefix + marker + surviving suffix offset. *)
  && (let boundaries =
        [ B.output_boundary 1 2; B.output_boundary 1 10 ]
      in
      let out =
        B.mixed_output_at_token_boundaries
          [ B.Input_image (J.Obj []); text_item "example output" ]
          1 no_audio boundaries
      in
      List.length out = 2
      && List.map
           (fun b -> (b.B.boundary_item_index, b.B.boundary_text_offset))
           boundaries
         = [
             (1, 2);
             ( 1,
               2
               + String.length "\xe2\x80\xa63 tokens truncated\xe2\x80\xa6"
               );
           ])
  && (let boundaries = [ B.output_boundary 2 0 ] in
      let out =
        B.mixed_output_at_token_boundaries
          [ text_item "aaaa"; text_item "bbbb" ]
          1 no_audio boundaries
      in
      out
      = [
          text_item "aaaa";
          text_item "[omitted 1 text items ...]";
        ]
      && List.map
           (fun b -> (b.B.boundary_item_index, b.B.boundary_text_offset))
           boundaries
         = [ (1, 0) ])
  && (let boundaries =
        [ B.output_boundary 0 0; B.output_boundary 1 2 ]
      in
      let out =
        B.formatted_output_at_token_boundaries
          [ text_item "example"; text_item "output here" ]
          1 no_audio boundaries
      in
      match out with
      | [ B.Input_text rendered ] ->
          let header_len =
            String.length
              "Warning: truncated output (original token count: 5)\n\
               Total output lines: 2\n\n"
          in
          contains rendered "Warning: truncated output"
          && List.map
               (fun b ->
                 (b.B.boundary_item_index, b.B.boundary_text_offset))
               boundaries
             = [
                 (0, 0);
                 ( 0,
                   header_len + 2
                   + String.length
                       "\xe2\x80\xa64 tokens truncated\xe2\x80\xa6" );
               ]
      | _ -> false)
  && (let boundaries = [ B.output_boundary 5 0 ] in
      let out =
        B.formatted_output_at_token_boundaries
          [ text_item "example output" ] 1 no_audio boundaries
      in
      match out with
      | [ B.Input_text rendered ] ->
          let header_len =
            String.length
              "Warning: truncated output (original token count: 4)\n\
               Total output lines: 1\n\n"
          in
          boundaries
          |> List.map (fun b ->
                 (b.B.boundary_item_index, b.B.boundary_text_offset))
          = [
              ( 0,
                header_len + 2
                + String.length
                    "\xe2\x80\xa63 tokens truncated\xe2\x80\xa6"
                + 2 );
            ]
          && String.length rendered
             = header_len + 2
               + String.length "\xe2\x80\xa63 tokens truncated\xe2\x80\xa6"
               + 2
      | _ -> false)
  && B.formatted_truncate_function_output_items_with_policy
       [ text_item (String.make 30 'a'); text_item (String.make 30 'b') ]
       (B.Bytes 10) no_audio
     |> (function
          | [ B.Input_text rendered ] ->
              contains rendered "Total output lines: 2\n"
          | _ -> false)
  && B.formatted_truncate_function_output_items_with_policy
       [ text_item ""; text_item (String.make 30 'b') ]
       (B.Bytes 10) no_audio
     |> (function
          | [ B.Input_text rendered ] ->
              contains rendered "Total output lines: 1\n"
          | _ -> false)
  && B.formatted_truncate_function_output_items_with_policy
       [ text_item ""; text_item "ab" ]
       (B.Bytes 10) no_audio
     = [ text_item ""; text_item "ab" ]
  && B.formatted_truncate_function_output_items_with_policy
       [ B.Input_image (J.Obj []); text_item ""; text_item "ab" ]
       (B.Bytes 10) no_audio
     = [ B.Input_image (J.Obj []); text_item "ab" ]
  && (let payload =
        {
          B.payload_body = B.Body_text "abcdefghij";
          B.payload_success = Some true;
        }
      in
      B.truncate_function_output_payload payload (B.Bytes 4) no_audio;
      payload.B.payload_body
      = B.Body_text "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij"
      && payload.B.payload_success = Some true)
  && (let payload =
        {
          B.payload_body =
            B.Body_content_items [ text_item "aaaa"; text_item "bbbb" ];
          B.payload_success = Some false;
        }
      in
      B.truncate_function_output_payload payload (B.Bytes 4) no_audio;
      payload.B.payload_body
      = B.Body_content_items
          [ text_item "aaaa"; text_item "[omitted 1 text items ...]" ]
      && payload.B.payload_success = Some false)
  && (let result =
        mcp_result
          [ J.Obj [ ("type", J.Str "text"); ("text", J.Str "hello") ] ]
          (Some (J.Obj [ ("x", J.Num "1") ]))
          (Some false)
          (Some (J.Obj [ ("k", J.Str "v") ]))
      in
      B.truncate_mcp_tool_result result 1024 = (result, false))
  && (let big = String.make 5000 'z' in
      let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str ("head\n" ^ big ^ "\ntail"));
              ];
          ]
          (Some (J.Obj [ ("x", J.Str big) ]))
          (Some true)
          (Some
             (J.Obj
                [
                  ("extra", J.Str ("meta-head" ^ big ^ "meta-tail"));
                  ( "mcp/www_authenticate",
                    J.Arr [ J.Str "Bearer <redacted>" ] );
                ]))
      in
      let truncated, replaced = B.truncate_mcp_tool_result result 1024 in
      replaced
      && truncated.B.result_structured_content = None
      && truncated.B.result_is_error = Some true
      && truncated.B.result_meta = None
      && String.length (B.call_tool_result_serialized truncated) <= 1024
      && (match preview_text truncated with
          | Some preview ->
              contains preview "head"
              && contains preview "chars truncated"
              && contains preview "meta-tail"
              && not (contains preview "www_authenticate")
          | None -> false)
      && snd (B.truncate_mcp_tool_result truncated 1024) = false)
  && (let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'a'));
              ];
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'b'));
              ];
          ]
          None None None
      in
      let truncated, replaced = B.truncate_mcp_tool_result result 512 in
      replaced
      && String.length (B.call_tool_result_serialized truncated) <= 512
      && (match preview_text truncated with
          | Some preview ->
              contains preview "Truncated tool output:\n"
              && not (contains preview "\"type\"")
          | None -> false))
  && (let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'a'));
              ];
          ]
          (Some (J.Obj [ ("x", J.Num "1") ]))
          None None
      in
      let truncated, _ = B.truncate_mcp_tool_result result 512 in
      match preview_text truncated with
      | Some preview -> contains preview "\"structuredContent\""
      | None -> false)
  && (let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'a'));
              ];
          ]
          None (Some true) None
      in
      let truncated, _ = B.truncate_mcp_tool_result result 512 in
      match preview_text truncated with
      | Some preview -> contains preview "\"isError\":true"
      | None -> false)
  && (let link uri =
        J.Obj
          [
            ("type", J.Str "resource_link");
            ("uri", J.Str uri);
            ("name", J.Str "doc");
          ]
      in
      let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'a'));
              ];
            link "https://example.invalid/a";
            link ("https://example.invalid/" ^ String.make 400 'u');
          ]
          None None None
      in
      let truncated, replaced = B.truncate_mcp_tool_result result 512 in
      replaced
      && String.length (B.call_tool_result_serialized truncated) <= 512
      && List.length truncated.B.result_content = 2
      && J.get_string "uri" (List.nth truncated.B.result_content 1)
         = Some "https://example.invalid/a")
  && (let result =
        mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str (String.make 5000 'a'));
              ];
            J.Obj
              [
                ("type", J.Str "resource_link");
                ("uri", J.Num "42");
              ];
          ]
          None None None
      in
      let truncated, _ = B.truncate_mcp_tool_result result 512 in
      List.length truncated.B.result_content = 1)
  && (let escapes = String.concat "" (List.init 2000 (fun _ -> "\"\\\n")) in
      let result =
        mcp_result
          [
            J.Obj
              [ ("type", J.Str "text"); ("text", J.Str escapes) ];
          ]
          (Some (J.Obj [ ("x", J.Num "1") ]))
          None None
      in
      let truncated, replaced = B.truncate_mcp_tool_result result 256 in
      replaced
      && String.length (B.call_tool_result_serialized truncated) <= 256)
  && B.call_tool_result_serialized
       (mcp_result
          [
            J.Obj
              [
                ("type", J.Str "text");
                ("text", J.Str "hi");
                ("n", J.Num "1e2");
                ("m", J.Num "-0");
                ("f", J.Num "1.50");
              ];
          ]
          None None None)
     = "{\"content\":[{\"type\":\"text\",\"text\":\"hi\",\"n\":100.0,\
        \"m\":0,\"f\":1.5}]}"
  && B.plain_output_text
       (J.Obj [ ("type", J.Str "text"); ("text", J.Str "hello") ])
     = Some "hello"
  && B.plain_output_text
       (J.Obj [ ("type", J.Str "text"); ("text", J.Str " {json}") ])
     = None
  && B.plain_output_text
       (J.Obj
          [
            ("type", J.Str "text");
            ("text", J.Str "\xef\xbb\xbf```code");
          ])
     = None
  && B.plain_output_text
       (J.Obj
          [
            ("type", J.Str "text");
            ("text", J.Str "hello");
            ("annotations", J.Obj []);
          ])
     = None
  && B.plain_output_text (J.Obj [ ("type", J.Str "image") ]) = None
  && (let with_challenge =
        mcp_result [] None None
          (Some
             (J.Obj
                [
                  ("mcp/www_authenticate", J.Str "Bearer x");
                  ("k", J.Str "v");
                ]))
      in
      let redacted, owned = B.without_auth_challenge with_challenge in
      owned
      && redacted.B.result_meta = Some (J.Obj [ ("k", J.Str "v") ])
      && snd (B.without_auth_challenge redacted) = false
      && snd
           (B.without_auth_challenge
              (mcp_result [] None None (Some (J.Str "meta"))))
         = false)
  && B.approx_tokens_from_byte_count_i64 0L = 0L
  && B.approx_tokens_from_byte_count_i64 (-5L) = 0L
  && B.approx_tokens_from_byte_count_i64 9L = 3L
  && B.approx_tokens_from_byte_count_i64 8L = 2L
  && B.approx_tokens_from_byte_count_i64 Int64.max_int
     = 2305843009213693952L
  && B.approx_tokens_from_byte_count_i64
       (Int64.of_int max_int)
     = Int64.div (Int64.add (Int64.of_int max_int) 3L) 4L
