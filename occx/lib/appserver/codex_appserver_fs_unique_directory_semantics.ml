(* Completeness deepening round 2: behavioral 1:1 transcription of
   request_processors/fs_processor.rs and
   fs_processor/unique_directory.rs (openai/codex 52baeae), which
   previously carried only the generic inventory note.  Validation,
   defaults, error mapping and the unique-directory claim protocol;
   the executor filesystem itself stays behind COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

(* ---------- fs_processor.rs ---------- *)
(* Every fs/* arm resolves the local environment first; without one
   the error is internal "local filesystem is not configured",
   including watch/unwatch.  io errors map InvalidInput ->
   invalid_request, everything else -> internal_error, message
   verbatim. *)

let local_filesystem_not_configured =
  E.internal_error "local filesystem is not configured"

let map_fs_error ~kind ~message =
  if kind = "invalidInput" then E.invalid_request message
  else E.internal_error message

let fs_write_file_base64_error err =
  E.invalid_request
    (Printf.sprintf "fs/writeFile requires valid base64 dataBase64: %s"
       err)

(* Option defaults: createDirectory recursive=true,
   remove recursive=true force=true, both follow symlinks;
   copy recursive is required on the wire and passes through. *)
let fs_create_directory_options recursive =
  (Option.value recursive ~default:true, true)

let fs_remove_options ~recursive ~force =
  ( Option.value recursive ~default:true,
    Option.value force ~default:true,
    true )

(* getMetadata: sizeBytes only for regular files. *)
let fs_metadata_response ~is_directory ~is_file ~is_symlink
    ~created_at_ms ~modified_at_ms ~size =
  J.Object
    [
      ("isDirectory", J.Bool is_directory);
      ("isFile", J.Bool is_file);
      ("isSymlink", J.Bool is_symlink);
      ( "createdAtMs",
        match created_at_ms with
        | Some n -> J.int n
        | None -> J.Null );
      ( "modifiedAtMs",
        match modified_at_ms with
        | Some n -> J.int n
        | None -> J.Null );
      ("sizeBytes", if is_file then J.int size else J.Null);
    ]

let fs_read_directory_entry ~file_name ~is_directory ~is_file =
  J.Object
    [
      ("fileName", J.String file_name);
      ("isDirectory", J.Bool is_directory);
      ("isFile", J.Bool is_file);
    ]

(* ---------- fs_processor/unique_directory.rs ---------- *)
(* Claim a fresh directory: validate everything before creating
   ancestors, reserve room for "-"+UUID inside a 255-byte component
   (base name at most 218 bytes), at most 16 distinct subdirectory
   names of at most 255 bytes.  Candidates are the base name, then
   -2..=-100, then five UUID-suffixed names; only AlreadyExists
   advances.  A prepare failure carries
   data.directoryClaimAttempted=false. *)

let unique_directory_max_base_name_bytes = 218
let unique_directory_max_subdirectories = 16
let unique_directory_max_name_bytes = 255
let unique_directory_numbered_candidates = 100
let unique_directory_uuid_candidates = 5

let valid_directory_name name =
  name <> "" && name <> "." && name <> ".."
  && (not (String.contains name '/'))
  && (not (String.contains name '\\'))
  && (not (String.contains name ':'))
  && not (String.contains name '\000')

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

let path_components path =
  String.split_on_char '/' path |> List.filter (fun part -> part <> "")

(* validate_path (unix arm): UTF-8 is the input type here; absolute
   and free of ".." components and NUL. *)
let validate_unique_path path =
  if
    (not (is_absolute_path path))
    || List.mem ".." (String.split_on_char '/' path)
    || String.contains path '\000'
  then
    Error
      ( "invalidInput",
        "expected an absolute path without parent traversal" )
  else Ok path

let trim_trailing_separators path =
  let rec go i =
    if i > 0 && path.[i - 1] = '/' then go (i - 1) else i
  in
  String.sub path 0 (go (String.length path))

let parent_of path =
  let trimmed = trim_trailing_separators path in
  match String.rindex_opt trimmed '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub trimmed 0 i)

let base_name_of path =
  let trimmed = trim_trailing_separators path in
  match String.rindex_opt trimmed '/' with
  | Some i ->
      String.sub trimmed (i + 1) (String.length trimmed - i - 1)
  | None -> trimmed

let strip_prefix prefix path =
  let prefix = trim_trailing_separators prefix in
  if path = prefix then Some ""
  else if
    String.length path > String.length prefix
    && String.sub path 0 (String.length prefix) = prefix
    && path.[String.length prefix] = '/'
  then
    Some
      (String.sub path (String.length prefix + 1)
         (String.length path - String.length prefix - 1))
  else None

(* Returns (parent, base_name); parent is relative to the
   resolveSymlinksThrough prefix when one is supplied. *)
let validate_unique_directory_input ~path ~resolve_symlinks_through
    ~subdirectories =
  match validate_unique_path path with
  | Error e -> Error e
  | Ok _ -> (
      match parent_of path with
      | None ->
          Error ("invalidInput", "path must have a parent directory")
      | Some parent ->
          let base_name = base_name_of path in
          if
            String.length base_name
            > unique_directory_max_base_name_bytes
            || not (valid_directory_name base_name)
          then
            Error
              ( "invalidInput",
                "path must end in a directory name of up to 218 bytes" )
          else if
            List.length subdirectories
            > unique_directory_max_subdirectories
            || List.exists
                 (fun name ->
                   String.length name > unique_directory_max_name_bytes
                   || not (valid_directory_name name))
                 subdirectories
            || List.length (List.sort_uniq String.compare subdirectories)
               <> List.length subdirectories
          then
            Error
              ( "invalidInput",
                "subdirectories must contain at most 16 distinct \
                 directory names of up to 255 bytes" )
          else
            match resolve_symlinks_through with
            | None -> Ok (parent, base_name)
            | Some prefix -> (
                match validate_unique_path prefix with
                | Error e -> Error e
                | Ok _ -> (
                    match strip_prefix prefix parent with
                    | Some relative -> Ok (relative, base_name)
                    | None ->
                        Error
                          ( "invalidInput",
                            "path must be below resolveSymlinksThrough"
                          ))))

(* Prepare failures (validation, prefix resolution, ancestor
   creation) are annotated before any candidate is attempted. *)
let unique_directory_prepare_error ~kind ~message =
  let error = map_fs_error ~kind ~message in
  match error with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (k, v) ->
             if k = "data" then
               (k, J.Object [ ("directoryClaimAttempted", J.Bool false) ])
             else (k, v))
           fields)
  | other -> other

let unique_directory_candidates ~base_name ~uuids =
  base_name
  :: (List.init
        (unique_directory_numbered_candidates - 1)
        (fun i -> Printf.sprintf "%s-%d" base_name (i + 2))
     @ List.map
         (fun uuid -> Printf.sprintf "%s-%s" base_name uuid)
         (List.filteri
            (fun i _ -> i < unique_directory_uuid_candidates)
            uuids))

(* Claim loop over an existence oracle: only AlreadyExists
   advances; any other failure aborts; exhausting every candidate
   is AlreadyExists "unable to create a unique directory". *)
let unique_directory_claim ~parent ~base_name ~uuids ~attempt =
  let rec go = function
    | [] ->
        Error ("alreadyExists", "unable to create a unique directory")
    | name :: rest -> (
        let path =
          if parent = "/" then "/" ^ name else parent ^ "/" ^ name
        in
        match attempt path with
        | Ok () -> Ok path
        | Error ("alreadyExists", _) -> go rest
        | Error e -> Error e)
  in
  go (unique_directory_candidates ~base_name ~uuids)

(* Children are best-effort: every child is attempted, a collision
   or failed verification only flips subdirectoriesCreated. *)
let unique_directory_children ~children ~attempt =
  List.fold_left
    (fun complete child -> attempt child && complete)
    true children

let verify_directory ~is_directory ~is_symlink =
  if (not is_directory) || is_symlink then
    Error ("other", "expected a real directory")
  else Ok ()

let unique_directory_response ~path ~subdirectories_created =
  J.Object
    [
      ("path", J.String path);
      ("subdirectoriesCreated", J.Bool subdirectories_created);
    ]

let transcribed_modules =
  [
    ("app-server/src/request_processors/fs_processor.rs", 231);
    ( "app-server/src/request_processors/fs_processor/unique_directory.rs",
      256 );
  ]
