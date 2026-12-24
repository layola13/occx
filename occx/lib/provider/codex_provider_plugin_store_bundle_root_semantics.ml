(* Completeness deepening round 14 (2026-12-25): plugin store
   and remote-bundle install root supply, semantic 1:1 at
   52baeae.  Transcribes the本体 the generic engine only pinned
   in codex_provider_surface_plugin /
   codex_provider_census_media_plugin for:
   plugin-materialization/src/store.rs (+ store/writer.rs) and
   remote_bundle.rs download/install/extract entry points.

   Store operations are real filesystem work over the supplied
   codex_home (install staging + atomic root replacement with
   backup restore, receipt staging/persist/backfill, entry-state
   rechecks, old-version retention, writer gate).  Bundle
   download/verify are injected outcomes when supplied, and
   otherwise the real download + archive verification from
   Codex_provider_plugin_bundle_download_verification_root_
   semantics (round 15); staging,
   extraction, manifest preparation and publication of a
   downloaded bundle are real.  Copy complete first; literals
   verbatim.  Overlap reused, not replaced: root supply, entry
   classification, receipt contents and version/name gates from
   Codex_provider_plugin_root_semantics, manifest/command
   migration from the command-manifest module, tar.gz unpack
   and entry-state read from the archive-reconcile module.

   JSON boundary convention (as registered): [self] (store
   codex_home, writer gate) is real module state unless a
   parameter object carries ["codex_home"] / ["home"] /
   ["store"] / ["gate"], settable via [set_store_json] /
   [set_gate_json].  Bundle bytes cross as in the archive
   module.  Results are [{ok:true, value|...}] /
   [{ok:false, error:{variant,message}}] with upstream
   PluginStoreError / RemotePluginBundleInstallError variant
   names; Option entries return the value or JSON null. *)

module J = Codex_json
module R = Codex_provider_plugin_root_semantics
module M = Codex_provider_plugin_command_manifest_root_semantics
module A = Codex_provider_plugin_archive_reconcile_root_semantics
module D =
  Codex_provider_plugin_bundle_download_verification_root_semantics

let registry_count = 17
let codex_provider_plugin_store_bundle_root_registry_count = registry_count

let remote_plugin_bundle_max_download_bytes = 100 * 1024 * 1024
let remote_plugin_bundle_max_extracted_bytes = 512 * 1024 * 1024
let remote_plugin_bundle_download_timeout_secs = 60

(* ---------- JSON helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default
let opt_string_json = function Some s -> J.str s | None -> J.Null
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]

let typed_error variant message =
  J.obj
    [ ("ok", J.bool false);
      ( "error",
        J.obj [ ("variant", J.str variant); ("message", J.str message) ] ) ]

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> field name j | _ -> None)
    params

let string_param names j =
  match j with
  | J.Str s -> s
  | J.Obj _ ->
      let rec go = function
        | [] -> string_or_empty (Option.value (field "value" j) ~default:J.Null)
        | name :: rest -> (
            match field name j with
            | Some (J.Str s) -> s
            | _ -> go rest)
      in
      go names
  | _ -> ""

let path_param j = string_param [ "path" ] j

(* PluginStoreError *)
type store_error = Io of string * string | Invalid of string

let store_error_message = function
  | Io (context, source) -> context ^ ": " ^ source
  | Invalid message -> message

let store_error_json err =
  let variant = match err with Io _ -> "Io" | Invalid _ -> "Invalid" in
  typed_error variant (store_error_message err)

let io_err context message = Io (context, message)

let of_io_result context = function
  | Ok v -> Ok v
  | Error (_, message) -> Error (io_err context message)

(* ---------- store state ---------- *)

let current_codex_home = ref ""

let set_store_json store =
  (match store with
   | J.Str home -> current_codex_home := home
   | J.Obj _ ->
       (match
          match J.get_string "codex_home" store with
          | Some _ as s -> s
          | None -> J.get_string "home" store
        with
        | Some home -> current_codex_home := home
        | None -> ())
   | _ -> ());
  ok_value (J.obj [ ("codex_home", J.str !current_codex_home) ])

let codex_home_of_params params =
  let from name =
    match injected name params with
    | Some (J.Str home) -> Some home
    | Some (J.Obj _ as obj) -> (
        match J.get_string "codex_home" obj with
        | Some _ as s -> s
        | None -> J.get_string "home" obj)
    | _ -> None
  in
  match from "codex_home" with
  | Some home -> home
  | None -> (
      match from "store" with
      | Some home -> home
      | None -> (
          match from "home" with
          | Some home -> home
          | None -> !current_codex_home))

let roots_of_params params =
  match R.plugin_store_try_new (codex_home_of_params params) with
  | Ok roots -> Ok roots
  | Error message -> Error (Invalid message)

let plugin_id_param j =
  match A.plugin_id_of_json j with
  | Some id -> Ok id
  | None -> Error (Invalid "invalid plugin id")

(* ---------- install manifest / version ---------- *)

type install_manifest = On_disk | Fallback of string

let install_manifest_of_json j =
  match j with
  | J.Str "OnDisk" | J.Str "on_disk" -> On_disk
  | J.Str contents -> Fallback contents
  | J.Obj _ -> (
      match J.get_string "kind" j with
      | Some "Fallback" ->
          Fallback (Option.value (J.get_string "contents" j) ~default:"")
      | Some "OnDisk" -> On_disk
      | _ -> (
          match J.get_string "fallback" j with
          | Some contents -> Fallback contents
          | None -> (
              match J.get_string "contents" j with
              | Some contents -> Fallback contents
              | None -> On_disk)))
  | _ -> On_disk

let resolve_install_manifest source_path manifest =
  match
    R.resolve_install_manifest
      ~on_disk_manifest_present:(M.find_plugin_manifest_path source_path <> None)
      (match manifest with
       | On_disk -> R.On_disk
       | Fallback contents -> R.Fallback contents)
  with
  | R.On_disk -> On_disk
  | R.Fallback contents -> Fallback contents

let plugin_manifest_for_source source_path manifest =
  match manifest with
  | On_disk -> (
      match M.load_plugin_manifest_with_format source_path with
      | Some loaded -> Ok loaded
      | None -> Error (Invalid "missing or invalid plugin.json"))
  | Fallback contents -> (
      match
        M.parse_resolved_plugin_manifest_uri source_path
          (M.path_join source_path ".codex-plugin/plugin.json")
          contents None
      with
      | Ok manifest ->
          Ok { M.loaded = manifest; format = M.Legacy }
      | Error err ->
          Error (Invalid (Printf.sprintf "failed to parse plugin.json: %s" err)))

