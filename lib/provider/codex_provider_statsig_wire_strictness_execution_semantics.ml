(* Completeness deepening round 86 (2026-12-26): statsig
   wire serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shapes: backend-client
   client/statsig.rs StatsigBootstrapResponse
   { statsig_payload: String } with rename_all camelCase
   read through response.json() after a success-status
   ensure; statsig evaluations.rs Bootstrap { user:
   BootstrapUser } where BootstrapUser flattens the SDK
   StatsigUser beside Option<StatsigEnvironment>
   (statsigEnvironment), the tier defaulting to
   "production"; and the SDK evaluations tables
   (feature_gates / dynamic_configs keyed by name, each
   entry carrying value plus rule/reason) the gate/config
   reads consume.  Earlier rounds left the production
   decodes fail-open through J.get last-wins and
   Option.value masking: a duplicated statsigPayload
   picked the later payload, a duplicated userID /
   statsigEnvironment / feature_gates table resolved
   last-wins, wrong-typed Option user fields and maps
   were masked as absent, unrepresentable map entries
   were silently dropped, a null statsigEnvironment
   failed instead of defaulting the tier, and a corrupt
   gate/config entry read as disabled/empty instead of
   failing the parse.  All fixed in
   Codex_statsig_wire_payloads, plus the duplicated-field
   arm of the statsig_decode copy in
   Codex_request_execution_pipelines.  Upstream leniency
   preserved: unknown fields duplicated or not are
   ignored, Option fields may be absent or null, duplicate
   map keys collapse last-wins, empty strings decode, and
   absent evaluations tables default empty.  Overlap
   registered only: the backend-types usage-wire copy of
   the bootstrap response decode (already strict, probed
   for agreement) and the request-pipelines statsig_decode
   copy; nothing replaced.  DEMO web_search/default tool
   supply and the permissions bridge untouched.  ococ
   overlap unchanged. *)

module W = Codex_statsig_wire_payloads
module R = Codex_request_execution_pipelines
module BW = Codex_provider_backend_types_usage_wire_semantics
module J = Codex_json

let unwrap body =
  match W.bootstrap_unwrap body with
  | Some payload -> "ok:" ^ payload
  | None -> "none"

let user body =
  match J.of_string body with
  | Error _ -> "json-error"
  | Ok json -> (
      match W.user_of_json json with
      | None -> "none"
      | Some u ->
          let opt = function None -> "-" | Some v -> v in
          let map pairs =
            String.concat ","
              (List.map (fun (k, v) -> k ^ "=" ^ v) pairs)
          in
          Printf.sprintf "%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" u.W.user_id
            (map u.W.custom_ids) (opt u.W.email) (opt u.W.ip)
            (opt u.W.user_agent) (opt u.W.country) (opt u.W.locale)
            (opt u.W.app_version) (map u.W.custom)
            (map u.W.private_attributes))

let payload body =
  match W.bootstrap_payload_parse body with
  | None -> "none"
  | Some p -> p.W.bootstrap_user.W.user_id ^ "@" ^ p.W.bootstrap_tier

let evals body =
  match W.evaluations_parse body with
  | None -> "none"
  | Some e ->
      let gates =
        String.concat ","
          (List.map
             (fun g ->
               Printf.sprintf "%s=%b/%s/%s" g.W.gate_name g.W.gate_value
                 g.W.gate_rule_id g.W.gate_reason)
             e.W.gates)
      in
      let configs =
        String.concat ","
          (List.map
             (fun c ->
               Printf.sprintf "%s={%s}/%s/%s" c.W.config_name
                 (String.concat ","
                    (List.map
                       (fun (k, v) -> k ^ ":" ^ J.to_string v)
                       c.W.config_value))
                 c.W.config_rule_id c.W.config_reason)
             e.W.configs)
      in
      Printf.sprintf "g[%s]c[%s]u[%s]" gates configs
        (String.concat "," e.W.unknown_members)

(* ---------- StatsigBootstrapResponse unwrap ---------- *)

