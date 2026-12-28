(* Completeness deepening round 85 (2026-12-26): secrets file
   wire serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shapes (secrets/src/local.rs,
   lib.rs): SecretsFile { version: u8, secrets:
   BTreeMap<String, String> } plain Deserialize derive read
   through decrypt_file (serde_json::from_slice, version 0
   upgraded to SECRETS_VERSION 1, version above 1 is the
   version_check arm), SecretName::new / SecretScope::
   environment (Rust Unicode trim, then A-Z0-9_ / non-empty),
   canonical_key global/<name> and env/<id>/<name>, and
   parse_canonical_key splitting on '/' with exactly the
   global/env arities (invalid keys skipped by list).
   Earlier rounds left the production decode fail-open
   through first-wins List.assoc_opt: a duplicated version
   (1 then 2) or duplicated secrets map kept the first
   spelling and hid the second, where the derive fails on
   any duplicated known field; version read digits-only, so
   "-0" (u64 zero) failed instead of the version-0 upgrade
   arm and a leading-zero spelling passed; decoded map
   entries kept insertion order instead of BTreeMap key
   order.  SecretName/SecretScope trimmed ASCII only, so a
   name wrapped in NBSP/ideographic space was rejected
   where Rust trim accepts it.  All fixed; the census
   proxy/secrets copy now delegates to the canonical decode
   so the two cannot drift.  Upstream leniency preserved:
   unknown fields duplicated or not are ignored, duplicate
   map keys keep the last value, empty secret values and
   arbitrary map keys decode (only list parses canonical
   keys), version 0 upgrades.  Overlap registered only: the
   census proxy/secrets SecretsFile copy; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge untouched.  ococ overlap unchanged. *)

module SL = Codex_secrets_local
module B = Codex_backend
module PS = Codex_provider_proxy_secrets_execution_semantics
module J = Codex_json

let decode body =
  match J.of_string body with
  | Error _ -> "json-error"
  | Ok json -> (
      match SL.secrets_file_of_json json with
      | None -> "none"
      | Some file ->
          Printf.sprintf "v%d[%s]" file.SL.version
            (String.concat ";"
               (List.map (fun (k, v) -> k ^ "=" ^ v) file.SL.secrets)))

let copy_decode body =
  match J.of_string body with
  | Error _ -> "json-error"
  | Ok json -> (
      match PS.secrets_file_of_json json with
      | None -> "none"
      | Some file ->
          Printf.sprintf "v%d[%s]" file.PS.file_version
            (String.concat ";"
               (List.map (fun (k, v) -> k ^ "=" ^ v) file.PS.file_secrets)))

let file ?(version = "1") ?(secrets = "{}") ?(extra = "") () =
  Printf.sprintf "{\"version\":%s,\"secrets\":%s%s}" version secrets extra

(* ---------- SecretsFile decode ---------- *)