let validated_install_manifest source manifest plugin_id =
  match plugin_manifest_for_source source manifest with
  | Error _ as e -> e
  | Ok loaded -> (
      match
        R.validated_install_manifest_name
          ~manifest_name:loaded.M.loaded.M.manifest_name plugin_id
      with
      | Ok () -> Ok loaded
      | Error message -> Error (Invalid message))

let plugin_manifest_version_for_source source_path manifest =
  let contents_result =
    match manifest with
    | On_disk -> (
        match M.find_plugin_manifest_path source_path with
        | None -> Error (Invalid "missing plugin.json")
        | Some manifest_path -> (
            match M.read_file manifest_path with
            | Ok contents -> Ok contents
            | Error (_, message) ->
                Error (io_err "failed to read plugin.json" message)))
    | Fallback contents -> Ok contents
  in
  match contents_result with
  | Error _ as e -> e
  | Ok contents ->
      let is_agent_plugin =
        R.agent_plugin_schema_status contents = R.Supported
      in
      (match J.of_string contents with
       | Error err ->
           Error
             (Invalid (Printf.sprintf "failed to parse plugin.json: %s" err))
       | Ok json -> (
           match field "version" json with
           | None -> Ok (None, is_agent_plugin)
           | Some (J.Str version) ->
               let version = R.trim version in
               if is_agent_plugin then
                 Ok
                   ( (if version = "" then None else Some version),
                     true )
               else if version = "" then
                 Error
                   (Invalid
                      "invalid plugin version in plugin.json: must not be \
                       blank")
               else Ok (Some version, false)
           | Some _ ->
               Error
                 (Invalid
                    "invalid plugin version in plugin.json: expected string")))

let plugin_version_for_install_manifest source_path manifest =
  match plugin_manifest_version_for_source source_path manifest with
  | Error _ as e -> e
  | Ok (version, is_agent_plugin) ->
      let plugin_version =
        match version with
        | Some version -> version
        | None ->
            if is_agent_plugin then R.default_agent_plugin_version
            else R.default_plugin_version
      in
      (match R.validate_plugin_version_segment plugin_version with
       | Ok () -> Ok plugin_version
       | Error _ when is_agent_plugin ->
           let digest = Codex_encoding_utilities.sha256 plugin_version in
           Ok ("agent-plugins-" ^ R.hex_prefix digest 12)
       | Error message -> Error (Invalid message))

let plugin_version_for_source source_path =
  plugin_version_for_install_manifest source_path On_disk

(* ---------- receipt staging / persist ---------- *)

let temp_counter = ref 0

let fresh_temp_dir parent prefix =
  let rec attempt () =
    incr temp_counter;
    let path =
      M.path_join parent
        (Printf.sprintf "%s%d-%d" prefix (Unix.getpid ()) !temp_counter)
    in
    match Unix.mkdir path 0o700 with
    | () -> Ok path
    | exception Unix.Unix_error (Unix.EEXIST, _, _) -> attempt ()
    | exception Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err)
  in
  attempt ()

let stage_remote_plugin_install_metadata root remote_plugin_id =
  match R.stage_remote_plugin_install_metadata_contents remote_plugin_id with
  | Error message -> Error (Invalid message)
  | Ok contents ->
      incr temp_counter;
      let temporary =
        M.path_join root
          (Printf.sprintf ".remote-plugin-install-metadata-%d-%d.tmp"
             (Unix.getpid ()) !temp_counter)
      in
      (match M.write_file temporary contents with
       | Ok () -> Ok temporary
       | Error (_, message) ->
           Error
             (io_err "failed to write remote plugin install metadata" message))

let write_remote_plugin_install_metadata root remote_plugin_id =
  match stage_remote_plugin_install_metadata root remote_plugin_id with
  | Error _ as e -> e
  | Ok temporary -> (
      let destination =
        M.path_join root R.remote_plugin_install_metadata_file
      in
      match Unix.rename temporary destination with
      | () -> Ok ()
      | exception Unix.Unix_error (err, _, _) ->
          (try Unix.unlink temporary with Unix.Unix_error _ -> ());
          Error
            (io_err "failed to persist remote plugin install metadata"
               (Unix.error_message err)))

let active_plugin_version roots plugin_id =
  R.active_plugin_version_of_dir (R.plugin_base_root roots plugin_id)

let is_installed roots plugin_id =
  active_plugin_version roots plugin_id <> None

let write_remote_plugin_id roots plugin_id remote_plugin_id =
  if not (is_installed roots plugin_id) then
    Error
      (Invalid
         (Printf.sprintf
            "cannot write remote identity for uninstalled plugin `%s`"
            (R.plugin_id_as_key plugin_id)))
  else
    write_remote_plugin_install_metadata
      (R.plugin_base_root roots plugin_id)
      remote_plugin_id

let matches_remote_release state root plugin_id remote_id version =
  match state with
  | A.Remote (id, Some local) when id = remote_id && local = version -> (
      match
        validated_install_manifest (M.path_join root version) On_disk plugin_id
      with
      | Ok _ -> Ok true
      | Error _ as e -> e)
  | _ -> Ok false

let backfill_remote_plugin_id roots id version remote_id =
  let base_root = R.plugin_base_root roots id in
  let root =
    match Unix.realpath base_root with
    | root -> Ok root
    | exception Unix.Unix_error (err, _, _) ->
        Error
          (io_err "failed to resolve plugin for receipt backfill"
             (Unix.error_message err))
  in
  match root with
  | Error _ as e -> e
  | Ok root -> (
      match A.read_entry_state root with
      | Error message -> Error (Invalid message)
      | Ok current -> (
          match matches_remote_release current root id remote_id version with
          | Error _ as e -> e
          | Ok true -> Ok ()
          | Ok false -> (
              match current with
              | A.Missing_receipt local when local = version -> (
                  match
                    validated_install_manifest (M.path_join root version)
                      On_disk id
                  with
                  | Error _ as e -> e
                  | Ok _ -> (
                      match stage_remote_plugin_install_metadata root remote_id with
                      | Error _ as e -> e
                      | Ok temporary ->
                          let receipt =
                            M.path_join root
                              R.remote_plugin_install_metadata_file
                          in
                          (* persist_noclobber: link + unlink *)
                          let persist_result =
                            match Unix.link temporary receipt with
                            | () ->
                                (try Unix.unlink temporary
                                 with Unix.Unix_error _ -> ());
                                Ok ()
                            | exception Unix.Unix_error (err, _, _) ->
                                Error err
                          in
                          (match persist_result with
                           | Ok () -> Ok ()
                           | Error err ->
                               (try Unix.unlink temporary
                                with Unix.Unix_error _ -> ());
                               let recheck =
                                 match A.read_entry_state root with
                                 | Ok current -> (
                                     match
                                       matches_remote_release current root id
                                         remote_id version
                                     with
                                     | Ok matched -> matched
                                     | Error _ -> false)
                                 | Error _ -> false
                               in
                               if recheck then Ok ()
                               else
                                 Error
                                   (io_err
                                      "failed to backfill remote plugin \
                                       identity"
                                      (Unix.error_message err)))))
              | _ ->
                  Error (Invalid "plugin changed before receipt backfill"))))

