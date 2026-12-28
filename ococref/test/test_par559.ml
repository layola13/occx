(* par559: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   tui component/{command-palette,dialog-model,dialog-model-free,
   dialog-integration,dialog-open,dialog-stash,dialog-theme-list,
   dialog-variant,dialog-agent,model-options}.tsx,
   ui/{dialog,dialog-select,dialog-alert,dialog-confirm,
   dialog-prompt,dialog-help}.tsx, util/{model,connected-provider,
   form}.ts, model-preference.ts; cli-rs dialogs/{palette,model,
   free_models,variant,agent,skill,mcp,status,debug,settings,
   export,usage,theme_list,experiments,update}.rs,
   dialogs/integration/{mod,form}.rs, cli commands/auth.rs
   list/export/import + legacy decode; schema
   credential-legacy.ts, cli handlers/auth/import.ts).

   Gap fixed: the connect surface's auth import decode. It read
   entries through the stored-credential codec, so a malformed
   export file failed with that codec's wording ("credential
   entry must be an object", "missing id", "unknown credential
   type: ...") and a legacy key credential's configuration was
   accepted with any JSON values. The original decodes with the
   legacy schema (auth.rs legacy::decode): failures read
   "<message>\n  at [<index>][\"<key>\"]..." in schema field
   order, an unknown/missing value type is the union message,
   configuration must be a form answer (string/number/bool/
   string-array values) merging over metadata, and metadata is
   checked after the value's own fields. The other areas above
   were rechecked and matched; their probed edges are pinned
   below. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par559: " ^ name)

let import_error name expected text =
  let store = Credential.create_store () in
  match Auth_login.import_text store text with
  | Error message -> check name (message = expected)
  | Ok _ -> failwith ("par559: " ^ name ^ " accepted")

let entry value =
  "[{\"id\":\"cred_1\",\"integrationID\":\"openai\",\"label\":\"work\",\
   \"active\":true,\"value\":" ^ value ^ "}]"

(* --- auth.rs legacy::decode: entry shape and field order --- *)

let () =
  import_error "entry not object" "Expected object\n  at [1]"
    "[{\"id\":\"a\",\"integrationID\":\"x\",\"label\":\"l\",\"active\":true,\
     \"value\":{\"type\":\"key\",\"key\":\"k\"}},42]";
  import_error "missing id" "Missing key\n  at [0][\"id\"]" "[{}]";
  import_error "id not string" "Expected Credential.ID\n  at [0][\"id\"]"
    "[{\"id\":1}]";
  import_error "integration id not string"
    "Expected Integration.ID\n  at [0][\"integrationID\"]"
    "[{\"id\":\"a\",\"integrationID\":2}]";
  import_error "label not string" "Expected string\n  at [0][\"label\"]"
    "[{\"id\":\"a\",\"integrationID\":\"x\",\"label\":null}]";
  import_error "active missing" "Missing key\n  at [0][\"active\"]"
    "[{\"id\":\"a\",\"integrationID\":\"x\",\"label\":\"l\"}]";
  import_error "active not bool" "Expected boolean\n  at [0][\"active\"]"
    "[{\"id\":\"a\",\"integrationID\":\"x\",\"label\":\"l\",\"active\":\"yes\"}]";
  import_error "value missing" "Missing key\n  at [0][\"value\"]"
    "[{\"id\":\"a\",\"integrationID\":\"x\",\"label\":\"l\",\"active\":false}]";
  let union =
    "Expected { readonly \"type\": \"oauth\", ... } | { readonly \"type\": \
     \"key\", ... } | { readonly \"type\": \"external\", ... }\n  at \
     [0][\"value\"]"
  in
  import_error "value not object" union (entry "42");
  import_error "value type missing" union (entry "{\"key\":\"k\"}");
  import_error "value type unknown" union
    (entry "{\"type\":\"weird\",\"key\":\"k\"}");
  import_error "value type not string" union
    (entry "{\"type\":1,\"key\":\"k\"}")

(* --- legacy credential values --- *)