let decode_probes =
  [
    ("bare empty", decode (file ()) = "v1[]");
    ( "bare entries sorted btree",
      decode (file ~secrets:"{\"b\":\"2\",\"a\":\"1\",\"A\":\"0\"}" ())
      = "v1[A=0;a=1;b=2]" );
    ( "field order swapped",
      decode "{\"secrets\":{\"k\":\"v\"},\"version\":1}" = "v1[k=v]" );
    ("version zero decodes", decode (file ~version:"0" ()) = "v0[]");
    ("version minus zero is zero", decode (file ~version:"-0" ()) = "v0[]");
    ("version two decodes", decode (file ~version:"2" ()) = "v2[]");
    ("version 255 decodes", decode (file ~version:"255" ()) = "v255[]");
    ("version 256 rejected", decode (file ~version:"256" ()) = "none");
    ("version huge rejected", decode (file ~version:"18446744073709551615" ()) = "none");
    ("version above u64 rejected", decode (file ~version:"18446744073709551616" ()) = "none");
    ("version negative rejected", decode (file ~version:"-1" ()) = "none");
    ("version float rejected", decode (file ~version:"1.0" ()) = "none");
    ("version exponent rejected", decode (file ~version:"1e0" ()) = "none");
    ("version leading zero rejected", decode (file ~version:"01" ()) = "json-error");
    ("version string rejected", decode (file ~version:"\"1\"" ()) = "none");
    ("version null rejected", decode (file ~version:"null" ()) = "none");
    ("version bool rejected", decode (file ~version:"true" ()) = "none");
    ("version object rejected", decode (file ~version:"{}" ()) = "none");
    ("version array rejected", decode (file ~version:"[]" ()) = "none");
    ("missing version rejected", decode "{\"secrets\":{}}" = "none");
    ("missing secrets rejected", decode "{\"version\":1}" = "none");
    ("empty object rejected", decode "{}" = "none");
    ( "duplicate version same rejected",
      decode "{\"version\":1,\"version\":1,\"secrets\":{}}" = "none" );
    ( "duplicate version newer hidden rejected",
      decode "{\"version\":1,\"version\":2,\"secrets\":{}}" = "none" );
    ( "duplicate version older first rejected",
      decode "{\"version\":2,\"version\":1,\"secrets\":{}}" = "none" );
    ( "escaped duplicate version rejected",
      decode "{\"version\":1,\"versio\\u006e\":1,\"secrets\":{}}" = "none" );
    ( "duplicate secrets same rejected",
      decode "{\"version\":1,\"secrets\":{},\"secrets\":{}}" = "none" );
    ( "duplicate secrets hidden map rejected",
      decode
        "{\"version\":1,\"secrets\":{},\"secrets\":{\"global/A\":\"x\"}}"
      = "none" );
    ( "escaped duplicate secrets rejected",
      decode "{\"version\":1,\"secrets\":{},\"secret\\u0073\":{}}" = "none" );
    ( "unknown field ignored",
      decode (file ~extra:",\"future\":[1,2]" ()) = "v1[]" );
    ( "unknown duplicate ignored",
      decode (file ~extra:",\"future\":1,\"future\":2" ()) = "v1[]" );
    ( "unknown nested known names ignored",
      decode (file ~extra:",\"meta\":{\"version\":9,\"secrets\":{}}" ())
      = "v1[]" );
    ("case sensitive Version", decode "{\"Version\":1,\"secrets\":{}}" = "none");
    ("case sensitive Secrets", decode "{\"version\":1,\"Secrets\":{}}" = "none");
    ("secrets null rejected", decode (file ~secrets:"null" ()) = "none");
    ("secrets array rejected", decode (file ~secrets:"[]" ()) = "none");
    ("secrets string rejected", decode (file ~secrets:"\"x\"" ()) = "none");
    ("secrets number rejected", decode (file ~secrets:"7" ()) = "none");
    ( "map value number rejected",
      decode (file ~secrets:"{\"a\":7}" ()) = "none" );
    ( "map value null rejected",
      decode (file ~secrets:"{\"a\":null}" ()) = "none" );
    ( "map value bool rejected",
      decode (file ~secrets:"{\"a\":true}" ()) = "none" );
    ( "map value object rejected",
      decode (file ~secrets:"{\"a\":{}}" ()) = "none" );
    ( "map value array rejected",
      decode (file ~secrets:"{\"a\":[]}" ()) = "none" );
    ( "map duplicate key last wins",
      decode (file ~secrets:"{\"a\":\"1\",\"a\":\"2\"}" ()) = "v1[a=2]" );
    ( "map escaped duplicate key last wins",
      decode (file ~secrets:"{\"a\":\"1\",\"\\u0061\":\"2\"}" ()) = "v1[a=2]" );
    ( "map duplicate bad first rejected",
      decode (file ~secrets:"{\"a\":7,\"a\":\"2\"}" ()) = "none" );
    ( "map duplicate bad last rejected",
      decode (file ~secrets:"{\"a\":\"1\",\"a\":7}" ()) = "none" );
    ( "map empty value decodes",
      decode (file ~secrets:"{\"global/A\":\"\"}" ()) = "v1[global/A=]" );
    ( "map arbitrary key decodes",
      decode (file ~secrets:"{\"not canonical!\":\"v\"}" ())
      = "v1[not canonical!=v]" );
    ( "map unicode value verbatim",
      decode (file ~secrets:"{\"a\":\"\\u00e9\\u4e2d\"}" ())
      = "v1[a=\xc3\xa9\xe4\xb8\xad]" );
    ( "map escaped key decoded",
      decode (file ~secrets:"{\"global/\\u0041\":\"v\"}" ())
      = "v1[global/A=v]" );
    ("array payload rejected", decode "[]" = "none");
    ("string payload rejected", decode "\"x\"" = "none");
    ("number payload rejected", decode "1" = "none");
    ("null payload rejected", decode "null" = "none");
    ("bool payload rejected", decode "true" = "none");
    ("trailing rejected", decode (file () ^ " {}") = "json-error");
    ("leading whitespace ok", decode ("  " ^ file () ^ "\n") = "v1[]");
    ("empty body rejected", decode "" = "json-error");
    ( "serialize sorted roundtrip",
      J.to_string
        (SL.secrets_file_to_json
           { SL.version = 1; secrets = [ ("b", "2"); ("a", "1") ] })
      = "{\"version\":1,\"secrets\":{\"a\":\"1\",\"b\":\"2\"}}" );
    ( "serialize empty",
      J.to_string (SL.secrets_file_to_json SL.empty_secrets_file)
      = "{\"version\":1,\"secrets\":{}}" );
  ]