(* ---------- detach / replace / cleanup ---------- *)

let detach live backup_parent =
  match fresh_temp_dir backup_parent ".plugin-backup-" with
  | Error message -> Error (io_err "failed to create plugin backup" message)
  | Ok backup -> (
      match Unix.rename live (M.path_join backup "entry") with
      | () -> Ok backup
      | exception Unix.Unix_error (err, _, _) ->
          Error
            (io_err "failed to detach plugin cache entry"
               (Unix.error_message err)))

let cleanup_backup backup =
  (* TempDir::close; failure only warns upstream. *)
  match M.remove_dir_all backup with
  | Ok () -> (true, None)
  | Error (_, message) -> (false, Some message)

type root_change =
  | Local of string
  | Remote_change of string option * A.entry_state

let replace_plugin_root live backup change =
  let staged, expected_remote =
    match change with
    | Local staged -> (Some staged, None)
    | Remote_change (staged, before) -> (staged, Some before)
  in
  let changed =
    match (expected_remote, backup) with
    | Some before, Some dir ->
        M.is_symlink dir
        || (match A.read_entry_state (M.path_join dir "entry") with
            | Ok entry -> entry <> before
            | Error _ -> true)
    | _ -> false
  in
  let result =
    if changed then
      Error (Invalid "detached plugin cache entry changed")
    else
      match staged with
      | Some staged -> (
          match Unix.rename staged live with
          | () -> Ok ()
          | exception Unix.Unix_error (err, _, _) ->
              Error
                (io_err "failed to activate plugin cache entry"
                   (Unix.error_message err)))
      | None -> Ok ()
  in
  match result with
  | Ok () -> Ok backup
  | Error error -> (
      match backup with
      | None -> Error error
      | Some backup -> (
          match Unix.rename (M.path_join backup "entry") live with
          | () ->
              ignore (cleanup_backup backup);
              Error error
          | exception Unix.Unix_error (restore_err, _, _) ->
              let saved = M.path_join backup "entry" in
              Error
                (Invalid
                   (Printf.sprintf
                      "%s. Could not restore previous entry (saved at %s): %s"
                      (store_error_message error) saved
                      (Unix.error_message restore_err)))))

let staging_dir_for live =
  match R.staging_dir_for live with
  | Error message -> Error (Invalid message)
  | Ok staging -> (
      match M.create_dir_all staging with
      | Error (_, message) ->
          Error (io_err "failed to create plugin staging directory" message)
      | Ok () ->
          if M.is_dir staging && not (M.is_symlink staging) then Ok staging
          else Error (Invalid "unsafe plugin staging directory"))

type staged_bundle = {
  hook_root : string option;
  directory : string;
  id : R.plugin_id;
  remote_id : string;
  version : string;
}

type remote_replacement =
  | Applied of string option
  | Same_release_installed

let replace_remote_plugin_root live staged before =
  let entry =
    Option.map (fun bundle -> M.path_join bundle.directory "entry") staged
  in
  let replace () =
    let current = A.read_entry_state live in
    let precondition =
      match current with
      | Error message -> Error (Invalid message)
      | Ok current ->
          if (staged = None && before = A.Absent) || current <> before then
            Error
              (Invalid "plugin cache entry changed or is locally owned")
          else Ok ()
    in
    match precondition with
    | Error _ as e -> e
    | Ok () -> (
        match staging_dir_for live with
        | Error _ as e -> e
        | Ok staging -> (
            let backup_result =
              if before = A.Absent then Ok None
              else
                match detach live staging with
                | Ok backup -> Ok (Some backup)
                | Error _ as e -> e
            in
            match backup_result with
            | Error _ as e -> e
            | Ok backup ->
                replace_plugin_root live backup
                  (Remote_change (entry, before))))
  in
  match replace () with
  | Ok backup -> Ok (Applied backup)
  | Error error -> (
      match staged with
      | Some bundle -> (
          match A.read_entry_state live with
          | Ok current when current <> before -> (
              match
                matches_remote_release current live bundle.id bundle.remote_id
                  bundle.version
              with
              | Ok true -> Ok Same_release_installed
              | Ok false -> Error error
              | Error _ as e -> e)
          | _ -> Error error)
      | None -> Error error)

let existing_plugin_root roots plugin_id =
  let root = R.plugin_base_root roots plugin_id in
  match Unix.lstat root with
  | _ -> Ok (Some root)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok None
  | exception Unix.Unix_error (err, _, _) ->
      Error
        (io_err "failed to inspect plugin cache entry"
           (Unix.error_message err))

let uninstall_remote roots plugin_id =
  match existing_plugin_root roots plugin_id with
  | Error _ as e -> e
  | Ok None -> Ok ()
  | Ok (Some root) -> (
      match staging_dir_for root with
      | Error _ as e -> e
      | Ok staging -> (
          match detach root staging with
          | Error _ as e -> e
          | Ok backup ->
              ignore (cleanup_backup backup);
              Ok ()))

(* ---------- local install ---------- *)

let rec copy_dir_recursive source target =
  match M.create_dir_all target with
  | Error (_, message) ->
      Error (io_err "failed to create plugin target directory" message)
  | Ok () -> (
      match Sys.readdir source with
      | exception Sys_error message ->
          Error (io_err "failed to read plugin source directory" message)
      | names ->
          let rec go i =
            if i >= Array.length names then Ok ()
            else
              let source_path = M.path_join source names.(i) in
              let target_path = M.path_join target names.(i) in
              (match Unix.lstat source_path with
               | exception Unix.Unix_error (err, _, _) ->
                   Error
                     (io_err "failed to inspect plugin source entry"
                        (Unix.error_message err))
               | st -> (
                   match st.Unix.st_kind with
                   | Unix.S_DIR -> (
                       match copy_dir_recursive source_path target_path with
                       | Ok () -> go (i + 1)
                       | Error _ as e -> e)
                   | Unix.S_REG -> (
                       match M.read_file source_path with
                       | Error (_, message) ->
                           Error (io_err "failed to copy plugin file" message)
                       | Ok contents -> (
                           match M.write_file target_path contents with
                           | Error (_, message) ->
                               Error
                                 (io_err "failed to copy plugin file" message)
                           | Ok () ->
                               (try
                                  Unix.chmod target_path
                                    (st.Unix.st_perm land 0o777)
                                with Unix.Unix_error _ -> ());
                               go (i + 1)))
                   | _ -> go (i + 1)))
          in
          go 0)

