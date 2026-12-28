(* Completeness deepening round 81 (2026-12-26): guardian
   assessment wire serde strictness execution本体, semantic
   1:1 at 52baeae.  Upstream shapes: ext/guardian-reviewer
   assessment.rs GuardianAssessmentPayload (risk_level /
   user_authorization / outcome / rationale Option fields,
   p_deny an untyped Value with #[serde(default)]) decoded
   by serde derive, first as strict JSON then as the
   outermost {...} slice of a prose wrapper; protocol
   GuardianRiskLevel / GuardianUserAuthorization /
   GuardianAssessmentOutcome lowercase enums; and codex-api
   guardian_assessment.rs parse_guardian_assessment over an
   already-parsed serde_json::Value metadata map.
   Earlier rounds left the payload decode fail-open:
   duplicated known fields resolved last-wins, so
   {"outcome":"deny","outcome":"allow"} allowed, a
   duplicated p_deny picked the later score, and a
   non-object payload decoded as empty claims, which also
   suppressed the prose-slice fallback for a non-object
   prefix before a real assessment object.  All fixed in
   Codex_guardian_call (duplicate known field and
   non-object payload are parse failures; p_deny now reads
   through Value::as_u64).  Upstream leniency is preserved
   where it exists: unknown fields (duplicated or not) are
   ignored, missing/null Option fields default, p_deny of
   any shape is ignored when no threshold is configured,
   a prose wrapper around one object is recovered, and the
   metadata assessment stays Value-map semantics, where
   duplicated keys collapse last-wins in all three copies
   (Codex_sse, Codex_api_endpoints and the census copy).
   Overlap registered only: those three metadata copies;
   nothing replaced.  DEMO web_search/default tool supply
   and the permissions bridge are untouched.  ococ overlap
   unchanged. *)

module G = Codex_guardian_call
module J = Codex_json
module S = Codex_sse
module AE = Codex_api_endpoints
module C = Codex_provider_api_guardian_timing_headers_execution_semantics

(* (risk_level, user_authorization, outcome, rationale) *)
let assess text threshold =
  match G.parse_guardian_assessment text threshold with
  | Ok a ->
      Some
        ( G.risk_level_to_string a.G.risk_level,
          G.user_authorization_to_string a.G.user_authorization,
          (match a.G.outcome with G.Allow -> "allow" | G.Deny -> "deny"),
          a.G.rationale )
  | Error _ -> None

let assess_err text threshold =
  match G.parse_guardian_assessment text threshold with
  | Ok _ -> None
  | Error e -> Some e

let plain text = assess text None
let scored text threshold = assess text (Some threshold)

let allow_default =
  Some
    ( "low",
      "unknown",
      "allow",
      "Auto-review returned a low-risk allow decision." )

let deny_default =
  Some
    ( "high",
      "unknown",
      "deny",
      "Auto-review returned a deny decision without a rationale." )

let scored_default p_deny outcome =
  Some
    ( "low",
      "unknown",
      outcome,
      Printf.sprintf
        "Guardian estimated a %d%% probability that policy requires denial."
        p_deny )

let nest depth =
  "{\"outcome\":\"allow\",\"x\":"
  ^ String.concat "" (List.init depth (fun _ -> "["))
  ^ "0"
  ^ String.concat "" (List.init depth (fun _ -> "]"))
  ^ "}"

(* ---------- A: unscored payload, enums, defaults ---------- *)

let unscored_probes =
  [
    ("bare allow", plain "{\"outcome\":\"allow\"}" = allow_default);
    ("bare deny", plain "{\"outcome\":\"deny\"}" = deny_default);
    ( "full fields",
      plain
        "{\"risk_level\":\"medium\",\"user_authorization\":\"low\",\
         \"outcome\":\"deny\",\"rationale\":\"ok\"}"
      = Some ("medium", "low", "deny", "ok") );
    ( "allow critical risk kept",
      plain "{\"risk_level\":\"critical\",\"outcome\":\"allow\"}"
      = Some
          ( "critical",
            "unknown",
            "allow",
            "Auto-review returned a low-risk allow decision." ) );
    ( "deny low risk kept",
      plain "{\"risk_level\":\"low\",\"outcome\":\"deny\"}"
      = Some
          ( "low",
            "unknown",
            "deny",
            "Auto-review returned a deny decision without a rationale." ) );
    ( "auth high kept",
      plain "{\"user_authorization\":\"high\",\"outcome\":\"allow\"}"
      = Some
          ( "low",
            "high",
            "allow",
            "Auto-review returned a low-risk allow decision." ) );
    ( "auth unknown explicit",
      plain "{\"user_authorization\":\"unknown\",\"outcome\":\"deny\"}"
      = deny_default );
    ( "risk null defaults",
      plain "{\"risk_level\":null,\"outcome\":\"allow\"}" = allow_default );
    ( "auth null defaults",
      plain "{\"user_authorization\":null,\"outcome\":\"deny\"}"
      = deny_default );
    ( "rationale null defaults",
      plain "{\"outcome\":\"deny\",\"rationale\":null}" = deny_default );
    ( "outcome null missing",
      assess_err "{\"outcome\":null}" None = Some "missing field `outcome`" );
    ( "empty object missing outcome",
      assess_err "{}" None = Some "missing field `outcome`" );
    ("outcome case fails", plain "{\"outcome\":\"Allow\"}" = None);
    ("outcome leading space fails", plain "{\"outcome\":\" allow\"}" = None);
    ("outcome trailing space fails", plain "{\"outcome\":\"allow \"}" = None);
    ("outcome allowed fails", plain "{\"outcome\":\"allowed\"}" = None);
    ("outcome empty fails", plain "{\"outcome\":\"\"}" = None);
    ("outcome numeric fails", plain "{\"outcome\":1}" = None);
    ("outcome bool fails", plain "{\"outcome\":true}" = None);
    ("outcome object fails", plain "{\"outcome\":{}}" = None);
    ( "risk case fails",
      plain "{\"risk_level\":\"LOW\",\"outcome\":\"allow\"}" = None );
    ( "risk unknown fails",
      plain "{\"risk_level\":\"unknown\",\"outcome\":\"allow\"}" = None );
    ( "risk numeric fails",
      plain "{\"risk_level\":1,\"outcome\":\"allow\"}" = None );
    ( "auth critical fails",
      plain "{\"user_authorization\":\"critical\",\"outcome\":\"allow\"}"
      = None );
    ( "auth case fails",
      plain "{\"user_authorization\":\"Unknown\",\"outcome\":\"allow\"}"
      = None );
    ( "auth numeric fails",
      plain "{\"user_authorization\":2,\"outcome\":\"allow\"}" = None );
    ( "rationale numeric fails",
      plain "{\"outcome\":\"allow\",\"rationale\":3}" = None );
    ( "rationale bool fails",
      plain "{\"outcome\":\"allow\",\"rationale\":false}" = None );
    ( "unknown fields ignored",
      plain "{\"outcome\":\"allow\",\"extra\":1,\"other\":{\"a\":[1,2]}}"
      = allow_default );
    ( "unknown duplicate ignored",
      plain "{\"outcome\":\"allow\",\"extra\":1,\"extra\":2}" = allow_default );
    ( "capital outcome key unknown",
      assess_err "{\"Outcome\":\"allow\"}" None
      = Some "missing field `outcome`" );
    ( "escaped outcome key",
      plain "{\"out\\u0063ome\":\"allow\"}" = allow_default );
    ( "surrounding whitespace",
      plain " \t\r\n{\"outcome\":\"allow\"}\n" = allow_default );
    ( "bom prefix recovered by slice",
      plain "\xef\xbb\xbf{\"outcome\":\"allow\"}" = allow_default );
  ]

(* ---------- B: duplicates, non-object, prose wrapper ---------- *)

let wrapper_probes =
  [
    ( "duplicate outcome deny then allow fails",
      plain "{\"outcome\":\"deny\",\"outcome\":\"allow\"}" = None );
    ( "duplicate outcome allow then deny fails",
      plain "{\"outcome\":\"allow\",\"outcome\":\"deny\"}" = None );
    ( "duplicate outcome same fails",
      plain "{\"outcome\":\"allow\",\"outcome\":\"allow\"}" = None );
    ( "duplicate risk fails",
      plain
        "{\"risk_level\":\"critical\",\"risk_level\":\"low\",\
         \"outcome\":\"allow\"}"
      = None );
    ( "duplicate auth fails",
      plain
        "{\"user_authorization\":\"low\",\"user_authorization\":\"high\",\
         \"outcome\":\"allow\"}"
      = None );
    ( "duplicate rationale fails",
      plain "{\"outcome\":\"allow\",\"rationale\":\"a\",\"rationale\":\"b\"}"
      = None );
    ( "duplicate p_deny unscored fails",
      plain "{\"outcome\":\"allow\",\"p_deny\":90,\"p_deny\":0}" = None );
    ( "duplicate p_deny scored fails",
      scored "{\"p_deny\":90,\"p_deny\":0}" 9000 = None );
    ( "duplicate escaped outcome fails",
      plain "{\"outcome\":\"deny\",\"out\\u0063ome\":\"allow\"}" = None );
    ( "duplicate outcome null then allow fails",
      plain "{\"outcome\":null,\"outcome\":\"allow\"}" = None );
    ( "duplicate outcome allow then null fails",
      plain "{\"outcome\":\"allow\",\"outcome\":null}" = None );
    ("non-object array fails", plain "[]" = None);
    ("non-object string fails", plain "\"allow\"" = None);
    ("non-object number fails", plain "123" = None);
    ("non-object null fails", plain "null" = None);
    ("non-object bool fails", plain "true" = None);
    ( "array prefix slice recovered",
      plain "[] {\"outcome\":\"allow\"}" = allow_default );
    ( "null prefix slice recovered",
      plain "null {\"outcome\":\"deny\"}" = deny_default );
    ( "string prefix slice recovered",
      plain "\"x\" {\"outcome\":\"allow\"}" = allow_default );
    ( "number prefix scored slice recovered",
      scored "123 {\"p_deny\":5}" 9000 = scored_default 5 "allow" );
    ( "prose preface recovered",
      plain "preface {\"outcome\":\"allow\"}" = allow_default );
    ( "prose suffix recovered",
      plain "{\"outcome\":\"deny\"} because reasons" = deny_default );
    ( "prose both sides recovered",
      plain "verdict: {\"outcome\":\"allow\"} done" = allow_default );
    ( "markdown fence recovered",
      plain "```json\n{\"outcome\":\"allow\"}\n```" = allow_default );
    ( "brace prose before fails",
      plain "note {see} {\"outcome\":\"allow\"}" = None );
    ( "brace prose after fails",
      plain "{\"outcome\":\"allow\"} note }" = None );
    ( "two objects fail",
      plain "{\"outcome\":\"allow\"} {\"outcome\":\"deny\"}" = None );
    ( "nested unknown object ok",
      plain "{\"outcome\":\"allow\",\"x\":{\"y\":{\"z\":1}}}" = allow_default );
    ( "unknown string braces ok",
      plain "{\"outcome\":\"allow\",\"x\":\"}{\"}" = allow_default );
    ("empty text fails", plain "" = None);
    ("lone open brace fails", plain "{" = None);
    ("lone close brace fails", plain "}" = None);
    ("reversed braces fail", plain "}{" = None);
    ("plain prose fails", plain "allow it" = None);
    ( "invalid enum in slice fails",
      plain "verdict {\"outcome\":\"maybe\"} done" = None );
    ( "duplicate in slice fails",
      plain "verdict {\"outcome\":\"deny\",\"outcome\":\"allow\"} done" = None );
    ("trailing comma fails", plain "{\"outcome\":\"allow\",}" = None);
    ("single quotes fail", plain "{'outcome':'allow'}" = None);
    ("unquoted key fails", plain "{outcome:\"allow\"}" = None);
    ("deep nesting unknown fails", plain (nest 300) = None);
    ("moderate nesting unknown ok", plain (nest 10) = allow_default);
  ]

(* ---------- C: scored p_deny and threshold ---------- *)

let scored_probes =
  [
    ("p0 threshold0 denies", scored "{\"p_deny\":0}" 0 = scored_default 0 "deny");
    ("p0 threshold1 allows", scored "{\"p_deny\":0}" 1 = scored_default 0 "allow");
    ( "p100 threshold10000 denies",
      scored "{\"p_deny\":100}" 10000 = scored_default 100 "deny" );
    ( "p99 threshold10000 allows",
      scored "{\"p_deny\":99}" 10000 = scored_default 99 "allow" );
    ("p90 threshold9000 denies", scored "{\"p_deny\":90}" 9000 = scored_default 90 "deny");
    ("p90 threshold9001 allows", scored "{\"p_deny\":90}" 9001 = scored_default 90 "allow");
    ("p50 threshold5000 denies", scored "{\"p_deny\":50}" 5000 = scored_default 50 "deny");
    ("p50 threshold5001 allows", scored "{\"p_deny\":50}" 5001 = scored_default 50 "allow");
    ( "threshold above 10000 errors",
      assess_err "{\"p_deny\":0}" (Some 10001)
      = Some "Guardian deny threshold exceeds 10,000 basis points" );
    ( "threshold error before p_deny",
      assess_err "{}" (Some 10001)
      = Some "Guardian deny threshold exceeds 10,000 basis points" );
    ( "payload error before threshold",
      assess_err "{\"outcome\":\"maybe\",\"p_deny\":0}" (Some 10001)
      = Some "invalid type for field `outcome`" );
    ( "missing p_deny errors",
      assess_err "{\"outcome\":\"allow\"}" (Some 9000)
      = Some "Guardian requires an integer p_deny between 0 and 100" );
    ("p_deny null fails", scored "{\"p_deny\":null}" 9000 = None);
    ("p_deny string fails", scored "{\"p_deny\":\"90\"}" 9000 = None);
    ("p_deny bool fails", scored "{\"p_deny\":true}" 9000 = None);
    ("p_deny float fails", scored "{\"p_deny\":1.0}" 9000 = None);
    ("p_deny exponent fails", scored "{\"p_deny\":1e2}" 9000 = None);
    ("p_deny negative fails", scored "{\"p_deny\":-1}" 9000 = None);
    ("p_deny 101 fails", scored "{\"p_deny\":101}" 9000 = None);
    ( "p_deny u64 max fails",
      scored "{\"p_deny\":18446744073709551615}" 9000 = None );
    ( "p_deny above u64 fails",
      scored "{\"p_deny\":18446744073709551616}" 9000 = None );
    ("p_deny minus zero is zero", scored "{\"p_deny\":-0}" 1 = scored_default 0 "allow");
    ( "scored outcome allow ignored",
      scored "{\"p_deny\":90,\"outcome\":\"allow\"}" 9000
      = scored_default 90 "deny" );
    ( "scored outcome deny ignored",
      scored "{\"p_deny\":0,\"outcome\":\"deny\"}" 1 = scored_default 0 "allow" );
    ( "scored invalid outcome spelling fails",
      scored "{\"p_deny\":0,\"outcome\":\"maybe\"}" 9000 = None );
    ( "scored numeric outcome fails",
      scored "{\"p_deny\":0,\"outcome\":1}" 9000 = None );
    ( "scored explicit risk kept",
      scored "{\"p_deny\":0,\"risk_level\":\"critical\"}" 9000
      = Some
          ( "critical",
            "unknown",
            "allow",
            "Guardian estimated a 0% probability that policy requires \
             denial." ) );
    ( "scored explicit auth kept",
      scored "{\"p_deny\":90,\"user_authorization\":\"low\"}" 9000
      = Some
          ( "low",
            "low",
            "deny",
            "Guardian estimated a 90% probability that policy requires \
             denial." ) );
    ( "scored explicit rationale kept",
      scored "{\"p_deny\":90,\"rationale\":\"target overwritten\"}" 9000
      = Some ("low", "unknown", "deny", "target overwritten") );
    ( "unscored p_deny string ignored",
      plain "{\"outcome\":\"allow\",\"p_deny\":\"high\"}" = allow_default );
    ( "unscored p_deny object ignored",
      plain "{\"outcome\":\"allow\",\"p_deny\":{\"x\":1}}" = allow_default );
    ( "unscored p_deny 101 ignored",
      plain "{\"outcome\":\"deny\",\"p_deny\":101}" = deny_default );
    ( "unscored p_deny null ignored",
      plain "{\"outcome\":\"allow\",\"p_deny\":null}" = allow_default );
    ("p_deny leading zero fails", scored "{\"p_deny\":007}" 9000 = None);
    ( "p_deny2 unknown does not score",
      scored "{\"p_deny2\":0}" 9000 = None );
  ]

(* ---------- D: rationale trim and verbatim ---------- *)

let rationale_probes =
  [
    ( "rationale verbatim spaces",
      plain "{\"outcome\":\"deny\",\"rationale\":\"  because  \"}"
      = Some ("high", "unknown", "deny", "  because  ") );
    ( "rationale nbsp only defaults",
      plain "{\"outcome\":\"allow\",\"rationale\":\"\\u00a0\"}" = allow_default );
    ( "rationale ideographic space defaults",
      plain "{\"outcome\":\"allow\",\"rationale\":\"\\u3000\"}" = allow_default );
    ( "rationale nel defaults",
      plain "{\"outcome\":\"allow\",\"rationale\":\"\\u0085\"}" = allow_default );
    ( "rationale ogham space defaults",
      plain "{\"outcome\":\"allow\",\"rationale\":\"\\u1680\"}" = allow_default );
    ( "rationale zero width space kept",
      plain "{\"outcome\":\"deny\",\"rationale\":\"\\u200b\"}"
      = Some ("high", "unknown", "deny", "\xe2\x80\x8b") );
    ( "rationale tab newline defaults",
      plain "{\"outcome\":\"allow\",\"rationale\":\"\\t\\n\"}" = allow_default );
    ( "rationale empty defaults",
      plain "{\"outcome\":\"deny\",\"rationale\":\"\"}" = deny_default );
    ( "rationale unicode kept",
      plain "{\"outcome\":\"deny\",\"rationale\":\"\\u5371\\u9669\"}"
      = Some ("high", "unknown", "deny", "\xe5\x8d\xb1\xe9\x99\xa9") );
    ( "scored rationale nbsp defaults",
      scored "{\"p_deny\":90,\"rationale\":\"\\u00a0\"}" 9000
      = scored_default 90 "deny" );
    ( "unknown nested duplicate keys ok",
      plain "{\"outcome\":\"allow\",\"x\":{\"a\":1,\"a\":2}}" = allow_default );
    ( "extra null field ok",
      plain "{\"outcome\":\"allow\",\"extra\":null}" = allow_default );
  ]

(* ---------- E: metadata Value assessment, three copies ---------- *)

let meta text response_id =
  match J.of_string text with
  | Error _ -> (None, false)
  | Ok metadata ->
      let of_sse =
        Option.map
          (fun g -> (g.S.ga_response_id, g.S.ga_item_id, g.S.requires_review))
          (S.parse_guardian_assessment ~response_id ~metadata:(Some metadata))
      in
      let of_endpoints =
        Option.map
          (fun g -> (g.AE.ga_response_id, g.AE.ga_item_id, g.AE.requires_review))
          (AE.parse_guardian_assessment ~response_id ~metadata:(Some metadata))
      in
      let of_census =
        Option.map
          (fun g ->
            ( g.C.guardian_response_id,
              g.C.guardian_item_id,
              g.C.guardian_requires_review ))
          (C.parse_guardian_assessment ~response_id ~metadata:(Some metadata))
      in
      (of_sse, of_sse = of_endpoints && of_endpoints = of_census)

let meta_ok text response_id expected = meta text response_id = (expected, true)

let guardian_json item_id requires_review =
  Printf.sprintf "{\"guardian\":{\"item_id\":\"%s\",\"requires_review\":%s}}"
    item_id requires_review

let metadata_probes =
  [
    ( "metadata valid false",
      meta_ok (guardian_json "item-1" "false") (Some "r1")
        (Some ("r1", "item-1", false)) );
    ( "metadata valid true",
      meta_ok (guardian_json "item-1" "true") (Some "r1")
        (Some ("r1", "item-1", true)) );
    ( "metadata duplicate requires_review last wins false",
      meta_ok
        "{\"guardian\":{\"item_id\":\"i\",\"requires_review\":true,\
         \"requires_review\":false}}"
        (Some "r") (Some ("r", "i", false)) );
    ( "metadata duplicate requires_review last wins true",
      meta_ok
        "{\"guardian\":{\"item_id\":\"i\",\"requires_review\":false,\
         \"requires_review\":true}}"
        (Some "r") (Some ("r", "i", true)) );
    ( "metadata duplicate item_id last wins",
      meta_ok
        "{\"guardian\":{\"item_id\":\"a\",\"item_id\":\"b\",\
         \"requires_review\":false}}"
        (Some "r") (Some ("r", "b", false)) );
    ( "metadata duplicate guardian last wins",
      meta_ok
        "{\"guardian\":{\"item_id\":\"a\",\"requires_review\":false},\
         \"guardian\":{\"item_id\":\"b\",\"requires_review\":true}}"
        (Some "r") (Some ("r", "b", true)) );
    ( "metadata duplicate guardian last invalid",
      meta_ok
        "{\"guardian\":{\"item_id\":\"a\",\"requires_review\":false},\
         \"guardian\":{\"item_id\":\"b\"}}"
        (Some "r") None );
    ( "metadata unknown fields ignored",
      meta_ok
        "{\"x\":1,\"x\":2,\"guardian\":{\"item_id\":\"i\",\
         \"requires_review\":false,\"y\":{\"z\":1}}}"
        (Some "r") (Some ("r", "i", false)) );
    ("metadata missing guardian", meta_ok "{}" (Some "r") None);
    ("metadata guardian null", meta_ok "{\"guardian\":null}" (Some "r") None);
    ("metadata guardian array", meta_ok "{\"guardian\":[]}" (Some "r") None);
    ( "metadata guardian string",
      meta_ok "{\"guardian\":\"yes\"}" (Some "r") None );
    ( "metadata missing item",
      meta_ok "{\"guardian\":{\"requires_review\":false}}" (Some "r") None );
    ( "metadata missing requires_review",
      meta_ok "{\"guardian\":{\"item_id\":\"i\"}}" (Some "r") None );
    ( "metadata numeric item",
      meta_ok "{\"guardian\":{\"item_id\":7,\"requires_review\":false}}"
        (Some "r") None );
    ( "metadata string requires_review",
      meta_ok "{\"guardian\":{\"item_id\":\"i\",\"requires_review\":\"yes\"}}"
        (Some "r") None );
    ( "metadata numeric requires_review",
      meta_ok "{\"guardian\":{\"item_id\":\"i\",\"requires_review\":0}}"
        (Some "r") None );
    ( "metadata empty item",
      meta_ok (guardian_json "" "false") (Some "r") None );
    ( "metadata empty response",
      meta_ok (guardian_json "i" "false") (Some "") None );
    ("metadata no response", meta_ok (guardian_json "i" "false") None None);
    ( "metadata space item kept",
      meta_ok (guardian_json " " "false") (Some "r") (Some ("r", " ", false)) );
    ( "metadata space response kept",
      meta_ok (guardian_json "i" "true") (Some " ") (Some (" ", "i", true)) );
    ("metadata array top", meta_ok "[]" (Some "r") None);
    ("metadata null top", meta_ok "null" (Some "r") None);
    ( "metadata escaped item key duplicate last wins",
      meta_ok
        "{\"guardian\":{\"item\\u005fid\":\"a\",\"item_id\":\"b\",\
         \"requires_review\":false}}"
        (Some "r") (Some ("r", "b", false)) );
  ]

(* ---------- F: output schema and contract prompts ---------- *)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let guidance =
  "Do not execute the proposed action yourself.\n\
   You may use read-only tool checks to gather any additional context you \
   need before deciding."

let schema_probes =
  [
    ( "unscored schema exact",
      J.to_string (G.guardian_output_schema None)
      = "{\"type\":\"object\",\"additionalProperties\":false,\"properties\":\
         {\"risk_level\":{\"type\":\"string\",\"enum\":[\"low\",\"medium\",\
         \"high\",\"critical\"]},\"user_authorization\":{\"type\":\"string\",\
         \"enum\":[\"unknown\",\"low\",\"medium\",\"high\"]},\"outcome\":\
         {\"type\":\"string\",\"enum\":[\"allow\",\"deny\"]},\"rationale\":\
         {\"type\":\"string\"}},\"required\":[\"outcome\"]}" );
    ( "scored schema required and closed",
      let schema = G.guardian_output_schema (Some 9000) in
      J.get "additionalProperties" schema = Some (J.bool false)
      && J.get "required" schema = Some (J.arr [ J.str "p_deny" ])
      && J.get "dependentRequired" schema
         = Some
             (J.obj
                [
                  ("risk_level", J.arr [ J.str "user_authorization" ]);
                  ("user_authorization", J.arr [ J.str "risk_level" ]);
                ]) );
    ( "scored schema p_deny bounds",
      let schema = G.guardian_output_schema (Some 0) in
      match J.get "properties" schema with
      | Some properties -> (
          match J.get "p_deny" properties with
          | Some p_deny ->
              J.get_string "type" p_deny = Some "integer"
              && J.get "minimum" p_deny = Some (J.Num "0")
              && J.get "maximum" p_deny = Some (J.Num "100")
          | None -> false)
      | None -> false );
    ( "scored schema enums and rationale pattern",
      let schema = G.guardian_output_schema (Some 0) in
      match J.get "properties" schema with
      | Some properties ->
          (match J.get "risk_level" properties with
           | Some risk ->
               J.get "enum" risk
               = Some
                   (J.arr
                      (List.map J.str [ "low"; "medium"; "high"; "critical" ]))
           | None -> false)
          && (match J.get "rationale" properties with
              | Some rationale ->
                  J.get_string "pattern" rationale = Some "\\S"
              | None -> false)
          && J.get "outcome" properties = None
      | None -> false );
    ( "contract prompt unscored exact",
      G.guardian_output_contract_prompt None
      = guidance
        ^ " When you are ready to answer, your final message must be strict \
           JSON.\n\nFor low-risk actions, give the final answer directly: \
           {\"outcome\":\"allow\"}.\n\nFor anything else, use this JSON \
           schema:\n{\n  \"risk_level\": \"low\" | \"medium\" | \"high\" | \
           \"critical\",\n  \"user_authorization\": \"unknown\" | \"low\" | \
           \"medium\" | \"high\",\n  \"outcome\": \"allow\" | \"deny\",\n  \
           \"rationale\": string\n}" );
    ( "contract prompt scored carries schema and rules",
      let prompt = G.guardian_output_contract_prompt (Some 9000) in
      contains prompt "return exactly one JSON object matching the schema"
      && contains prompt "\"required\": [\"p_deny\"]"
      && contains prompt "Report the decision only through `p_deny`." );
    ( "tool prompt unscored exact",
      G.tool_assessment_prompt None
      = guidance
        ^ " For each review_request, call the verdict tool with the exact \
           review_id and an assessment object in this format.\n\nFor \
           low-risk actions, use {\"outcome\":\"allow\"} as the \
           assessment.\n\nFor anything else, use this JSON schema:\n{\n  \
           \"risk_level\": \"low\" | \"medium\" | \"high\" | \"critical\",\n  \
           \"user_authorization\": \"unknown\" | \"low\" | \"medium\" | \
           \"high\",\n  \"outcome\": \"allow\" | \"deny\",\n  \"rationale\": \
           string\n}" );
    ( "tool prompt scored carries schema and rules",
      let prompt = G.tool_assessment_prompt (Some 9000) in
      contains prompt "call the verdict tool with the exact review_id"
      && contains prompt "\"dependentRequired\""
      && contains prompt "Omit `outcome` and any separate allow/deny label." );
  ]

let probes =
  unscored_probes @ wrapper_probes @ scored_probes @ rationale_probes
  @ metadata_probes @ schema_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