(* ---------- SecretName / SecretScope / canonical key ---------- *)

let name raw =
  match B.secret_name_create raw with Ok n -> "ok:" ^ n | Error e -> e

let scope raw =
  match B.secret_scope_environment raw with
  | Ok (B.Environment id) -> "env:" ^ id
  | Ok B.Global -> "global"
  | Error e -> e

let parse key =
  match SL.parse_canonical_key key with
  | Some (B.Global, n) -> "global:" ^ n
  | Some (B.Environment id, n) -> "env:" ^ id ^ ":" ^ n
  | None -> "none"

let nbsp = "\xc2\xa0"
let ideographic = "\xe3\x80\x80"
let nel = "\xc2\x85"

let name_probes =
  [
    ("name bare", name "API_KEY" = "ok:API_KEY");
    ("name digits underscore", name "_9A" = "ok:_9A");
    ("name ascii trim", name "  API_KEY\t\n" = "ok:API_KEY");
    ("name nbsp trim", name (nbsp ^ "API_KEY" ^ nbsp) = "ok:API_KEY");
    ( "name ideographic trim",
      name (ideographic ^ "API_KEY" ^ ideographic) = "ok:API_KEY" );
    ("name nel trim", name (nel ^ "API_KEY" ^ nel) = "ok:API_KEY");
    ("name empty rejected", name "" = "secret name must not be empty");
    ("name spaces rejected", name "   " = "secret name must not be empty");
    ("name nbsp only rejected", name nbsp = "secret name must not be empty");
    ( "name lowercase rejected",
      name "api_key" = "secret name must contain only A-Z, 0-9, or _" );
    ( "name hyphen rejected",
      name "API-KEY" = "secret name must contain only A-Z, 0-9, or _" );
    ( "name inner space rejected",
      name "API KEY" = "secret name must contain only A-Z, 0-9, or _" );
    ( "name slash rejected",
      name "A/B" = "secret name must contain only A-Z, 0-9, or _" );
    ( "name unicode letter rejected",
      name "\xc3\x89" = "secret name must contain only A-Z, 0-9, or _" );
    ("scope bare", scope "prod" = "env:prod");
    ("scope ascii trim", scope "  prod " = "env:prod");
    ("scope nbsp trim", scope (nbsp ^ "prod" ^ nbsp) = "env:prod");
    ( "scope ideographic trim",
      scope (ideographic ^ "prod" ^ ideographic) = "env:prod" );
    ("scope empty rejected", scope "" = "environment id must not be empty");
    ("scope nbsp only rejected", scope nbsp = "environment id must not be empty");
    ( "canonical global",
      B.secret_canonical_key B.Global "API_KEY" = "global/API_KEY" );
    ( "canonical env",
      B.secret_canonical_key (B.Environment "prod") "API_KEY"
      = "env/prod/API_KEY" );
    ("parse global", parse "global/API_KEY" = "global:API_KEY");
    ("parse env", parse "env/prod/API_KEY" = "env:prod:API_KEY");
    ("parse global extra segment", parse "global/A/B" = "none");
    ("parse env extra segment", parse "env/a/b/C" = "none");
    ("parse env missing name", parse "env/prod" = "none");
    ("parse global missing name", parse "global" = "none");
    ("parse unknown kind", parse "team/API_KEY" = "none");
    ("parse lowercase name", parse "global/api" = "none");
    ("parse empty name", parse "global/" = "none");
    ("parse empty env id", parse "env//API_KEY" = "none");
    ( "parse nbsp wrapped name trims",
      parse ("global/" ^ nbsp ^ "API_KEY" ^ nbsp) = "global:API_KEY" );
    ( "parse nbsp wrapped env trims",
      parse ("env/" ^ nbsp ^ "prod" ^ nbsp ^ "/API_KEY")
      = "env:prod:API_KEY" );
    ("parse empty key", parse "" = "none");
    ("backend kind local", PS.secrets_backend_kind_of_string "local" <> None);
    ("backend kind case rejected", PS.secrets_backend_kind_of_string "Local" = None);
    ("backend kind unknown rejected", PS.secrets_backend_kind_of_string "keyring" = None);
  ]