let migrate_staged_commands staged_version_root =
  let plugin_json_contents =
    match M.read_file (M.path_join staged_version_root "plugin.json") with
    | Ok contents -> Some contents
    | Error _ -> None
  in
  match
    R.migrate_staged_commands_decision ~plugin_json_contents
  with
  | `Skip_agent_plugin -> (true, None)
  | `Migrate -> (
      match M.migrate_plugin_commands staged_version_root with
      | Ok () -> (false, None)
      | Error (_, message) -> (false, Some message))

let remove_old_plugin_versions target_root plugin_version =
  match Sys.readdir target_root with
  | exception Sys_error _ -> Ok ()
  | names ->
      let rec go i =
        if i >= Array.length names then Ok ()
        else
          let version = names.(i) in
          let path = M.path_join target_root version in
          if (not (M.is_dir path)) || version = plugin_version
             || R.validate_plugin_version_segment version <> Ok ()
          then go (i + 1)
          else
            match M.remove_dir_all path with
            | Ok () -> go (i + 1)
            | Error _ ->
                if R.old_plugin_version_would_stay_active ~old_version:version
                     ~new_version:plugin_version
                then
                  Error
                    (Invalid
                       (Printf.sprintf
                          "failed to activate updated plugin cache version \
                           `%s` while `%s` remains active"
                          plugin_version version))
                else go (i + 1)
      in
      go 0

let replace_local_plugin_root source target_root plugin_version manifest =
  match M.path_parent target_root with
  | None ->
      Error
        (Invalid
           (Printf.sprintf "plugin cache path has no parent: %s" target_root))
  | Some parent -> (
      match M.create_dir_all parent with
      | Error (_, message) ->
          Error (io_err "failed to create plugin cache directory" message)
      | Ok () -> (
          match M.path_basename target_root with
          | None ->
              Error
                (Invalid
                   (Printf.sprintf
                      "plugin cache path has no directory name: %s"
                      target_root))
          | Some plugin_dir_name -> (
              match fresh_temp_dir parent ".plugin-install-" with
              | Error message ->
                  Error
                    (io_err
                       "failed to create temporary plugin cache directory"
                       message)
              | Ok staged_dir ->
                  let cleanup_staged () =
                    ignore (M.remove_dir_all staged_dir)
                  in
                  let staged_root = M.path_join staged_dir plugin_dir_name in
                  let staged_version_root =
                    M.path_join staged_root plugin_version
                  in
                  let manifest_info =
                    match manifest with
                    | On_disk -> (
                        match M.find_plugin_manifest_path source with
                        | None -> Error (Invalid "missing plugin.json")
                        | Some manifest_path ->
                            let relative =
                              if M.starts_with (source ^ "/") manifest_path
                              then
                                String.sub manifest_path
                                  (String.length source + 1)
                                  (String.length manifest_path
                                 - String.length source - 1)
                              else manifest_path
                            in
                            if relative = manifest_path then
                              Error
                                (Invalid
                                   "plugin manifest is outside the plugin \
                                    source")
                            else
                              (match M.read_file manifest_path with
                               | Ok contents -> Ok (relative, contents)
                               | Error (_, message) ->
                                   Error
                                     (io_err "failed to read plugin.json"
                                        message)))
                    | Fallback contents ->
                        Ok (".codex-plugin/plugin.json", contents)
                  in
                  (match manifest_info with
                   | Error _ as e ->
                       cleanup_staged ();
                       e
                   | Ok (source_manifest_relative, source_manifest_contents)
                     -> (
                       match copy_dir_recursive source staged_version_root with
                       | Error _ as e ->
                           cleanup_staged ();
                           e
                       | Ok () ->
                           let fallback_write =
                             match manifest with
                             | On_disk -> Ok ()
                             | Fallback contents ->
                                 let manifest_path =
                                   M.path_join staged_version_root
                                     ".codex-plugin/plugin.json"
                                 in
                                 (match M.path_parent manifest_path with
                                  | None ->
                                      Error
                                        (Invalid
                                           "plugin manifest path has no parent")
                                  | Some manifest_parent -> (
                                      match M.create_dir_all manifest_parent with
                                      | Error (_, message) ->
                                          Error
                                            (io_err
                                               "failed to create plugin \
                                                manifest directory"
                                               message)
                                      | Ok () -> (
                                          match
                                            M.write_file manifest_path contents
                                          with
                                          | Ok () -> Ok ()
                                          | Error (_, message) ->
                                              Error
                                                (io_err
                                                   "failed to write fallback \
                                                    plugin manifest"
                                                   message))))
                           in
                           (match fallback_write with
                            | Error _ as e ->
                                cleanup_staged ();
                                e
                            | Ok () -> (
                                match
                                  M.find_plugin_manifest_path
                                    staged_version_root
                                with
                                | None ->
                                    cleanup_staged ();
                                    Error
                                      (Invalid
                                         "plugin manifest is missing after \
                                          installation staging")
                                | Some staged_manifest_path ->
                                    if staged_manifest_path
                                       <> M.path_join staged_version_root
                                            source_manifest_relative
                                    then begin
                                      cleanup_staged ();
                                      Error
                                        (Invalid
                                           "plugin manifest changed during \
                                            installation staging")
                                    end
                                    else
                                      (match
                                         M.read_file staged_manifest_path
                                       with
                                       | Error (_, message) ->
                                           cleanup_staged ();
                                           Error
                                             (io_err
                                                "failed to read staged \
                                                 plugin.json"
                                                message)
                                       | Ok staged_contents
                                         when staged_contents
                                              <> source_manifest_contents ->
                                           cleanup_staged ();
                                           Error
                                             (Invalid
                                                "plugin manifest contents \
                                                 changed during installation \
                                                 staging")
                                       | Ok _ ->
                                           ignore
                                             (migrate_staged_commands
                                                staged_version_root);
                                           let target_version_root =
                                             M.path_join target_root
                                               plugin_version
                                           in
                                           let receipt =
                                             M.path_join target_root
                                               R.remote_plugin_install_metadata_file
                                           in
                                           let fast_path =
                                             M.exists target_root
                                             && not
                                                  (M.exists
                                                     target_version_root)
                                             && not (M.is_symlink receipt)
                                             && (match
                                                   A.read_remote_plugin_id
                                                     receipt
                                                 with
                                                 | Ok None -> true
                                                 | _ -> false)
                                           in
                                           if fast_path then
                                             match
                                               Unix.rename
                                                 staged_version_root
                                                 target_version_root
                                             with
                                             | exception
                                                 Unix.Unix_error (err, _, _) ->
                                                 cleanup_staged ();
                                                 Error
                                                   (io_err
                                                      "failed to activate \
                                                       updated plugin cache \
                                                       version"
                                                      (Unix.error_message err))
                                             | () ->
                                                 cleanup_staged ();
                                                 remove_old_plugin_versions
                                                   target_root plugin_version
                                           else
                                             let backup_result =
                                               if M.exists target_root then
                                                 match detach target_root parent with
                                                 | Ok backup -> Ok (Some backup)
                                                 | Error _ as e -> e
                                               else Ok None
                                             in
                                             (match backup_result with
                                              | Error _ as e ->
                                                  cleanup_staged ();
                                                  e
                                              | Ok backup -> (
                                                  match
                                                    replace_plugin_root
                                                      target_root backup
                                                      (Local staged_root)
                                                  with
                                                  | Error _ as e ->
                                                      cleanup_staged ();
                                                      e
                                                  | Ok backup ->
                                                      (match backup with
                                                       | Some backup ->
                                                           ignore
                                                             (cleanup_backup
                                                                backup)
                                                       | None -> ());
                                                      cleanup_staged ();
                                                      Ok ()))))))))))