let unwrap_probes =
  [
    ("unwrap bare", unwrap "{\"statsigPayload\":\"{}\"} " = "ok:{}");
    ("unwrap empty payload decodes", unwrap "{\"statsigPayload\":\"\"}" = "ok:");
    ( "unwrap unknown ignored",
      unwrap "{\"statsigPayload\":\"x\",\"future\":[1]}" = "ok:x" );
    ( "unwrap unknown duplicate ignored",
      unwrap "{\"future\":1,\"future\":2,\"statsigPayload\":\"x\"}" = "ok:x" );
    ( "unwrap duplicate payload rejected",
      unwrap "{\"statsigPayload\":\"a\",\"statsigPayload\":\"b\"}" = "none" );
    ( "unwrap duplicate payload same rejected",
      unwrap "{\"statsigPayload\":\"a\",\"statsigPayload\":\"a\"}" = "none" );
    ( "unwrap escaped duplicate rejected",
      unwrap "{\"statsigPayload\":\"a\",\"statsigPayloa\\u0064\":\"b\"}"
      = "none" );
    ("unwrap missing rejected", unwrap "{}" = "none");
    ("unwrap null rejected", unwrap "{\"statsigPayload\":null}" = "none");
    ("unwrap number rejected", unwrap "{\"statsigPayload\":3}" = "none");
    ("unwrap bool rejected", unwrap "{\"statsigPayload\":true}" = "none");
    ("unwrap object rejected", unwrap "{\"statsigPayload\":{}}" = "none");
    ("unwrap array rejected", unwrap "{\"statsigPayload\":[]}" = "none");
    ( "unwrap snake case rejected",
      unwrap "{\"statsig_payload\":\"x\"}" = "none" );
    ("unwrap case rejected", unwrap "{\"StatsigPayload\":\"x\"}" = "none");
    ("unwrap top array rejected", unwrap "[]" = "none");
    ("unwrap top string rejected", unwrap "\"x\"" = "none");
    ("unwrap top null rejected", unwrap "null" = "none");
    ("unwrap malformed rejected", unwrap "not json" = "none");
    ( "unwrap trailing rejected",
      unwrap "{\"statsigPayload\":\"x\"} {}" = "none" );
    ( "unwrap nested known ignored",
      unwrap "{\"meta\":{\"statsigPayload\":\"y\"},\"statsigPayload\":\"x\"}"
      = "ok:x" );
  ]

(* ---------- StatsigUser decode ---------- *)