(* ---------- backend journey over crafted encrypted files ---------- *)

let passphrase = "round85-passphrase"

let with_backend plaintext f =
  let home = Filename.temp_file "occx85" "" in
  Sys.remove home;
  Unix.mkdir home 0o700;
  let dir = Filename.concat home "secrets" in
  Unix.mkdir dir 0o700;
  let oc = open_out_bin (Filename.concat dir "gateway_oauth.age") in
  output_string oc
    (Codex_age.encrypt_with_passphrase ~log_n:10 ~passphrase plaintext);
  close_out oc;
  let backend =
    SL.make_backend ~codex_home:home ~namespace:SL.Gateway_oauth
      ~load_key:(fun ~service:_ ~account:_ -> Ok (Some passphrase))
      ~save_key:(fun ~service:_ ~account:_ ~value:_ -> Ok ())
  in
  f backend

let get_global backend name =
  match SL.get backend B.Global name with
  | Ok (Some value) -> "ok:" ^ value
  | Ok None -> "missing"
  | Error e -> "err:" ^ e.SL.stage

let journey plaintext name = with_backend plaintext (fun b -> get_global b name)

let journey_probes =
  [
    ( "journey bare get",
      journey (file ~secrets:"{\"global/API_KEY\":\"s3cr3t\"}" ()) "API_KEY"
      = "ok:s3cr3t" );
    ( "journey version zero upgrades",
      journey (file ~version:"0" ~secrets:"{\"global/A\":\"v\"}" ()) "A"
      = "ok:v" );
    ( "journey version minus zero upgrades",
      journey (file ~version:"-0" ~secrets:"{\"global/A\":\"v\"}" ()) "A"
      = "ok:v" );
    ( "journey version two version_check",
      journey (file ~version:"2" ~secrets:"{\"global/A\":\"v\"}" ()) "A"
      = "err:version_check" );
    ( "journey version 255 version_check",
      journey (file ~version:"255" ()) "A" = "err:version_check" );
    ( "journey duplicate version deserialize",
      journey "{\"version\":1,\"version\":1,\"secrets\":{\"global/A\":\"v\"}}"
        "A"
      = "err:deserialize" );
    ( "journey duplicate secrets deserialize",
      journey
        "{\"version\":1,\"secrets\":{\"global/A\":\"v\"},\"secrets\":{}}"
        "A"
      = "err:deserialize" );
    ( "journey unknown duplicate ok",
      journey (file ~secrets:"{\"global/A\":\"v\"}" ~extra:",\"x\":1,\"x\":2" ())
        "A"
      = "ok:v" );
    ( "journey map duplicate last wins",
      journey
        (file ~secrets:"{\"global/A\":\"first\",\"global/A\":\"second\"}" ())
        "A"
      = "ok:second" );
    ( "journey missing secret",
      journey (file ()) "NOPE" = "missing" );
    ( "journey malformed json deserialize",
      journey "not json" "A" = "err:deserialize" );
    ( "journey list skips invalid sorted",
      with_backend
        (file
           ~secrets:
             "{\"global/B\":\"2\",\"junk\":\"x\",\"env/prod/A\":\"1\",\
              \"global/a\":\"bad\",\"global/A\":\"0\"}"
           ())
        (fun b ->
          match SL.list b None with
          | Ok entries ->
              String.concat ","
                (List.map
                   (fun (scope, n) -> B.secret_canonical_key scope n)
                   entries)
              = "env/prod/A,global/A,global/B"
          | Error _ -> false) );
    ( "journey list scope filter",
      with_backend
        (file ~secrets:"{\"global/A\":\"0\",\"env/prod/B\":\"1\"}" ())
        (fun b ->
          match SL.list b (Some B.Global) with
          | Ok [ (B.Global, "A") ] -> true
          | _ -> false) );
    ( "journey set empty rejected",
      with_backend (file ()) (fun b ->
          match SL.set b B.Global "A" "" with
          | Error e -> e.SL.message = "secret value must not be empty"
          | Ok () -> false) );
    ( "journey set get delete roundtrip",
      with_backend (file ()) (fun b ->
          match SL.set b B.Global "NEW_KEY" "fresh" with
          | Error _ -> false
          | Ok () ->
              get_global b "NEW_KEY" = "ok:fresh"
              &&
              (match SL.delete b B.Global "NEW_KEY" with
               | Ok true -> get_global b "NEW_KEY" = "missing"
               | _ -> false)) );
  ]

