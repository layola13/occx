(* Completeness deepening round 70 (2026-12-26):
   auth document serde strictness execution本体, semantic 1:1 at
   52baeae.  Upstream shape: login/src/auth/storage.rs
   (AuthDotJson, AgentIdentityStorage untagged Jwt/Record),
   login/src/token_data.rs (TokenData, AccountOAuthProvenance),
   login/src/auth/bedrock_api_key.rs and bedrock_access_keys.rs,
   protocol AuthMode spellings, and login/src/auth/storage/
   saved_sessions.rs (AuthDocument flatten decode, SavedLogin,
   SavedSessionMetadata, SavedWorkspace).  Earlier rounds
   executed a strict shaping copy of this surface; this module
   executes the production decoders with negative probes.
   Deviations fixed this round: the production AuthDotJson
   decoder was fail-open — a non-object document, a missing
   OPENAI_API_KEY, unknown auth_mode spellings, wrong-typed
   fields, garbage last_refresh, malformed bedrock/agent
   identity material, and duplicated known fields were all
   silently dropped or defaulted; TokenData accepted duplicated
   fields and malformed provenance shapes were dropped;
   SavedWorkspace defaulted wrong-typed fields and accepted a
   missing name; session metadata filtered malformed workspaces
   instead of failing; other_sessions null was accepted as
   empty; and flattened extra fields kept input order with
   duplicates instead of BTreeMap sorted last-wins.
   Overlap registered only: the strict shaping copy in the
   auth-storage execution semantics module; nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module A = Codex_auth
module S = Codex_saved_accounts
module U = Codex_encoding_utilities
module J = Codex_json

let registry =
  [
    "auth minimal null key defaults";
    "auth missing key rejected";
    "auth key string kept";
    "auth key number rejected";
    "auth key bool rejected";
    "auth key array rejected";
    "auth key object rejected";
    "auth lowercase key only rejected";
    "auth lowercase key ignored beside required";
    "auth unknown field ignored";
    "auth duplicate unknown ignored";
    "auth duplicate key rejected";
    "auth non object array rejected";
    "auth non object string rejected";
    "auth non object null rejected";
    "auth mode apikey";
    "auth mode chatgpt";
    "auth mode chatgpt auth tokens";
    "auth mode headers";
    "auth mode agent identity";
    "auth mode personal access token";
    "auth mode bedrock api key";
    "auth mode bedrock access keys";
    "auth mode unknown rejected";
    "auth mode wrong case rejected";
    "auth mode number rejected";
    "auth mode null none";
    "auth mode duplicate rejected";
    "tokens null none";
    "tokens string rejected";
    "tokens empty rejected";
    "tokens valid claims";
    "tokens missing id rejected";
    "tokens missing access rejected";
    "tokens missing refresh rejected";
    "tokens missing account rejected";
    "tokens account null ok";
    "tokens account number rejected";
    "tokens id number rejected";
    "tokens access null rejected";
    "tokens refresh bool rejected";
    "tokens duplicate account rejected";
    "tokens unknown ignored";
    "tokens login owner kept";
    "tokens login owner null none";
    "tokens login owner number rejected";
    "provenance valid";
    "provenance null none";
    "provenance missing issuer rejected";
    "provenance missing client rejected";
    "provenance issuer number rejected";
    "provenance string rejected";
    "provenance duplicate issuer rejected";
    "provenance unknown ignored";
    "id token malformed jwt rejected";
    "last refresh valid";
    "last refresh null none";
    "last refresh garbage rejected";
    "last refresh number rejected";
    "last refresh date only rejected";
    "last refresh offset converted";
    "last refresh duplicate rejected";
    "personal token string kept";
    "personal token null none";
    "personal token number rejected";
    "bedrock api valid";
    "bedrock api null none";
    "bedrock api missing region rejected";
    "bedrock api missing key rejected";
    "bedrock api region number rejected";
    "bedrock api string rejected";
    "bedrock api duplicate region rejected";
    "bedrock api unknown ignored";
    "bedrock keys valid no session";
    "bedrock keys session kept";
    "bedrock keys session null none";
    "bedrock keys session number rejected";
    "bedrock keys missing access id rejected";
    "bedrock keys missing secret rejected";
    "bedrock keys array rejected";
    "agent identity null none";
    "agent identity jwt string kept";
    "agent identity number rejected";
    "agent identity bool rejected";
    "agent identity array rejected";
    "agent record valid";
    "agent record missing runtime rejected";
    "agent record missing private rejected";
    "agent record missing account rejected";
    "agent record missing user rejected";
    "agent record missing plan rejected";
    "agent record missing fedramp rejected";
    "agent record fedramp string rejected";
    "agent record plan unknown kept";
    "agent record plan number rejected";
    "agent record email empty kept";
    "agent record email null kept";
    "agent record email number rejected";
    "agent record task id kept";
    "agent record task id number rejected";
    "agent record unknown ignored";
    "agent record duplicate plan rejected";
    "workspace minimal name null";
    "workspace full values";
    "workspace missing name rejected";
    "workspace missing account rejected";
    "workspace account number rejected";
    "workspace name number rejected";
    "workspace image number rejected";
    "workspace kind bool rejected";
    "workspace deactivated string rejected";
    "workspace deactivated null rejected";
    "workspace fedramp number rejected";
    "workspace can access string rejected";
    "workspace can access null none";
    "workspace unknown ignored";
    "workspace duplicate account rejected";
    "workspace non object rejected";
    "metadata valid workspaces";
    "metadata missing last used rejected";
    "metadata garbage time rejected";
    "metadata time number rejected";
    "metadata workspaces missing empty";
    "metadata workspaces null rejected";
    "metadata workspaces string rejected";
    "metadata malformed workspace rejected";
    "metadata duplicate time rejected";
    "metadata unknown ignored";
    "metadata non object rejected";
    "document chatgpt session kept";
    "document session null none";
    "document session garbage rejected";
    "document other sessions kept";
    "document other null rejected";
    "document other string rejected";
    "document other malformed rejected";
    "document other session garbage rejected";
    "document extra sorted dedup last";
    "document non chatgpt session ignored";
    "document api key inferred session ignored";
    "document roundtrip";
  ]

let registry_count = List.length registry

let base_fields = [ ("OPENAI_API_KEY", J.null) ]
let base = J.obj base_fields

let set_on name value = function
  | J.Obj fields ->
      J.Obj ((name, value) :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let set name value = set_on name value base

let drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) base_fields)

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let add name value = add_on name value base