type install_result = {
  result_plugin_id : R.plugin_id;
  result_plugin_version : string;
  installed_path : string;
}

let install_result_json result =
  J.obj
    [ ("plugin_id", A.plugin_id_json result.result_plugin_id);
      ("plugin_version", J.str result.result_plugin_version);
      ("installed_path", J.str result.installed_path) ]

let install_with_version_and_manifest roots source_path plugin_id
    plugin_version manifest =
  if not (M.is_dir source_path) then
    Error
      (Invalid
         (Printf.sprintf "plugin source path is not a directory: %s"
            source_path))
  else
    let manifest = resolve_install_manifest source_path manifest in
    match validated_install_manifest source_path manifest plugin_id with
    | Error _ as e -> e
    | Ok _ -> (
        match R.validate_plugin_version_segment plugin_version with
        | Error message -> Error (Invalid message)
        | Ok () -> (
            let installed_path = R.plugin_root roots plugin_id plugin_version in
            match
              replace_local_plugin_root source_path
                (R.plugin_base_root roots plugin_id)
                plugin_version manifest
            with
            | Error _ as e -> e
            | Ok () ->
                Ok
                  { result_plugin_id = plugin_id;
                    result_plugin_version = plugin_version;
                    installed_path }))

let install_with_manifest roots source_path plugin_id manifest =
  let manifest = resolve_install_manifest source_path manifest in
  match plugin_version_for_install_manifest source_path manifest with
  | Error _ as e -> e
  | Ok plugin_version ->
      install_with_version_and_manifest roots source_path plugin_id
        plugin_version manifest

(* ---------- writer gate ---------- *)

type gate_state = { gate_home : string; mutable permit_available : bool;
                    mutable gate_closed : bool }

let current_gate =
  ref { gate_home = ""; permit_available = true; gate_closed = false }

let set_gate_json gate =
  let home =
    match gate with
    | J.Str home -> home
    | J.Obj _ ->
        Option.value
          (match J.get_string "home" gate with
           | Some _ as s -> s
           | None -> J.get_string "codex_home" gate)
          ~default:""
    | _ -> ""
  in
  let permit_available =
    match gate with
    | J.Obj _ ->
        bool_of_json true
          (Option.value (field "permit_available" gate) ~default:(J.bool true))
    | _ -> true
  in
  let gate_closed =
    match gate with
    | J.Obj _ ->
        bool_of_json false
          (Option.value (field "closed" gate) ~default:(J.bool false))
    | _ -> false
  in
  current_gate := { gate_home = home; permit_available; gate_closed };
  if home <> "" then current_codex_home := home;
  ok_value
    (J.obj
       [ ("home", J.str home);
         ("permit_available", J.bool permit_available);
         ("closed", J.bool gate_closed) ])

let try_acquire gate =
  if gate.gate_closed then Error (Invalid "plugin writer gate closed")
  else if not gate.permit_available then Ok None
  else begin
    gate.permit_available <- false;
    Ok (Some gate.gate_home)
  end

(* ---------- remote bundle download / install / extract ---------- *)

type bundle = {
  bundle_plugin_id : R.plugin_id;
  bundle_plugin_version : string;
  bundle_scope : string;
  bundle_remote_plugin_id : string;
  bundle_app_manifest : J.t option;
  bundle_download_url : string;
  bundle_json : J.t;
}

let bundle_of_json j =
  match A.plugin_id_of_json
          (Option.value (field "plugin_id" j) ~default:J.Null)
  with
  | None -> None
  | Some plugin_id ->
      Some
        { bundle_plugin_id = plugin_id;
          bundle_plugin_version =
            Option.value (J.get_string "plugin_version" j) ~default:"";
          bundle_scope =
            Option.value (J.get_string "scope" j) ~default:"Global";
          bundle_remote_plugin_id =
            Option.value (J.get_string "remote_plugin_id" j) ~default:"";
          bundle_app_manifest = field "app_manifest" j;
          bundle_download_url =
            Option.value (J.get_string "bundle_download_url" j) ~default:"";
          bundle_json = j }

let bundle_json bundle =
  J.obj
    [ ("plugin_id", A.plugin_id_json bundle.bundle_plugin_id);
      ("plugin_version", J.str bundle.bundle_plugin_version);
      ("scope", J.str bundle.bundle_scope);
      ("remote_plugin_id", J.str bundle.bundle_remote_plugin_id);
      ("bundle_download_url", J.str bundle.bundle_download_url) ]

(* Injected download/verify outcomes, or real bytes carried on
   the bundle/config objects; with neither supplied the bundle
   is downloaded over HTTP(S) and archive-verified for real
   (round 15). *)
