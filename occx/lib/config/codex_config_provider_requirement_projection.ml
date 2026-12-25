(* model_provider_requirements.rs projection arms (round 62):
   to_config / apply, plus the io::ErrorKind tagging that
   check_model_provider carries upstream (PermissionDenied) and
   to_config carries (InvalidData).  The selection rules
   themselves (default_allowed_model_provider /
   manages_chatgpt_route / check_model_provider /
   allows_model_provider) already live in
   Codex_config_model_provider; this module adds the two
   missing bodies and the kind tags without duplicating them.

   Upstream correspondence (baseline 52baeae):
   - to_config: validate_model_providers over the managed
     definitions (config_toml.rs typed form: reserved IDs
     first, then per provider bedrock-override / aws-only /
     non-empty name / gcp credential file / validate), then
     Value::try_from(providers) under "model_providers".
     No managed definitions -> empty table; Some empty map ->
     "model_providers" present as an empty table.
   - apply: non-table config is left untouched; when
     allowed_model_providers is present the default provider
     is or_inserted (an existing model_provider is kept even
     if not allowed), local model_providers and
     openai_base_url are removed, and chatgpt_base_url is
     removed only when the requirements manage the ChatGPT
     route.  Managed definitions then extend
     config.model_providers regardless of the allowed list:
     a non-table entry is replaced by an empty table first,
     required entries overwrite same-id locals.
   HashMap iteration order upstream is unspecified, so with
   several invalid definitions which error surfaces first is
   unspecified there too; here assoc order decides.  The
   toml::Table assoc model replaces in place and appends new
   keys, as in the round-60 desktop apply projection.

   ococ overlap: no managed-provider requirements surface.
   Nothing verified to reuse. *)

module T = Codex_toml
module Prov = Codex_config_model_provider

type io_error_kind = Permission_denied | Invalid_data

type io_error = { kind : io_error_kind; message : string }

let io_error_kind_to_string = function
  | Permission_denied -> "PermissionDenied"
  | Invalid_data -> "InvalidData"

(* check_model_provider: every error arm is PermissionDenied. *)
let check_model_provider req id =
  match Prov.check_model_provider req id with
  | Ok () -> Ok ()
  | Error message -> Error { kind = Permission_denied; message }

(* validate_reserved_model_provider_ids (config_toml.rs):
   bedrock / bedrock-runtime / gcp may be overridden, openai
   only via model_catalog_url, ollama / lmstudio never.
   Conflicts are backtick-quoted and sorted. *)
let validate_reserved_model_provider_ids providers =
  let conflicts =
    providers
    |> List.filter_map (fun (id, provider) ->
           if id = Prov.openai_provider_id then
             if
               Prov.same_provider_fields provider
                 {
                   Prov.default_provider with
                   Prov.model_catalog_url = provider.Prov.model_catalog_url;
                 }
             then None
             else Some "`openai`"
           else if
             id = Prov.amazon_bedrock_provider_id
             || id = Prov.amazon_bedrock_runtime_provider_id
             || id = Prov.gcp_provider_id
           then None
           else if List.mem id Prov.reserved_model_provider_ids then
             Some (Printf.sprintf "`%s`" id)
           else None)
    |> List.sort String.compare
  in
  if conflicts = [] then Ok ()
  else
    Error
      (Printf.sprintf
         "model_providers contains reserved built-in provider IDs: \
          %s. Built-in providers cannot be overridden. Rename your \
          custom provider (for example, `openai-custom`)."
         (String.concat ", " conflicts))

(* validate_model_providers, typed form (config_toml.rs). *)
let validate_managed_providers providers =
  match validate_reserved_model_provider_ids providers with
  | Error _ as e -> e
  | Ok () ->
      let rec go = function
        | [] -> Ok ()
        | (id, provider) :: rest ->
            let bedrock =
              id = Prov.amazon_bedrock_provider_id
              || id = Prov.amazon_bedrock_runtime_provider_id
            in
            let step =
              if bedrock then
                match Prov.validate_bedrock_override provider with
                | Error message ->
                    Error (Printf.sprintf "model_providers.%s %s" id message)
                | Ok () -> Ok ()
              else if provider.Prov.aws <> None then
                Error
                  (Printf.sprintf
                     "model_providers.%s: provider aws is only \
                      supported for `amazon-bedrock` or \
                      `amazon-bedrock-runtime`"
                     id)
              else Ok ()
            in
            let step =
              match step with
              | Error _ as e -> e
              | Ok () ->
                  if
                    (not bedrock) && id <> Prov.gcp_provider_id
                    && id <> Prov.openai_provider_id
                    && String.trim provider.Prov.name = ""
                  then
                    Error
                      (Printf.sprintf
                         "model_providers.%s: provider name must not \
                          be empty"
                         id)
                  else Ok ()
            in
            let step =
              match step with
              | Error _ as e -> e
              | Ok () ->
                  if id = Prov.gcp_provider_id then
                    match Prov.validate_gcp_credential_file provider with
                    | Error message ->
                        Error
                          (Printf.sprintf "model_providers.%s: %s" id
                             message)
                    | Ok () -> Ok ()
                  else Ok ()
            in
            (match step with
            | Error _ as e -> e
            | Ok () -> (
                match Prov.validate provider with
                | Ok () -> go rest
                | Error message ->
                    Error
                      (Printf.sprintf "model_providers.%s: %s" id message)))
      in
      go providers

(* to_config: definitions are validated without local defaults;
   serialization is the serde shape (provider_to_toml_value). *)
let provider_requirements_to_config (req : Prov.provider_requirements) =
  match req.Prov.managed_providers with
  | None -> Ok (T.Table [])
  | Some providers -> (
      match validate_managed_providers providers with
      | Error message -> Error { kind = Invalid_data; message }
      | Ok () ->
          Ok
            (T.Table
               [
                 ( "model_providers",
                   T.Table
                     (List.map
                        (fun (id, provider) ->
                          (id, Prov.provider_to_toml_value provider))
                        providers) );
               ]))

let remove_key key entries =
  List.filter (fun (name, _) -> name <> key) entries

let replace_or_append key value entries =
  if List.mem_assoc key entries then
    List.map
      (fun (name, old) -> if name = key then (name, value) else (name, old))
      entries
  else entries @ [ (key, value) ]

(* apply: mutate the merged config value in place upstream;
   here a pure projection returning the new value. *)
let apply_provider_requirements config (req : Prov.provider_requirements)
    definitions =
  match config with
  | T.Table entries ->
      let entries =
        match req.Prov.allowed_model_providers with
        | None -> entries
        | Some _ ->
            let entries =
              match Prov.default_allowed_model_provider req with
              | Some id when not (List.mem_assoc "model_provider" entries) ->
                  entries @ [ ("model_provider", T.String id) ]
              | _ -> entries
            in
            let entries = remove_key "model_providers" entries in
            let entries = remove_key "openai_base_url" entries in
            if Prov.manages_chatgpt_route req then
              remove_key "chatgpt_base_url" entries
            else entries
      in
      let entries =
        match definitions with
        | T.Table defs -> (
            match List.assoc_opt "model_providers" defs with
            | Some (T.Table required) ->
                let existing =
                  match List.assoc_opt "model_providers" entries with
                  | Some (T.Table local) -> local
                  | _ -> []
                in
                let merged =
                  List.fold_left
                    (fun acc (id, value) -> replace_or_append id value acc)
                    existing required
                in
                replace_or_append "model_providers" (T.Table merged) entries
            | _ -> entries)
        | _ -> entries
      in
      T.Table entries
  | other -> other