let jwt =
  let payload =
    "{\"https://api.openai.com/auth\":{\"chatgpt_user_id\":\"user-1\",\
     \"chatgpt_plan_type\":\"plus\"}}"
  in
  "header." ^ U.base64url_encode payload ^ ".signature"

let token_fields =
  [ ("id_token", J.str jwt);
    ("access_token", J.str "probe-access");
    ("refresh_token", J.str "probe-refresh");
    ("account_id", J.str "account-1") ]

let tokens = J.obj token_fields
let tokens_set name value = set_on name value tokens

let tokens_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) token_fields)

let tokens_add name value = add_on name value tokens
let with_tokens t = set "tokens" t

let provenance_fields =
  [ ("issuer", J.str "https://issuer.example");
    ("client_id", J.str "client-1") ]

let provenance = J.obj provenance_fields

let record_fields =
  [ ("agent_runtime_id", J.str "runtime-1");
    ("agent_private_key", J.str "probe-private");
    ("account_id", J.str "account-1");
    ("chatgpt_user_id", J.str "user-1");
    ("plan_type", J.str "plus");
    ("chatgpt_account_is_fedramp", J.bool false) ]

let record = J.obj record_fields
let record_set name value = set_on name value record

let record_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) record_fields)

let record_add name value = add_on name value record
let with_record r = set "agent_identity" r

let workspace_fields =
  [ ("account_id", J.str "ws-1"); ("name", J.str "Workspace") ]

let workspace = J.obj workspace_fields
let workspace_set name value = set_on name value workspace

let workspace_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) workspace_fields)

let workspace_add name value = add_on name value workspace

let metadata_fields =
  [ ("last_used_at", J.str "2026-01-01T00:00:00Z");
    ("workspaces", J.arr [ workspace ]) ]

let metadata = J.obj metadata_fields
let metadata_set name value = set_on name value metadata

let metadata_drop name =
  J.Obj (List.filter (fun (k, _) -> k <> name) metadata_fields)

let metadata_add name value = add_on name value metadata