let download_outcome config bundle =
  let outcome =
    match injected "download" [ config; bundle.bundle_json ] with
    | Some _ as o -> o
    | None -> field "download" bundle.bundle_json
  in
  match outcome with
  | Some (J.Obj _ as obj) -> (
      match J.get_string "error" obj with
      | Some message ->
          Error
            ( Option.value (J.get_string "variant" obj)
                ~default:"DownloadRequest",
              message )
      | None ->
          Ok
            (A.bytes_of_json
               (Option.value (field "bytes" obj) ~default:J.Null)))
  | _ -> (
      match field "bytes" bundle.bundle_json with
      | Some bytes -> Ok (A.bytes_of_json bytes)
      | None -> (
          match field "bytes_base64" bundle.bundle_json with
          | Some _ -> Ok (A.bytes_of_json bundle.bundle_json)
          | None ->
              D.download_bundle_with_limit
                ~url:bundle.bundle_download_url
                ~max_bytes:remote_plugin_bundle_max_download_bytes))

let verify_outcome config auth bundle bytes =
  let outcome =
    match injected "verify" [ config; bundle.bundle_json ] with
    | Some _ as o -> o
    | None -> field "verify" bundle.bundle_json
  in
  match outcome with
  | Some (J.Obj _ as obj) -> (
      match J.get_string "error" obj with
      | Some message ->
          Error
            ( "ArchiveVerification",
              Printf.sprintf
                "archive verification failed for plugin `%s` version `%s`: %s"
                (R.plugin_id_as_key bundle.bundle_plugin_id)
                bundle.bundle_plugin_version message )
      | None ->
          let verified_bytes =
            match field "bytes" obj with
            | Some bytes_json -> A.bytes_of_json bytes_json
            | None -> bytes
          in
          let verification =
            Option.value (field "verification" obj)
              ~default:
                (J.obj
                   [ ("verified", J.bool true);
                     ("scope", J.str bundle.bundle_scope) ])
          in
          Ok (verified_bytes, verification))
  | _ ->
      let scope_label =
        match bundle.bundle_scope with
        | "Global" | "GLOBAL" ->
            R.remote_plugin_scope_telemetry_label R.Global
        | "User" | "USER" -> R.remote_plugin_scope_telemetry_label R.User
        | "Workspace" | "WORKSPACE" ->
            R.remote_plugin_scope_telemetry_label R.Workspace
        | label -> label
      in
      let result, _telemetry =
        D.verify_archive ~config ~auth
          ~download:(D.archive_download_of_bundle_json bundle.bundle_json)
          ~scope_label ~bytes
      in
      (match result with
       | Ok verification ->
           Ok (bytes, D.verification_json verification ~scope_label)
       | Error failure ->
           Error
             ( "ArchiveVerification",
               Printf.sprintf
                 "plugin `%s` version `%s` failed archive verification: %s"
                 (R.plugin_id_as_key bundle.bundle_plugin_id)
                 bundle.bundle_plugin_version
                 (D.archive_verification_failure_message failure) ))

let download_remote_plugin_bundle config auth bundle =
  match download_outcome config bundle with
  | Error _ as e -> e
  | Ok bytes -> (
      match verify_outcome config auth bundle bytes with
      | Error _ as e -> e
      | Ok (bytes, verification) -> Ok (bundle, bytes, verification))

let write_json_file path value context =
  match M.path_parent path with
  | Some parent -> (
      match M.create_dir_all parent with
      | Error (_, message) -> Error (io_err context message)
      | Ok () -> (
          match M.write_file path (J.to_string_pretty value ^ "\n") with
          | Ok () -> Ok ()
          | Error (_, message) -> Error (io_err context message)))
  | None -> Error (io_err context "path has no parent")

let prepare_extracted_remote_plugin_root plugin_root bundle =
  if bundle.bundle_plugin_id.R.marketplace_name
     <> R.remote_global_marketplace_name
  then Ok ()
  else
    match M.find_plugin_manifest_path plugin_root with
    | None ->
        Error
          (Invalid "remote plugin bundle did not contain a valid plugin.json")
    | Some manifest_path -> (
        match M.read_file manifest_path with
        | Error (_, message) ->
            Error (io_err "failed to read remote plugin manifest" message)
        | Ok contents ->
            let is_agent =
              manifest_path = M.path_join plugin_root "plugin.json"
              && R.agent_plugin_schema_status contents = R.Supported
            in
            let version_write =
              if is_agent then Ok ()
              else
                match J.of_string contents with
                | Error err ->
                    Error
                      (Invalid
                         (Printf.sprintf
                            "failed to parse remote plugin manifest: %s" err))
                | Ok (J.Obj fields) ->
                    write_json_file manifest_path
                      (J.obj
                         (("version", J.str bundle.bundle_plugin_version)
                          :: List.remove_assoc "version" fields))
                      "failed to write remote plugin manifest"
                | Ok _ ->
                    Error
                      (Invalid "remote plugin manifest must be a JSON object")
            in
            (match version_write with
             | Error _ as e -> e
             | Ok () -> (
                 match bundle.bundle_app_manifest with
                 | None | Some J.Null -> Ok ()
                 | Some app_manifest ->
                     let app_manifest_path =
                       match M.load_plugin_manifest plugin_root with
                       | Some manifest -> (
                           match manifest.M.manifest_paths.M.apps with
                           | Some path -> path
                           | None -> M.path_join plugin_root ".app.json")
                       | None -> M.path_join plugin_root ".app.json"
                     in
                     write_json_file app_manifest_path app_manifest
                       "failed to write remote plugin app manifest")))

let extract_plugin_bundle_tar_gz bytes destination =
  match
    A.unpack_plugin_bundle_tar_gz bytes destination
      (Int64.of_int remote_plugin_bundle_max_extracted_bytes)
  with
  | Ok () -> Ok ()
  | Error err ->
      let variant =
        match err with
        | A.Extracted_too_large _ -> "ExtractedBundleTooLarge"
        | A.Unpack_io _ -> "Io"
        | A.Invalid_bundle _ -> "InvalidBundle"
      in
      Error (variant, A.unpack_error_message err)

let find_extracted_plugin_root extraction_root =
  if M.find_plugin_manifest_path extraction_root <> None then
    Ok extraction_root
  else
    Error
      ( "InvalidBundle",
        "remote plugin bundle did not contain a standard plugin root with \
         plugin.json" )