let () =
  import_error "key missing" "Missing key\n  at [0][\"value\"][\"key\"]"
    (entry "{\"type\":\"key\"}");
  import_error "oauth method id"
    "Expected Integration.MethodID\n  at [0][\"value\"][\"methodID\"]"
    (entry "{\"type\":\"oauth\",\"methodID\":1}");
  import_error "oauth expires missing"
    "Missing key\n  at [0][\"value\"][\"expires\"]"
    (entry
       "{\"type\":\"oauth\",\"methodID\":\"m\",\"refresh\":\"r\",\
        \"access\":\"a\"}");
  import_error "oauth expires not number"
    "Expected number\n  at [0][\"value\"][\"expires\"]"
    (entry
       "{\"type\":\"oauth\",\"methodID\":\"m\",\"refresh\":\"r\",\
        \"access\":\"a\",\"expires\":\"soon\"}");
  import_error "oauth expires fractional"
    "Expected an integer\n  at [0][\"value\"][\"expires\"]"
    (entry
       "{\"type\":\"oauth\",\"methodID\":\"m\",\"refresh\":\"r\",\
        \"access\":\"a\",\"expires\":1.5}");
  import_error "oauth expires negative"
    "Expected an integer\n  at [0][\"value\"][\"expires\"]"
    (entry
       "{\"type\":\"oauth\",\"methodID\":\"m\",\"refresh\":\"r\",\
        \"access\":\"a\",\"expires\":-1}");
  (* metadata is checked after the value's own fields *)
  import_error "metadata after key"
    "Missing key\n  at [0][\"value\"][\"key\"]"
    (entry "{\"type\":\"key\",\"metadata\":42}");
  import_error "metadata not object"
    "Expected object\n  at [0][\"value\"][\"metadata\"]"
    (entry "{\"type\":\"key\",\"key\":\"k\",\"metadata\":42}");
  (* an oauth/external configuration is an unknown field: dropped,
     never validated as a form answer *)
  let store = Credential.create_store () in
  (match
     Auth_login.import_text store
       (entry
          "{\"type\":\"external\",\"methodID\":\"m\",\
           \"configuration\":{\"nested\":{\"deep\":1}}}")
   with
   | Ok summary -> check "external configuration dropped" (summary = "Imported 1 credential")
   | Error message -> failwith ("par559: external configuration: " ^ message))

(* --- legacy key configuration is a form answer over metadata --- *)

let () =
  import_error "configuration not object"
    "Expected object\n  at [0][\"value\"][\"configuration\"]"
    (entry "{\"type\":\"key\",\"key\":\"k\",\"configuration\":[1]}");
  import_error "configuration object value"
    "Expected Form.Value\n  at [0][\"value\"][\"configuration\"][\"opts\"]"
    (entry
       "{\"type\":\"key\",\"key\":\"k\",\"configuration\":{\"opts\":{}}}");
  import_error "configuration null value"
    "Expected Form.Value\n  at [0][\"value\"][\"configuration\"][\"opts\"]"
    (entry
       "{\"type\":\"key\",\"key\":\"k\",\"configuration\":{\"opts\":null}}");
  import_error "configuration array non-string"
    "Expected string\n  at [0][\"value\"][\"configuration\"][\"tags\"][1]"
    (entry
       "{\"type\":\"key\",\"key\":\"k\",\"configuration\":{\"tags\":[\"a\",2]}}");
  (* configuration is validated before metadata is checked *)
  import_error "configuration before metadata"
    "Expected Form.Value\n  at [0][\"value\"][\"configuration\"][\"opts\"]"
    (entry
       "{\"type\":\"key\",\"key\":\"k\",\"metadata\":42,\
        \"configuration\":{\"opts\":{}}}");
  let store = Credential.create_store () in
  (match
     Auth_login.import_text store
       (entry
          "{\"type\":\"key\",\"key\":\"k\",\
           \"metadata\":{\"keep\":1,\"mode\":\"old\"},\
           \"configuration\":{\"mode\":\"new\",\"tags\":[\"a\"],\"n\":2}}")
   with
   | Ok _ -> ()
   | Error message -> failwith ("par559: configuration merge: " ^ message));
  match Credential.all store with
  | [ { Credential.value = Credential.Key { metadata = Some metadata; _ }; _ } ]
    ->
      check "configuration wins, metadata position kept"
        (metadata
         = [
             ("keep", Json.Number "1");
             ("mode", Json.String "new");
             ("tags", Json.Array [ Json.String "a" ]);
             ("n", Json.Number "2");
           ])
  | _ -> failwith "par559: configuration merge shape"

(* --- connect edges rechecked (dialog-integration.tsx) --- *)

let () =
  (* OAUTH_CODE /[A-Z0-9]{4}-[A-Z0-9]{4,5}/: leftmost, greedy tail *)
  check "oauth code greedy tail"
    (Connect.oauth_code "enter ABCD-EFGHIJ now" = Some "ABCD-EFGHI");
  check "oauth code leftmost start"
    (Connect.oauth_code "ABCDE-1234" = Some "BCDE-1234");
  check "oauth code short tail"
    (Connect.oauth_code "ABCD-EFG" = None);
  check "connection summary env"
    (Connect.connection_summary
       [ Auth_models.Env_connection { name = "OPENAI_API_KEY"; status = None } ]
     = "$OPENAI_API_KEY");
  check "connection summary count"
    (Connect.connection_summary
       [
         Auth_models.Env_connection { name = "A"; status = None };
         Auth_models.Env_connection { name = "B"; status = None };
       ]
     = "2 connections")

(* --- model edges rechecked (util/model.ts, connected-provider.ts) --- *)

let () =
  let model : Tui_util.model_ref =
    { provider_id = "openai"; model_id = "gpt"; variant = Some "" }
  in
  check "format ref empty variant" (Tui_util.format_model_ref model = "openai/gpt/");
  check "switch label empty variant hidden"
    (Tui_util.switch_label
       ~models:[ ("openai", "gpt", "GPT") ]
       model
     = "Switched model to GPT");
  check "switch label same model variant"
    (Tui_util.switch_label ~previous:model
       { model with variant = None }
     = "Switched variant to default");
  check "connected deprecated only"
    (not
       (Tui_util.has_connected_provider ~integration_connection_counts:[]
          ~provider_ids:[ "openai" ]
          ~models:[ ("openai", Some "deprecated") ]));
  check "connected opencode catalog only"
    (not
       (Tui_util.has_connected_provider ~integration_connection_counts:[]
          ~provider_ids:[ "opencode" ]
          ~models:[ ("opencode", None) ]));
  check "connected listed provider model"
    (Tui_util.has_connected_provider ~integration_connection_counts:[]
       ~provider_ids:[ "openai" ]
       ~models:[ ("openai", Some "beta") ]);
  print_endline "test_par559 ok"
