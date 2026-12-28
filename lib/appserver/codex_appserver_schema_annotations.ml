(* Schema annotations (T8 appserver, differential fix round
   5): schemars description/default/format/minimum rules for
   the schema generation driver.  Descriptions are doc
   comments transcribed 1:1 from upstream openai/codex
   52baeae in codex_appserver_schema_descriptions_*; keys
   Type / Type.field / Type::Variant / Type::Variant.field. *)

module J = Codex_json

(* doc-comment descriptions (schemars description source),
   transcribed 1:1 from upstream; keys Type / Type.field /
   Type::Variant / Type::Variant.field *)
let descriptions : (string, string) Hashtbl.t =
  let table = Hashtbl.create 4096 in
  List.iter
    (fun entries ->
      List.iter
        (fun (key, text) ->
          if not (Hashtbl.mem table key) then
            Hashtbl.add table key text)
        entries)
    [
      Codex_appserver_schema_descriptions_a_to_f.table;
      Codex_appserver_schema_descriptions_f_to_r.table;
      Codex_appserver_schema_descriptions_r_to_t.table;
      Codex_appserver_schema_descriptions_t_to_z.table;
    ];
  table

(* schemars doc-comment rendering (fix round 6): wrapped
   lines join with a space; paragraph breaks (\n\n) survive.
   The transcribed tables keep the source line wraps. *)
let normalize_description text =
  let buf = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if
        text.[i] = '\n'
        && i + 1 < String.length text
        && text.[i + 1] = '\n'
      then begin
        Buffer.add_string buf "\n\n";
        go (i + 2)
      end
      else if text.[i] = '\n' then begin
        (* join wrapped line: single space, unless the wrap
           already carries trailing/leading space *)
        let prev =
          if Buffer.length buf = 0 then ' '
          else Buffer.nth buf (Buffer.length buf - 1)
        in
        if prev <> ' ' && prev <> '\n' then Buffer.add_char buf ' ';
        go (i + 1)
      end
      else begin
        Buffer.add_char buf text.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* doc comments the description tables missed (fix round 6,
   verified against upstream source) *)
let description_fallback = function
  | "AttestationGenerateResponse.token" ->
      Some "Opaque client attestation token."
  | "ThreadApproveGuardianDeniedActionParams.event" ->
      Some
        "Serialized `codex_protocol::protocol::GuardianAssessmentEvent`."
  | _ -> None

let description_raw key =
  match Hashtbl.find_opt descriptions key with
  | Some _ as found -> found
  | None -> description_fallback key

let description_of key =
  match Hashtbl.find_opt descriptions key with
  | Some text -> Some (normalize_description text)
  | None -> description_fallback key