let user_probes =
  [
    ("user bare", user "{\"userID\":\"u\"}" = "u||-|-|-|-|-|-||");
    ("user empty id decodes", user "{\"userID\":\"\"}" <> "none");
    ("user missing id rejected", user "{}" = "none");
    ("user null id rejected", user "{\"userID\":null}" = "none");
    ("user number id rejected", user "{\"userID\":3}" = "none");
    ( "user duplicate id rejected",
      user "{\"userID\":\"a\",\"userID\":\"b\"}" = "none" );
    ( "user escaped duplicate id rejected",
      user "{\"userID\":\"a\",\"userI\\u0044\":\"b\"}" = "none" );
    ( "user unknown ignored",
      user "{\"userID\":\"u\",\"future\":1,\"future\":2}" <> "none" );
    ( "user email string",
      user "{\"userID\":\"u\",\"email\":\"e@x\"}"
      = "u||e@x|-|-|-|-|-||" );
    ("user email null absent", user "{\"userID\":\"u\",\"email\":null}" <> "none");
    ("user email number rejected", user "{\"userID\":\"u\",\"email\":3}" = "none");
    ("user email bool rejected", user "{\"userID\":\"u\",\"email\":true}" = "none");
    ("user email object rejected", user "{\"userID\":\"u\",\"email\":{}}" = "none");
    ("user ip number rejected", user "{\"userID\":\"u\",\"ip\":3}" = "none");
    ( "user userAgent array rejected",
      user "{\"userID\":\"u\",\"userAgent\":[]}" = "none" );
    ("user country number rejected", user "{\"userID\":\"u\",\"country\":3}" = "none");
    ("user locale number rejected", user "{\"userID\":\"u\",\"locale\":3}" = "none");
    ( "user appVersion number rejected",
      user "{\"userID\":\"u\",\"appVersion\":3}" = "none" );
    ( "user duplicate email rejected",
      user "{\"userID\":\"u\",\"email\":\"a\",\"email\":\"b\"}" = "none" );
    ( "user duplicate locale rejected",
      user "{\"userID\":\"u\",\"locale\":\"en\",\"locale\":\"fr\"}" = "none" );
    ( "user customIDs strings",
      user "{\"userID\":\"u\",\"customIDs\":{\"stableID\":\"s\"}}"
      = "u|stableID=s|-|-|-|-|-|-||" );
    ("user customIDs null absent", user "{\"userID\":\"u\",\"customIDs\":null}" <> "none");
    ( "user customIDs number value rejected",
      user "{\"userID\":\"u\",\"customIDs\":{\"stableID\":3}}" = "none" );
    ( "user customIDs bool value rejected",
      user "{\"userID\":\"u\",\"customIDs\":{\"stableID\":true}}" = "none" );
    ( "user customIDs null value rejected",
      user "{\"userID\":\"u\",\"customIDs\":{\"stableID\":null}}" = "none" );
    ( "user customIDs array rejected",
      user "{\"userID\":\"u\",\"customIDs\":[]}" = "none" );
    ( "user customIDs string rejected",
      user "{\"userID\":\"u\",\"customIDs\":\"s\"}" = "none" );
    ( "user customIDs duplicate key last wins",
      user "{\"userID\":\"u\",\"customIDs\":{\"a\":\"1\",\"a\":\"2\"}}"
      = "u|a=2|-|-|-|-|-|-||" );
    ( "user duplicate customIDs rejected",
      user "{\"userID\":\"u\",\"customIDs\":{},\"customIDs\":{}}" = "none" );
    ( "user custom scalar coercion kept",
      user
        "{\"userID\":\"u\",\"custom\":{\"s\":\"v\",\"n\":3,\"b\":true}}"
      = "u||-|-|-|-|-|-|s=v,n=3,b=true|" );
    ( "user custom null value rejected",
      user "{\"userID\":\"u\",\"custom\":{\"a\":null}}" = "none" );
    ( "user custom object value rejected",
      user "{\"userID\":\"u\",\"custom\":{\"a\":{}}}" = "none" );
    ( "user custom array value rejected",
      user "{\"userID\":\"u\",\"custom\":{\"a\":[]}}" = "none" );
    ( "user custom wrong type rejected",
      user "{\"userID\":\"u\",\"custom\":\"x\"}" = "none" );
    ( "user privateAttributes null value rejected",
      user "{\"userID\":\"u\",\"privateAttributes\":{\"a\":null}}" = "none" );
    ( "user privateAttributes scalar kept",
      user "{\"userID\":\"u\",\"privateAttributes\":{\"a\":1.5}}"
      = "u||-|-|-|-|-|-||a=1.5" );
    ( "user duplicate custom rejected",
      user "{\"userID\":\"u\",\"custom\":{},\"custom\":{}}" = "none" );
    ("user top array rejected", user "[]" = "none");
    ("user top string rejected", user "\"u\"" = "none");
    ("user case sensitive userid", user "{\"userId\":\"u\"}" = "none");
  ]

(* ---------- Bootstrap payload / environment ---------- *)