(* ---------- census copy agreement ---------- *)

let copy_probes =
  [
    ("copy bare", copy_decode (file ()) = "v1[]");
    ( "copy duplicate version rejected",
      copy_decode "{\"version\":1,\"version\":2,\"secrets\":{}}" = "none" );
    ( "copy duplicate secrets rejected",
      copy_decode "{\"version\":1,\"secrets\":{},\"secrets\":{}}" = "none" );
    ("copy minus zero version", copy_decode (file ~version:"-0" ()) = "v0[]");
    ( "copy sorted btree",
      copy_decode (file ~secrets:"{\"b\":\"2\",\"a\":\"1\"}" ())
      = "v1[a=1;b=2]" );
    ( "copy map duplicate last wins",
      copy_decode (file ~secrets:"{\"a\":\"1\",\"a\":\"2\"}" ()) = "v1[a=2]" );
    ( "copy unknown duplicate ignored",
      copy_decode (file ~extra:",\"x\":1,\"x\":2" ()) = "v1[]" );
    ( "copy agrees duplicate version",
      copy_decode "{\"version\":1,\"version\":1,\"secrets\":{}}"
      = decode "{\"version\":1,\"version\":1,\"secrets\":{}}" );
    ( "copy agrees minus zero",
      copy_decode (file ~version:"-0" ()) = decode (file ~version:"-0" ()) );
    ( "copy name nbsp trim",
      PS.secret_name_new (nbsp ^ "API_KEY" ^ nbsp) = Ok "API_KEY" );
  ]

let probes = decode_probes @ name_probes @ journey_probes @ copy_probes
let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