let stage_remote_plugin_bundle roots bundle bundle_bytes =
  let live = R.plugin_base_root roots bundle.bundle_plugin_id in
  match staging_dir_for live with
  | Error err -> Error ("Io", store_error_message err)
  | Ok staging -> (
      match fresh_temp_dir staging ".plugin-install-" with
      | Error message ->
          Error ("Io", "failed to stage plugin entry: " ^ message)
      | Ok directory ->
          let entry = M.path_join directory "entry" in
          let version_dir = M.path_join entry bundle.bundle_plugin_version in
          (match extract_plugin_bundle_tar_gz bundle_bytes version_dir with
           | Error _ as e -> e
           | Ok () -> (
               match find_extracted_plugin_root version_dir with
               | Error _ as e -> e
               | Ok root -> (
                   match prepare_extracted_remote_plugin_root root bundle with
                   | Error err -> Error ("InvalidBundle", store_error_message err)
                   | Ok () -> (
                       match
                         validated_install_manifest root On_disk
                           bundle.bundle_plugin_id
                       with
                       | Error err ->
                           Error ("InvalidBundle", store_error_message err)
                       | Ok loaded ->
                           ignore (migrate_staged_commands root);
                           let has_workspace_hooks =
                             bundle.bundle_plugin_id.R.marketplace_name
                             = R.remote_workspace_marketplace_name
                             && (loaded.M.loaded.M.manifest_paths.M.hooks
                                 <> None
                                 || (loaded.M.format = M.Legacy
                                     && M.is_file
                                          (M.path_join root
                                             "hooks/hooks.json")))
                           in
                           (match
                              write_remote_plugin_install_metadata entry
                                bundle.bundle_remote_plugin_id
                            with
                            | Error err ->
                                Error ("Io", store_error_message err)
                            | Ok () ->
                                Ok
                                  { hook_root =
                                      (if has_workspace_hooks then Some root
                                       else None);
                                    directory;
                                    id = bundle.bundle_plugin_id;
                                    remote_id = bundle.bundle_remote_plugin_id;
                                    version = bundle.bundle_plugin_version }))))))

let install_remote_plugin_bundle roots bundle bundle_bytes before =
  match stage_remote_plugin_bundle roots bundle bundle_bytes with
  | Error _ as e -> e
  | Ok staged ->
      let live = R.plugin_base_root roots staged.id in
      (match replace_remote_plugin_root live (Some staged) before with
       | Error err -> Error ("Io", store_error_message err)
       | Ok replacement ->
           (match replacement with
            | Applied (Some backup) -> ignore (cleanup_backup backup)
            | Applied None | Same_release_installed -> ());
           Ok
             { result_plugin_id = staged.id;
               result_plugin_version = staged.version;
               installed_path = R.plugin_root roots staged.id staged.version })

let extract_remote_plugin_bundle_to_path bundle bundle_bytes destination =
  if M.exists destination then
    Error
      ( "InvalidBundle",
        Printf.sprintf "plugin checkout destination already exists: %s"
          destination )
  else
    match M.path_parent destination with
    | None ->
        Error
          ( "InvalidBundle",
            Printf.sprintf "plugin checkout destination has no parent: %s"
              destination )
    | Some parent -> (
        match M.create_dir_all parent with
        | Error (_, message) ->
            Error ("Io", "failed to create plugin checkout directory: " ^ message)
        | Ok () -> (
            match fresh_temp_dir parent "remote-plugin-checkout-" with
            | Error message ->
                Error
                  ( "Io",
                    "failed to create remote plugin bundle extraction \
                     directory: " ^ message )
            | Ok extract_dir -> (
                match extract_plugin_bundle_tar_gz bundle_bytes extract_dir with
                | Error _ as e ->
                    ignore (M.remove_dir_all extract_dir);
                    e
                | Ok () -> (
                    match find_extracted_plugin_root extract_dir with
                    | Error _ as e ->
                        ignore (M.remove_dir_all extract_dir);
                        e
                    | Ok plugin_root -> (
                        match M.load_plugin_manifest plugin_root with
                        | None ->
                            ignore (M.remove_dir_all extract_dir);
                            Error
                              ( "InvalidBundle",
                                "remote plugin bundle did not contain a valid \
                                 plugin.json" )
                        | Some manifest
                          when manifest.M.manifest_name
                               <> bundle.bundle_plugin_id.R.plugin_name ->
                            ignore (M.remove_dir_all extract_dir);
                            Error
                              ( "InvalidBundle",
                                Printf.sprintf
                                  "plugin.json name `%s` does not match \
                                   remote plugin name `%s`"
                                  manifest.M.manifest_name
                                  bundle.bundle_plugin_id.R.plugin_name )
                        | Some _ -> (
                            match Unix.rename extract_dir destination with
                            | () -> Ok destination
                            | exception Unix.Unix_error (err, _, _) ->
                                Error
                                  ( "Io",
                                    "failed to activate checked out plugin \
                                     directory: "
                                    ^ Unix.error_message err )))))))

let join_error_of params =
  match injected "join_error" params with
  | Some (J.Str message) -> Some message
  | _ -> None

(* ---------- JSON adapters (registry entries) ---------- *)

let download_remote_plugin_bundle_json ~config ~auth ~bundle =
  match bundle_of_json bundle with
  | None -> typed_error "InvalidBundle" "invalid validated remote plugin bundle"
  | Some bundle -> (
      match download_remote_plugin_bundle config auth bundle with
      | Error (variant, message) -> typed_error variant message
      | Ok (bundle, bytes, verification) ->
          J.obj
            [ ("ok", J.bool true); ("bundle", bundle_json bundle);
              ("bytes", A.bytes_json bytes); ("verification", verification) ])

let download_and_install_remote_plugin_bundle_json ~config ~auth ~writer
    ~bundle =
  match bundle_of_json bundle with
  | None -> typed_error "InvalidBundle" "invalid validated remote plugin bundle"
  | Some bundle -> (
      match download_remote_plugin_bundle config auth bundle with
      | Error (variant, message) -> typed_error variant message
      | Ok (bundle, bytes, verification) -> (
          match join_error_of [ config; writer; bundle.bundle_json ] with
          | Some message ->
              typed_error "InvalidBundle"
                (Printf.sprintf
                   "failed to join remote plugin bundle install task: %s"
                   message)
          | None ->
              let codex_home =
                let home = codex_home_of_params [ writer; config ] in
                if home <> "" then home else !current_gate.gate_home
              in
              (match R.plugin_store_try_new codex_home with
               | Error message -> typed_error "Io" message
               | Ok roots ->
                   let live = R.plugin_base_root roots bundle.bundle_plugin_id in
                   (match A.read_entry_state live with
                    | Error message -> typed_error "Io" message
                    | Ok before -> (
                        match
                          install_remote_plugin_bundle roots bundle bytes before
                        with
                        | Error (variant, message) ->
                            typed_error variant message
                        | Ok result ->
                            J.obj
                              [ ("ok", J.bool true);
                                ("result", install_result_json result);
                                ("verification", verification) ])))))