let payload_probes =
  [
    ( "payload bare defaults production",
      payload "{\"user\":{\"userID\":\"u\"}}" = "u@production" );
    ( "payload tier staging",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"staging\"}}}"
      = "u@staging" );
    ( "payload environment null defaults",
      payload "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":null}}"
      = "u@production" );
    ( "payload environment empty defaults",
      payload "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{}}}"
      = "u@production" );
    ( "payload tier empty decodes",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"\"}}}"
      = "u@" );
    ( "payload tier number rejected",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":3}}}"
      = "none" );
    ( "payload tier null rejected",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":null}}}"
      = "none" );
    ( "payload environment string rejected",
      payload "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":\"staging\"}}"
      = "none" );
    ( "payload environment array rejected",
      payload "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":[]}}"
      = "none" );
    ( "payload environment other string key kept",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"staging\",\"region\":\"us\"}}}"
      = "u@staging" );
    ( "payload environment other number key rejected",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"staging\",\"n\":3}}}"
      = "none" );
    ( "payload duplicate tier last wins",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"a\",\"tier\":\"b\"}}}"
      = "u@b" );
    ( "payload duplicate environment rejected",
      payload
        "{\"user\":{\"userID\":\"u\",\"statsigEnvironment\":{\"tier\":\"a\"},\"statsigEnvironment\":{\"tier\":\"b\"}}}"
      = "none" );
    ( "payload duplicate user rejected",
      payload
        "{\"user\":{\"userID\":\"a\"},\"user\":{\"userID\":\"b\"}}" = "none" );
    ( "payload escaped duplicate user rejected",
      payload "{\"user\":{\"userID\":\"a\"},\"use\\u0072\":{\"userID\":\"b\"}}"
      = "none" );
    ("payload missing user rejected", payload "{}" = "none");
    ("payload null user rejected", payload "{\"user\":null}" = "none");
    ("payload string user rejected", payload "{\"user\":\"u\"}" = "none");
    ( "payload user missing id rejected",
      payload "{\"user\":{\"email\":\"e@x\"}}" = "none" );
    ( "payload user wrong email rejected",
      payload "{\"user\":{\"userID\":\"u\",\"email\":3}}" = "none" );
    ( "payload unknown top ignored",
      payload
        "{\"user\":{\"userID\":\"u\"},\"feature_gates\":{},\"feature_gates\":{}}"
      = "u@production" );
    ( "payload top array rejected", payload "[]" = "none" );
    ("payload malformed rejected", payload "not json" = "none");
    ( "payload trailing rejected",
      payload "{\"user\":{\"userID\":\"u\"}} x" = "none" );
  ]

(* ---------- Evaluations tables ---------- *)