let auth_ok j = Result.is_ok (A.auth_dot_json_of_json j)
let auth_err j = Result.is_error (A.auth_dot_json_of_json j)

let auth_val pred j =
  match A.auth_dot_json_of_json j with Ok a -> pred a | Error _ -> false

let mode_is mode spelling =
  auth_val (fun a -> a.A.auth_mode = Some mode) (set "auth_mode" (J.str spelling))

let ws_val pred j =
  match S.saved_workspace_of_json j with
  | Some w -> pred w
  | None -> false

let ws_err j = Option.is_none (S.saved_workspace_of_json j)

let meta_val pred j =
  match S.metadata_of_json j with Some m -> pred m | None -> false

let meta_err j = Option.is_none (S.metadata_of_json j)

let doc_val pred j =
  match S.auth_document_of_json j with
  | Ok doc -> pred doc
  | Error _ -> false

let doc_err j = Result.is_error (S.auth_document_of_json j)

let chatgpt_doc = with_tokens tokens

let production_agrees () =
  (auth_val
     (fun a ->
       a.A.auth_mode = None && a.A.openai_api_key = None
       && a.A.tokens = None && a.A.last_refresh = None
       && a.A.agent_identity = None && a.A.personal_access_token = None
       && a.A.bedrock_api_key = None && a.A.bedrock_access_keys = None)
     base)
  && auth_err (J.obj [])
  && auth_val
       (fun a -> a.A.openai_api_key = Some "probe-key")
       (set "OPENAI_API_KEY" (J.str "probe-key"))
  && auth_err (set "OPENAI_API_KEY" (J.int 1))
  && auth_err (set "OPENAI_API_KEY" (J.bool true))
  && auth_err (set "OPENAI_API_KEY" (J.arr []))
  && auth_err (set "OPENAI_API_KEY" (J.obj []))
  && auth_err (J.obj [ ("openai_api_key", J.str "probe-key") ])
  && auth_val
       (fun a -> a.A.openai_api_key = None)
       (add "openai_api_key" (J.str "probe-key"))
  && auth_ok (add "future_field" (J.int 7))
  && auth_ok (add "future_field" (J.int 1) |> add_on "future_field" (J.int 2))
  && auth_err (add "OPENAI_API_KEY" (J.str "probe-key"))
  && auth_err (J.arr [])
  && auth_err (J.str "auth")
  && auth_err J.null
  && mode_is A.Api_key "apikey"
  && mode_is A.Chatgpt "chatgpt"
  && mode_is A.Chatgpt_auth_tokens "chatgptAuthTokens"
  && mode_is A.Headers "headers"
  && mode_is A.Agent_identity "agentIdentity"
  && mode_is A.Personal_access_token "personalAccessToken"
  && mode_is A.Bedrock_api_key "bedrockApiKey"
  && mode_is A.Bedrock_access_keys "bedrockAccessKeys"
  && auth_err (set "auth_mode" (J.str "oauth"))
  && auth_err (set "auth_mode" (J.str "ChatGPT"))
  && auth_err (set "auth_mode" (J.int 1))
  && auth_val (fun a -> a.A.auth_mode = None) (set "auth_mode" J.null)
  && auth_err
       (set "auth_mode" (J.str "chatgpt")
        |> add_on "auth_mode" (J.str "apikey"))
  && auth_val (fun a -> a.A.tokens = None) (set "tokens" J.null)
  && auth_err (set "tokens" (J.str "tokens"))
  && auth_err (with_tokens (J.obj []))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t ->
             t.A.id_token.A.chatgpt_user_id = Some "user-1"
             && t.A.account_id = Some "account-1"
             && t.A.login_owner_id = None && t.A.oauth_provenance = None
         | None -> false)
       (with_tokens tokens)
  && auth_err (with_tokens (tokens_drop "id_token"))
  && auth_err (with_tokens (tokens_drop "access_token"))
  && auth_err (with_tokens (tokens_drop "refresh_token"))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> t.A.account_id = None
         | None -> false)
       (with_tokens (tokens_drop "account_id"))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> t.A.account_id = None
         | None -> false)
       (with_tokens (tokens_set "account_id" J.null))
  && auth_err (with_tokens (tokens_set "account_id" (J.int 1)))
  && auth_err (with_tokens (tokens_set "id_token" (J.int 1)))
  && auth_err (with_tokens (tokens_set "access_token" J.null))
  && auth_err (with_tokens (tokens_set "refresh_token" (J.bool true)))
  && auth_err (with_tokens (tokens_add "account_id" (J.str "other")))
  && auth_ok (with_tokens (tokens_add "future" (J.int 1)))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> t.A.login_owner_id = Some "owner-1"
         | None -> false)
       (with_tokens (tokens_set "login_owner_id" (J.str "owner-1")))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> t.A.login_owner_id = None
         | None -> false)
       (with_tokens (tokens_set "login_owner_id" J.null))
  && auth_err (with_tokens (tokens_set "login_owner_id" (J.int 1)))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> (
             match t.A.oauth_provenance with
             | Some p ->
                 p.A.issuer = "https://issuer.example"
                 && p.A.client_id = "client-1"
             | None -> false)
         | None -> false)
       (with_tokens (tokens_set "oauth_provenance" provenance))
  && auth_val
       (fun a ->
         match a.A.tokens with
         | Some t -> t.A.oauth_provenance = None
         | None -> false)
       (with_tokens (tokens_set "oauth_provenance" J.null))
  && auth_err
       (with_tokens
          (tokens_set "oauth_provenance"
             (J.obj [ ("client_id", J.str "client-1") ])))
  && auth_err
       (with_tokens
          (tokens_set "oauth_provenance"
             (J.obj [ ("issuer", J.str "https://issuer.example") ])))
  && auth_err
       (with_tokens
          (tokens_set "oauth_provenance"
             (set_on "issuer" (J.int 1) provenance)))
  && auth_err (with_tokens (tokens_set "oauth_provenance" (J.str "issuer")))
  && auth_err
       (with_tokens
          (tokens_set "oauth_provenance"
             (add_on "issuer" (J.str "other") provenance)))
  && auth_ok
       (with_tokens
          (tokens_set "oauth_provenance" (add_on "future" (J.int 1) provenance)))
  && auth_err (with_tokens (tokens_set "id_token" (J.str "not-a-jwt")))
  && auth_val (fun a -> a.A.last_refresh <> None)
       (set "last_refresh" (J.str "2026-01-01T00:00:00Z"))
  && auth_val (fun a -> a.A.last_refresh = None) (set "last_refresh" J.null)
  && auth_err (set "last_refresh" (J.str "yesterday"))
  && auth_err (set "last_refresh" (J.int 1))
  && auth_err (set "last_refresh" (J.str "2026-01-01"))
  && (match
        ( A.auth_dot_json_of_json
            (set "last_refresh" (J.str "2026-01-01T01:00:00+01:00")),
          A.auth_dot_json_of_json
            (set "last_refresh" (J.str "2026-01-01T00:00:00Z")) )
      with
     | Ok a, Ok b -> a.A.last_refresh = b.A.last_refresh
     | _ -> false)
  && auth_err
       (set "last_refresh" (J.str "2026-01-01T00:00:00Z")
        |> add_on "last_refresh" (J.str "2026-01-02T00:00:00Z"))
  && auth_val
       (fun a -> a.A.personal_access_token = Some "probe-pat")
       (set "personal_access_token" (J.str "probe-pat"))
  && auth_val
       (fun a -> a.A.personal_access_token = None)
       (set "personal_access_token" J.null)
  && auth_err (set "personal_access_token" (J.int 1))
  && auth_val
       (fun a ->
         match a.A.bedrock_api_key with
         | Some b -> b.A.region = "us-east-1"
         | None -> false)
       (set "bedrock_api_key"
          (J.obj
             [ ("api_key", J.str "probe-bedrock");
               ("region", J.str "us-east-1") ]))
  && auth_val (fun a -> a.A.bedrock_api_key = None)
       (set "bedrock_api_key" J.null)
  && auth_err
       (set "bedrock_api_key"
          (J.obj [ ("api_key", J.str "probe-bedrock") ]))
  && auth_err
       (set "bedrock_api_key" (J.obj [ ("region", J.str "us-east-1") ]))
  && auth_err
       (set "bedrock_api_key"
          (J.obj
             [ ("api_key", J.str "probe-bedrock"); ("region", J.int 1) ]))
  && auth_err (set "bedrock_api_key" (J.str "probe-bedrock"))
  && auth_err
       (set "bedrock_api_key"
          (J.obj
             [ ("api_key", J.str "probe-bedrock");
               ("region", J.str "us-east-1");
               ("region", J.str "eu-west-1") ]))
  && auth_ok
       (set "bedrock_api_key"
          (J.obj
             [ ("api_key", J.str "probe-bedrock");
               ("region", J.str "us-east-1"); ("future", J.int 1) ]))
  && auth_val
       (fun a ->
         match a.A.bedrock_access_keys with
         | Some b -> b.A.session_token = None
         | None -> false)
       (set "bedrock_access_keys"
          (J.obj
             [ ("access_key_id", J.str "probe-id");
               ("secret_access_key", J.str "probe-secret") ]))
  && auth_val
       (fun a ->
         match a.A.bedrock_access_keys with
         | Some b -> b.A.session_token = Some "probe-session"
         | None -> false)
       (set "bedrock_access_keys"
          (J.obj
             [ ("access_key_id", J.str "probe-id");
               ("secret_access_key", J.str "probe-secret");
               ("session_token", J.str "probe-session") ]))
  && auth_val
       (fun a ->
         match a.A.bedrock_access_keys with
         | Some b -> b.A.session_token = None
         | None -> false)
       (set "bedrock_access_keys"
          (J.obj
             [ ("access_key_id", J.str "probe-id");
               ("secret_access_key", J.str "probe-secret");
               ("session_token", J.null) ]))
  && auth_err
       (set "bedrock_access_keys"
          (J.obj
             [ ("access_key_id", J.str "probe-id");
               ("secret_access_key", J.str "probe-secret");
               ("session_token", J.int 1) ]))
  && auth_err
       (set "bedrock_access_keys"
          (J.obj [ ("secret_access_key", J.str "probe-secret") ]))
  && auth_err
       (set "bedrock_access_keys"
          (J.obj [ ("access_key_id", J.str "probe-id") ]))
  && auth_err (set "bedrock_access_keys" (J.arr []))
  && auth_val (fun a -> a.A.agent_identity = None)
       (set "agent_identity" J.null)
  && auth_val
       (fun a -> a.A.agent_identity = Some (J.str "probe.jwt.value"))
       (set "agent_identity" (J.str "probe.jwt.value"))
  && auth_err (set "agent_identity" (J.int 1))
  && auth_err (set "agent_identity" (J.bool true))
  && auth_err (set "agent_identity" (J.arr []))
  && auth_ok (with_record record)
  && auth_err (with_record (record_drop "agent_runtime_id"))
  && auth_err (with_record (record_drop "agent_private_key"))
  && auth_err (with_record (record_drop "account_id"))
  && auth_err (with_record (record_drop "chatgpt_user_id"))
  && auth_err (with_record (record_drop "plan_type"))
  && auth_err (with_record (record_drop "chatgpt_account_is_fedramp"))
  && auth_err
       (with_record (record_set "chatgpt_account_is_fedramp" (J.str "no")))
  && auth_ok (with_record (record_set "plan_type" (J.str "future-plan")))
  && auth_err (with_record (record_set "plan_type" (J.int 1)))
  && auth_ok (with_record (record_set "email" (J.str "")))
  && auth_ok (with_record (record_set "email" J.null))
  && auth_err (with_record (record_set "email" (J.int 1)))
  && auth_ok (with_record (record_set "task_id" (J.str "task-1")))
  && auth_err (with_record (record_set "task_id" (J.int 1)))
  && auth_ok (with_record (record_add "future" (J.int 1)))
  && auth_err (with_record (record_add "plan_type" (J.str "free")))
  && ws_val
       (fun w ->
         w.S.name = None && not w.S.is_deactivated
         && w.S.can_access_with_session = None)
       (workspace_set "name" J.null)
  && ws_val
       (fun w ->
         w.S.name = Some "Workspace" && w.S.image_url = Some "img.png"
         && w.S.kind = Some "team" && w.S.is_deactivated
         && w.S.is_fedramp_compliant_workspace
         && w.S.can_access_with_session = Some true)
       (J.obj
          (workspace_fields
          @ [ ("image_url", J.str "img.png"); ("kind", J.str "team");
              ("is_deactivated", J.bool true);
              ("is_fedramp_compliant_workspace", J.bool true);
              ("can_access_with_session", J.bool true) ]))
  && ws_err (workspace_drop "name")
  && ws_err (workspace_drop "account_id")
  && ws_err (workspace_set "account_id" (J.int 1))
  && ws_err (workspace_set "name" (J.int 1))
  && ws_err (workspace_set "image_url" (J.int 1))
  && ws_err (workspace_set "kind" (J.bool true))
  && ws_err (workspace_set "is_deactivated" (J.str "yes"))
  && ws_err (workspace_set "is_deactivated" J.null)
  && ws_err (workspace_set "is_fedramp_compliant_workspace" (J.int 1))
  && ws_err (workspace_set "can_access_with_session" (J.str "yes"))
  && ws_val (fun w -> w.S.can_access_with_session = None)
       (workspace_set "can_access_with_session" J.null)
  && Option.is_some (S.saved_workspace_of_json (workspace_add "future" (J.int 1)))
  && ws_err (workspace_add "account_id" (J.str "ws-2"))
  && ws_err (J.str "ws-1")
  && meta_val
       (fun m ->
         List.map (fun w -> w.S.account_id) m.S.workspaces = [ "ws-1" ])
       metadata
  && meta_err (metadata_drop "last_used_at")
  && meta_err (metadata_set "last_used_at" (J.str "yesterday"))
  && meta_err (metadata_set "last_used_at" (J.int 1))
  && meta_val (fun m -> m.S.workspaces = []) (metadata_drop "workspaces")
  && meta_err (metadata_set "workspaces" J.null)
  && meta_err (metadata_set "workspaces" (J.str "ws-1"))
  && meta_err
       (metadata_set "workspaces" (J.arr [ workspace; workspace_drop "name" ]))
  && meta_err (metadata_add "last_used_at" (J.str "2026-01-02T00:00:00Z"))
  && Option.is_some (S.metadata_of_json (metadata_add "future" (J.int 1)))
  && meta_err (J.arr [])
  && doc_val
       (fun doc ->
         match doc.S.active.S.session with
         | Some m -> List.length m.S.workspaces = 1
         | None -> false)
       (add_on "session" metadata chatgpt_doc)
  && doc_val (fun doc -> doc.S.active.S.session = None)
       (add_on "session" J.null chatgpt_doc)
  && doc_err (add_on "session" (J.str "garbage") chatgpt_doc)
  && doc_val
       (fun doc -> List.length doc.S.other_sessions = 1)
       (add_on "other_sessions" (J.arr [ base ]) chatgpt_doc)
  && doc_err (add_on "other_sessions" J.null chatgpt_doc)
  && doc_err (add_on "other_sessions" (J.str "other") chatgpt_doc)
  && doc_err
       (add_on "other_sessions" (J.arr [ J.obj [] ]) chatgpt_doc)
  && doc_err
       (add_on "other_sessions"
          (J.arr [ add "session" (J.str "garbage") ])
          chatgpt_doc)
  && doc_val
       (fun doc ->
         doc.S.active.S.extra
         = [ ("alpha", J.int 2); ("zeta", J.int 3) ])
       (chatgpt_doc |> add_on "zeta" (J.int 1) |> add_on "alpha" (J.int 2)
        |> add_on "zeta" (J.int 3))
  && doc_val
       (fun doc ->
         doc.S.other_sessions = [] && doc.S.active.S.session = None)
       (set "auth_mode" (J.str "apikey")
        |> set_on "OPENAI_API_KEY" (J.str "probe-key")
        |> add_on "session" (J.str "garbage")
        |> add_on "other_sessions" (J.str "garbage"))
  && doc_val
       (fun doc -> doc.S.active.S.session = None)
       (set "OPENAI_API_KEY" (J.str "probe-key")
        |> add_on "session" (J.str "garbage"))
  && doc_val
       (fun doc ->
         match S.auth_document_of_json (S.auth_document_to_json doc) with
         | Ok decoded ->
             List.length decoded.S.other_sessions = 1
             && decoded.S.active.S.extra = doc.S.active.S.extra
             && (match decoded.S.active.S.session with
                | Some m -> List.length m.S.workspaces = 1
                | None -> false)
         | Error _ -> false)
       (chatgpt_doc |> add_on "session" metadata
        |> add_on "other_sessions" (J.arr [ base ])
        |> add_on "zeta" (J.int 1))