(* Custom JsonSchema types (fix round 6): named definitions
   schemars emits for types with a manual JsonSchema impl or
   #[schemars(with = ...)] / transparent-with-name, transcribed
   from upstream: AbsolutePathBuf (utils/absolute-path derive
   on PathBuf tuple + doc), LegacyAppPathString / ThreadId
   (manual String schema), ReasoningEffort (manual schema with
   description + minLength, protocol/openai_models.rs),
   AgentPath (#[schemars(with = "String")]), ThreadSource
   (manual string schema, protocol/protocol.rs),
   DesktopOnboardingEntrypoint (v2/account.rs unit enum),
   CodexErrorInfo (v2/shared.rs external enum with untagged
   Other arm -> anyOf).  Use sites are $ref, not inline. *)
let string_schema = J.Object [ ("type", J.String "string") ]

let custom_definition name : J.t option =
  match name with
  | "RequestId" ->
      (* rpc.rs untagged String|Integer(i64): schemars anyOf,
         not the descriptor-table oneOf of named arms *)
      Some
        (J.Object
           [
             ( "anyOf",
               J.Array
                 [
                   J.Object [ ("type", J.String "string") ];
                   J.Object
                     [
                       ("format", J.String "int64");
                       ("type", J.String "integer");
                     ];
                 ] );
           ])
  | "AbsolutePathBuf" ->
      Some
        (J.Object
           (match description_of "AbsolutePathBuf" with
            | Some text -> [ ("description", J.String text) ]
            | None -> [])
           )
      |> Option.map (fun schema ->
             match schema with
             | J.Object fields ->
                 J.Object (fields @ [ ("type", J.String "string") ])
             | other -> other)
  | "LegacyAppPathString" | "ThreadId" | "AgentPath"
  | "ThreadSource" ->
      Some string_schema
  | "ReasoningEffort" ->
      Some
        (J.Object
           [
             ( "description",
               J.String
                 "A non-empty reasoning effort value advertised \
                  by the model." );
             ("minLength", J.Number "1");
             ("type", J.String "string");
           ])
  | "DesktopOnboardingEntrypoint" ->
      Some
        (J.Object
           [
             ("enum", J.Array [ J.String "life_sciences" ]);
             ("type", J.String "string");
           ])
  | "CodexErrorInfo" ->
      let unit_arm wires =
        J.Object
          [
            ( "enum",
              J.Array (List.map (fun w -> J.String w) wires) );
            ("type", J.String "string");
          ]
      in
      let http_arm ?description variant wire =
        let fields =
          [
            ("additionalProperties", J.Bool false);
            ( "properties",
              J.Object
                [
                  ( wire,
                    J.Object
                      [
                        ( "properties",
                          J.Object
                            [
                              ( "httpStatusCode",
                                J.Object
                                  [
                                    ("format", J.String "uint16");
                                    ("minimum", J.Number "0.0");
                                    ( "type",
                                      J.Array
                                        [
                                          J.String "integer";
                                          J.String "null";
                                        ] );
                                  ] );
                            ] );
                        ("type", J.String "object");
                      ] );
                ] );
            ("required", J.Array [ J.String wire ]);
            ( "title",
              J.String (variant ^ "CodexErrorInfo") );
            ("type", J.String "object");
          ]
        in
        J.Object
          (match description with
           | Some text ->
               ("description", J.String text) :: fields
           | None -> fields)
      in
      Some
        (J.Object
           ([
              ( "anyOf",
                J.Array
                  ([
                     unit_arm
                       [
                         "contextWindowExceeded";
                         "sessionBudgetExceeded";
                         "usageLimitExceeded";
                         "apiKeySpendLimitExceeded";
                         "projectSpendLimitExceeded";
                         "organizationSpendLimitExceeded";
                         "gatewaySpendLimitExceeded";
                         "rateLimitExceeded";
                         "flexUnavailable";
                         "serverOverloaded";
                         "modelNotFound";
                         "policyCapacityUnavailable";
                         "inferenceHookDenied";
                         "cyberPolicy";
                         "bioPolicy";
                         "misalignmentPolicyViolation";
                         "tooManyDenials";
                         "internalServerError";
                         "unauthorized";
                         "badRequest";
                         "threadRollbackFailed";
                         "sandboxError";
                         "other";
                       ];
                     http_arm "HttpConnectionFailed"
                       "httpConnectionFailed";
                     http_arm
                       ~description:
                         "Failed to connect to the response SSE \
                          stream."
                       "ResponseStreamConnectionFailed"
                       "responseStreamConnectionFailed";
                     http_arm
                       ~description:
                         "The response SSE stream disconnected \
                          in the middle of a turn before \
                          completion."
                       "ResponseStreamDisconnected"
                       "responseStreamDisconnected";
                     http_arm
                       ~description:
                         "Reached the retry limit for \
                          responses."
                       "ResponseTooManyFailedAttempts"
                       "responseTooManyFailedAttempts";
                   ]
                  @ [
                      J.Object
                        [
                          ("additionalProperties", J.Bool false);
                          ( "description",
                            J.String
                              "Returned when `turn/start` or \
                               `turn/steer` is submitted while \
                               the current active turn cannot \
                               accept same-turn steering, for \
                               example `/review` or manual \
                               `/compact`." );
                          ( "properties",
                            J.Object
                              [
                                ( "activeTurnNotSteerable",
                                  J.Object
                                    [
                                      ( "properties",
                                        J.Object
                                          [
                                            ( "turnKind",
                                              J.Object
                                                [
                                                  ( "$ref",
                                                    J.String
                                                      "#/definitions/NonSteerableTurnKind"
                                                  );
                                                ] );
                                          ] );
                                      ( "required",
                                        J.Array
                                          [ J.String "turnKind" ] );
                                      ("type", J.String "object");
                                    ] );
                              ] );
                          ( "required",
                            J.Array
                              [ J.String "activeTurnNotSteerable" ]
                          );
                          ( "title",
                            J.String
                              "ActiveTurnNotSteerableCodexErrorInfo"
                          );
                          ("type", J.String "object");
                        ];
                      (* export.rs keep_enum_open_ended *)
                      J.Object
                        [
                          ( "type",
                            J.Array
                              [ J.String "string"; J.String "object" ]
                          );
                        ];
                    ]) );
            ]
           @
           match description_of "CodexErrorInfo" with
           | Some text -> [ ("description", J.String text) ]
           | None -> []))
  | _ -> None

let is_custom_ref name = custom_definition name <> None

(* schemars merge: description/default ride alongside the
   schema, except a bare $ref wraps into allOf (draft-07
   siblings of $ref are ignored) *)
let annotate ?description ?default schema =
  let extras =
    (match description with
     | Some text -> [ ("description", J.String text) ]
     | None -> [])
    @ (match default with
       | Some value -> [ ("default", value) ]
       | None -> [])
  in
  if extras = [] then schema
  else
    match schema with
    | J.Object [ ("$ref", _) ] ->
        J.Object (("allOf", J.Array [ schema ]) :: extras)
    | J.Object fields -> J.Object (extras @ fields)
    | J.Bool true -> J.Object extras
    | other -> other

let int_format = function
  | "NonZeroUsize" | "nonzero usize" -> "uint"
  | "NonZeroU8" -> "uint8"
  | "NonZeroU16" -> "uint16"
  | "NonZeroU32" -> "uint32"
  | "NonZeroU64" -> "uint64"
  | "i8" -> "int8"
  | "u8" -> "uint8"
  | "i16" -> "int16"
  | "u16" -> "uint16"
  | "i32" -> "int32"
  | "u32" -> "uint32"
  | "u64" -> "uint64"
  | "usize" -> "uint"
  | "isize" -> "int"
  | _ -> "int64"

(* schemars range for unsigned / NonZero integer types *)
let int_minimum kind =
  let lower = String.lowercase_ascii kind in
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length lower
      && (String.sub lower i (String.length needle) = needle
          || go (i + 1))
    in
    go 0
  in
  if contains "nonzero" then Some "1.0"
  else if
    List.mem kind
      [ "u8"; "u16"; "u32"; "u64"; "u128"; "usize" ]
  then Some "0.0"
  else None

let int_schema kind =
  J.Object
    ([ ("format", J.String (int_format kind)) ]
    @ (match int_minimum kind with
       | Some minimum -> [ ("minimum", J.Number minimum) ]
       | None -> [])
    @ [ ("type", J.String "integer") ])

let float_schema kind =
  J.Object
    [
      ( "format",
        J.String (if kind = "f32" then "float" else "double") );
      ("type", J.String "number");
    ]