let download_and_extract_remote_plugin_bundle_to_path_json ~config ~auth
    ~bundle ~destination =
  match bundle_of_json bundle with
  | None -> typed_error "InvalidBundle" "invalid validated remote plugin bundle"
  | Some bundle -> (
      match download_remote_plugin_bundle config auth bundle with
      | Error (variant, message) -> typed_error variant message
      | Ok (bundle, bytes, _verification) -> (
          match join_error_of [ config; bundle.bundle_json; destination ] with
          | Some message ->
              typed_error "InvalidBundle"
                (Printf.sprintf
                   "failed to join remote plugin bundle extraction task: %s"
                   message)
          | None -> (
              match
                extract_remote_plugin_bundle_to_path bundle bytes
                  (path_param destination)
              with
              | Error (variant, message) -> typed_error variant message
              | Ok path -> ok_value (J.str path))))

let store_active_plugin_installation_json ~plugin_id =
  match (roots_of_params [ plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id -> (
      match active_plugin_version roots plugin_id with
      | None -> J.Null
      | Some version ->
          J.obj
            [ ("plugin_id", A.plugin_id_json plugin_id);
              ("root", J.str (R.plugin_root roots plugin_id version));
              ( "remote_plugin_install_metadata_path",
                J.str (R.remote_plugin_install_metadata_path roots plugin_id) )
            ])
  | Error err, _ | _, Error err -> store_error_json err

let write_remote_plugin_id_json ~plugin_id ~remote_plugin_id =
  match (roots_of_params [ plugin_id; remote_plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id -> (
      match
        write_remote_plugin_id roots plugin_id
          (string_param [ "remote_plugin_id" ] remote_plugin_id)
      with
      | Ok () -> ok_unit
      | Error err -> store_error_json err)
  | Error err, _ | _, Error err -> store_error_json err

let write_remote_plugin_install_metadata_json ~root ~remote_plugin_id =
  match
    write_remote_plugin_install_metadata (path_param root)
      (string_param [ "remote_plugin_id" ] remote_plugin_id)
  with
  | Ok () -> ok_unit
  | Error err -> store_error_json err

let backfill_remote_plugin_id_json ~id ~version ~remote_id =
  match (roots_of_params [ id; version; remote_id ], plugin_id_param id) with
  | Ok roots, Ok plugin_id -> (
      match
        backfill_remote_plugin_id roots plugin_id
          (string_param [ "version" ] version)
          (string_param [ "remote_id" ] remote_id)
      with
      | Ok () -> ok_unit
      | Error err -> store_error_json err)
  | Error err, _ | _, Error err -> store_error_json err

let install_json params result =
  ignore params;
  match result with
  | Ok result -> ok_value (install_result_json result)
  | Error err -> store_error_json err

let install_with_fallback_manifest_json ~source_path ~plugin_id
    ~manifest_contents =
  match (roots_of_params [ source_path; plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id ->
      install_json []
        (install_with_manifest roots (path_param source_path) plugin_id
           (Fallback (string_param [ "contents" ] manifest_contents)))
  | Error err, _ | _, Error err -> store_error_json err

let install_with_version_json ~source_path ~plugin_id ~plugin_version =
  match (roots_of_params [ source_path; plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id ->
      install_json []
        (install_with_version_and_manifest roots (path_param source_path)
           plugin_id
           (string_param [ "plugin_version" ] plugin_version)
           On_disk)
  | Error err, _ | _, Error err -> store_error_json err

let install_with_version_and_fallback_manifest_json ~source_path ~plugin_id
    ~plugin_version ~manifest_contents =
  match (roots_of_params [ source_path; plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id ->
      install_json []
        (install_with_version_and_manifest roots (path_param source_path)
           plugin_id
           (string_param [ "plugin_version" ] plugin_version)
           (Fallback (string_param [ "contents" ] manifest_contents)))
  | Error err, _ | _, Error err -> store_error_json err

let plugin_version_for_source_json ~source_path =
  match plugin_version_for_source (path_param source_path) with
  | Ok version -> ok_value (J.str version)
  | Error err -> store_error_json err

let validated_install_manifest_json ~source ~manifest ~plugin_id =
  match plugin_id_param plugin_id with
  | Error err -> store_error_json err
  | Ok plugin_id -> (
      match
        validated_install_manifest (path_param source)
          (install_manifest_of_json manifest) plugin_id
      with
      | Ok loaded -> ok_value (M.loaded_json loaded)
      | Error err -> store_error_json err)

let migrate_staged_commands_json ~staged_version_root =
  let skipped, warning =
    migrate_staged_commands (path_param staged_version_root)
  in
  J.obj
    [ ("ok", J.bool true); ("skipped_agent_plugin", J.bool skipped);
      ("warning", opt_string_json warning) ]

let staged_bundle_of_json j =
  match j with
  | J.Null -> None
  | J.Obj _ -> (
      match A.plugin_id_of_json
              (Option.value (field "id" j) ~default:J.Null)
      with
      | None -> None
      | Some id ->
          Some
            { hook_root = J.get_string "hook_root" j;
              directory =
                Option.value (J.get_string "directory" j) ~default:"";
              id;
              remote_id =
                Option.value (J.get_string "remote_id" j) ~default:"";
              version = Option.value (J.get_string "version" j) ~default:"" })
  | _ -> None

let replace_remote_plugin_root_json ~live ~staged ~before =
  let before_state =
    match before with
    | J.Obj _ -> A.entry_state_of_json before
    | J.Str "Absent" -> A.Absent
    | _ -> A.Absent
  in
  match
    replace_remote_plugin_root (path_param live) (staged_bundle_of_json staged)
      before_state
  with
  | Ok (Applied backup) ->
      J.obj
        [ ("ok", J.bool true); ("variant", J.str "Applied");
          ("backup", opt_string_json backup) ]
  | Ok Same_release_installed ->
      J.obj [ ("ok", J.bool true); ("variant", J.str "SameReleaseInstalled") ]
  | Error err -> store_error_json err

let cleanup_backup_json ~backup =
  let cleaned, warning = cleanup_backup (path_param backup) in
  J.obj
    [ ("ok", J.bool true); ("cleaned", J.bool cleaned);
      ("warning", opt_string_json warning) ]

let try_acquire_json () =
  match try_acquire !current_gate with
  | Ok None -> J.Null
  | Ok (Some home) ->
      J.obj [ ("codex_home", J.str home); ("permit_held", J.bool true) ]
  | Error err -> store_error_json err

let uninstall_remote_json ~plugin_id =
  match (roots_of_params [ plugin_id ], plugin_id_param plugin_id) with
  | Ok roots, Ok plugin_id -> (
      match uninstall_remote roots plugin_id with
      | Ok () -> ok_unit
      | Error err -> store_error_json err)
  | Error err, _ | _, Error err -> store_error_json err