let eval_probes =
  [
    ("evals empty object", evals "{}" = "g[]c[]u[]");
    ( "evals upstream shape",
      evals
        "{\"has_updates\":true,\"hash_used\":\"none\",\"user\":{\"userID\":\"test-user\",\"customIDs\":{\"stableID\":\"test-install\"},\"statsigEnvironment\":{\"tier\":\"staging\"}},\"feature_gates\":{\"probe\":{\"value\":true}},\"dynamic_configs\":{\"probe\":{\"value\":{\"limit\":1}}},\"layer_configs\":{}}"
      = "g[probe=true//]c[probe={limit:1}//]u[]" );
    ( "evals gate false rule reason",
      evals
        "{\"feature_gates\":{\"g\":{\"value\":false,\"rule_id\":\"r1\",\"reason\":\"Network\"}}}"
      = "g[g=false/r1/Network]c[]u[]" );
    ( "evals gate rule null absent",
      evals "{\"feature_gates\":{\"g\":{\"value\":true,\"rule_id\":null}}}"
      = "g[g=true//]c[]u[]" );
    ( "evals gate unknown entry field ignored",
      evals
        "{\"feature_gates\":{\"g\":{\"value\":true,\"secondary_exposures\":[],\"secondary_exposures\":[]}}}"
      = "g[g=true//]c[]u[]" );
    ( "evals duplicate gate name last wins",
      evals
        "{\"feature_gates\":{\"g\":{\"value\":false},\"g\":{\"value\":true}}}"
      = "g[g=true//]c[]u[]" );
    ( "evals duplicate table rejected",
      evals
        "{\"feature_gates\":{},\"feature_gates\":{\"g\":{\"value\":true}}}"
      = "none" );
    ( "evals escaped duplicate table rejected",
      evals "{\"feature_gates\":{},\"feature_gate\\u0073\":{}}" = "none" );
    ( "evals gate table null rejected",
      evals "{\"feature_gates\":null}" = "none" );
    ( "evals gate table array rejected",
      evals "{\"feature_gates\":[]}" = "none" );
    ( "evals gate entry string rejected",
      evals "{\"feature_gates\":{\"g\":\"on\"}}" = "none" );
    ( "evals gate entry null rejected",
      evals "{\"feature_gates\":{\"g\":null}}" = "none" );
    ( "evals gate missing value rejected",
      evals "{\"feature_gates\":{\"g\":{}}}" = "none" );
    ( "evals gate value string rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":\"true\"}}}" = "none" );
    ( "evals gate value number rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":1}}}" = "none" );
    ( "evals gate value null rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":null}}}" = "none" );
    ( "evals gate duplicate value rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":false,\"value\":true}}}"
      = "none" );
    ( "evals gate rule number rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":true,\"rule_id\":3}}}"
      = "none" );
    ( "evals gate reason bool rejected",
      evals "{\"feature_gates\":{\"g\":{\"value\":true,\"reason\":true}}}"
      = "none" );
    ( "evals gate duplicate reason rejected",
      evals
        "{\"feature_gates\":{\"g\":{\"value\":true,\"reason\":\"a\",\"reason\":\"b\"}}}"
      = "none" );
    ( "evals config value object",
      evals "{\"dynamic_configs\":{\"c\":{\"value\":{\"a\":1,\"b\":\"x\"}}}}"
      = "g[]c[c={a:1,b:\"x\"}//]u[]" );
    ( "evals config duplicate value key last wins",
      evals "{\"dynamic_configs\":{\"c\":{\"value\":{\"a\":1,\"a\":2}}}}"
      = "g[]c[c={a:2}//]u[]" );
    ( "evals duplicate config name last wins",
      evals
        "{\"dynamic_configs\":{\"c\":{\"value\":{\"a\":1}},\"c\":{\"value\":{\"a\":2}}}}"
      = "g[]c[c={a:2}//]u[]" );
    ( "evals config missing value rejected",
      evals "{\"dynamic_configs\":{\"c\":{}}}" = "none" );
    ( "evals config value array rejected",
      evals "{\"dynamic_configs\":{\"c\":{\"value\":[]}}}" = "none" );
    ( "evals config value string rejected",
      evals "{\"dynamic_configs\":{\"c\":{\"value\":\"x\"}}}" = "none" );
    ( "evals config value null rejected",
      evals "{\"dynamic_configs\":{\"c\":{\"value\":null}}}" = "none" );
    ( "evals config duplicate value rejected",
      evals
        "{\"dynamic_configs\":{\"c\":{\"value\":{},\"value\":{\"a\":1}}}}"
      = "none" );
    ( "evals config table null rejected",
      evals "{\"dynamic_configs\":null}" = "none" );
    ( "evals config entry bool rejected",
      evals "{\"dynamic_configs\":{\"c\":true}}" = "none" );
    ( "evals has_updates string rejected",
      evals "{\"has_updates\":\"yes\"}" = "none" );
    ( "evals has_updates null rejected",
      evals "{\"has_updates\":null}" = "none" );
    ( "evals duplicate has_updates rejected",
      evals "{\"has_updates\":false,\"has_updates\":true}" = "none" );
    ( "evals hash_used number rejected",
      evals "{\"hash_used\":3}" = "none" );
    ( "evals layer_configs array rejected",
      evals "{\"layer_configs\":[]}" = "none" );
    ( "evals layer_configs null rejected",
      evals "{\"layer_configs\":null}" = "none" );
    ( "evals user wrong email rejected",
      evals "{\"user\":{\"userID\":\"u\",\"email\":3}}" = "none" );
    ("evals user null rejected", evals "{\"user\":null}" = "none");
    ( "evals duplicate user rejected",
      evals "{\"user\":{\"userID\":\"a\"},\"user\":{\"userID\":\"b\"}}"
      = "none" );
    ( "evals unknown member retained",
      evals "{\"time\":123,\"sdkParams\":{}}" = "g[]c[]u[time,sdkParams]" );
    ( "evals unknown duplicate retained once",
      evals "{\"time\":1,\"time\":2}" = "g[]c[]u[time]" );
    ("evals top array rejected", evals "[]" = "none");
    ("evals top null rejected", evals "null" = "none");
    ("evals malformed rejected", evals "not json" = "none");
    ( "evals gate empty name decodes",
      evals "{\"feature_gates\":{\"\":{\"value\":true}}}" = "g[=true//]c[]u[]" );
  ]

(* ---------- Journey and copy agreement ---------- *)

let journey_probes =
  [
    ( "journey unwrap then payload tier",
      match
        W.bootstrap_unwrap
          "{\"statsigPayload\":\"{\\\"user\\\":{\\\"userID\\\":\\\"u\\\",\\\"statsigEnvironment\\\":{\\\"tier\\\":\\\"staging\\\"}}}\"}"
      with
      | Some inner -> payload inner = "u@staging"
      | None -> false );
    ( "journey duplicated payload never reaches tier",
      W.bootstrap_unwrap
        "{\"statsigPayload\":\"{}\",\"statsigPayload\":\"{\\\"user\\\":{\\\"userID\\\":\\\"u\\\"}}\"}"
      = None );
    ( "journey gate read enabled",
      match
        W.evaluations_parse
          "{\"feature_gates\":{\"probe\":{\"value\":true,\"reason\":\"Network\"}}}"
      with
      | Some e -> W.gate_read (W.Read_ready e) "probe" = (true, "evaluated")
      | None -> false );
    ( "journey corrupt gate fails parse not disabled",
      W.evaluations_parse
        "{\"feature_gates\":{\"probe\":{\"value\":\"true\"}}}"
      = None );
    ( "journey config read limit",
      match
        W.evaluations_parse
          "{\"dynamic_configs\":{\"probe\":{\"value\":{\"limit\":1}}}}"
      with
      | Some e ->
          W.config_read (W.Read_ready e) "probe"
          = ([ ("limit", J.Num "1") ], "evaluated")
      | None -> false );
    ( "journey counts collapse duplicates",
      match
        W.evaluations_parse
          "{\"feature_gates\":{\"g\":{\"value\":false},\"g\":{\"value\":true}},\"dynamic_configs\":{\"c\":{\"value\":{}}}}"
      with
      | Some e -> W.evaluations_counts e = (1, 1)
      | None -> false );
    ( "journey missing gate unrecognized",
      match W.evaluations_parse "{}" with
      | Some e -> W.gate_read (W.Read_ready e) "nope" = (false, "unrecognized")
      | None -> false );
    ( "copy pipelines duplicate rejected",
      match
        R.statsig_decode ~status:200
          "{\"statsigPayload\":\"a\",\"statsigPayload\":\"b\"}"
      with
      | Error _ -> true
      | Ok _ -> false );
    ( "copy pipelines bare ok",
      R.statsig_decode ~status:200 "{\"statsigPayload\":\"x\"}" = Ok "x" );
    ( "copy pipelines unknown duplicate ok",
      R.statsig_decode ~status:200
        "{\"future\":1,\"future\":2,\"statsigPayload\":\"x\"}"
      = Ok "x" );
    ( "copy pipelines non success status",
      match R.statsig_decode ~status:503 "{\"statsigPayload\":\"x\"}" with
      | Error _ -> true
      | Ok _ -> false );
    ( "copy usage wire duplicate agrees",
      match
        J.of_string "{\"statsigPayload\":\"a\",\"statsigPayload\":\"b\"}"
      with
      | Ok json -> (
          match BW.statsig_payload_of_json json with
          | Error _ -> true
          | Ok _ -> false)
      | Error _ -> false );
    ( "copy usage wire bare agrees",
      match J.of_string "{\"statsigPayload\":\"x\"}" with
      | Ok json -> BW.statsig_payload_of_json json = Ok "x"
      | Error _ -> false );
    ( "copy usage wire verdict duplicate agrees",
      match
        BW.statsig_bootstrap_verdict ~status:200
          ~body:"{\"statsigPayload\":\"a\",\"statsigPayload\":\"b\"}"
      with
      | Error _ -> true
      | Ok _ -> false );
  ]

let probes =
  unwrap_probes @ user_probes @ payload_probes @ eval_probes
  @ journey_probes

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
