(* Live plugin bundle pack/unpack effect (fix round 12
   / pass 13, tools partition).

   Upstream: plugin-materialization/src/
   plugin_bundle_archive.rs (pack_plugin_bundle_tar_gz,
   unpack_plugin_bundle_tar_gz, unpack_npm_plugin_package)
   over tar 0.4.45 + flate2 1.1.8.  Decision bodies are
   Codex_plugin_bundle (preconditions, tree plan order,
   checked output path, size caps, error wordings) and
   Codex_archive_manifest_body (tar field codec),
   reused unchanged; gzip encode is
   Codex_deflate_miniz_body.gzip_encode_default and
   decode Codex_deflate_rsa_codec_body.gzip_decode.

   Tar writer shape (tar crate Builder defaults):
   Header::new_gnu (magic "ustar ", version " \0",
   mtime preset 0), HeaderMode::Complete metadata
   (mtime/uid/gid/full st_mode, size 0 for dirs,
   devmajor/devminor 0, entry type from st_mode),
   directory names slash-terminated, GNU longname
   ('L', "././@LongLink", path + NUL) past 100 bytes,
   two zero blocks at finish.  Numeric fields are
   zero-padded octal + NUL (octal_into), checksum
   field "%06o\0 ".  Registered residuals: the
   longname header's mode/uid/gid fields and the
   SizeLimitedBuffer failing-write byte count (flate2
   chunking) are not byte-verified; gzip bytes remain
   the miniz cluster (34/98/248/385), not this entry.
   Unpack reads ustar/GNU/pax headers (path/linkpath/
   size overrides), rejects links and other types with
   the upstream wordings, preserves header mode
   (masked to permission bits) on files. *)

module Bundle = Codex_plugin_bundle
module Archive = Codex_archive_manifest_body
module Json = Codex_json

(* Rust io::Error Display for the common kinds:
   "{strerror} (os error {errno})". *)
let rust_io_error (err : Unix.error) =
  let errno =
    match err with
    | Unix.EPERM -> 1
    | Unix.ENOENT -> 2
    | Unix.EINTR -> 4
    | Unix.EIO -> 5
    | Unix.EACCES -> 13
    | Unix.EEXIST -> 17
    | Unix.ENOTDIR -> 20
    | Unix.EISDIR -> 21
    | Unix.EINVAL -> 22
    | Unix.ENOSPC -> 28
    | Unix.EPIPE -> 32
    | Unix.ENAMETOOLONG -> 36
    | Unix.ENOSYS -> 38
    | Unix.ENOTEMPTY -> 39
    | Unix.ELOOP -> 40
    | _ -> 1
  in
  Printf.sprintf "%s (os error %d)" (Unix.error_message err) errno

let read_file path =
  let channel = open_in_bin path in
  let length = in_channel_length channel in
  let contents = really_input_string channel length in
  close_in channel;
  contents

let read_file_opt path =
  try Some (read_file path) with Sys_error _ -> None

let is_dir path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

let is_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

(* load_plugin_manifest loadability for the pack gate:
   a discovered manifest that parses; agent-plugin root
   manifests additionally need the supported schema
   and a valid agent name (invalid portable manifest
   test).  Legacy manifests parse as JSON objects. *)
let has_loadable_manifest plugin_path =
  let root_manifest = Filename.concat plugin_path "plugin.json" in
  let agent_ok =
    match read_file_opt root_manifest with
    | Some contents
      when Bundle.agent_plugin_schema_status contents
           = Bundle.Schema_supported -> (
        match Json.of_string contents with
        | Ok json -> (
            match Json.member "name" json with
            | Some (Json.String name) ->
                Bundle.is_valid_agent_plugin_name name
            | _ -> false)
        | Error _ -> false)
    | _ -> false
  in
  agent_ok
  || List.exists
       (fun relative ->
         match read_file_opt (Filename.concat plugin_path relative) with
         | Some contents -> (
             match Json.of_string contents with
             | Ok (Json.Object _) -> true
             | _ -> false)
         | None -> false)
       Bundle.discoverable_plugin_manifest_paths

(* ---- tar writer ---- *)

let octal_field value width =
  match Archive.tar_format_octal (Int64.of_int value) width with
  | Some field -> field
  | None ->
      (* base-256 for values past the octal field *)
      let bytes = Bytes.make width '\000' in
      let remaining = ref value in
      for i = width - 1 downto 1 do
        Bytes.set bytes i (Char.chr (!remaining land 0xff));
        remaining := !remaining lsr 8
      done;
      Bytes.set bytes 0
        (Char.chr (0x80 lor (!remaining land 0x7f)));
      Bytes.to_string bytes

let gnu_header ~name ~mode ~uid ~gid ~size ~mtime ~typeflag =
  let header = Bytes.make 512 '\000' in
  let put offset text =
    Bytes.blit_string text 0 header offset (String.length text)
  in
  put 0 (String.sub name 0 (min 100 (String.length name)));
  put 100 (octal_field mode 8);
  put 108 (octal_field uid 8);
  put 116 (octal_field gid 8);
  put 124 (octal_field size 12);
  put 136 (octal_field mtime 12);
  Bytes.set header 156 typeflag;
  put 257 "ustar ";
  put 263 " \000";
  put 329 (octal_field 0 8);
  put 337 (octal_field 0 8);
  let checksum = Archive.tar_checksum (Bytes.to_string header) in
  put 148 (Archive.tar_format_checksum checksum);
  Bytes.to_string header

let pad_to_block buffer length =
  let remainder = length mod 512 in
  if remainder <> 0 then
    Buffer.add_string buffer (String.make (512 - remainder) '\000')

let append_entry buffer ~name ~mode ~uid ~gid ~mtime ~typeflag
    ~data =
  if String.length name > 100 then begin
    let long_data = name ^ "\000" in
    Buffer.add_string buffer
      (gnu_header ~name:Archive.gnu_long_name ~mode:0o644 ~uid:0
         ~gid:0 ~size:(String.length long_data) ~mtime:0
         ~typeflag:'L');
    Buffer.add_string buffer long_data;
    pad_to_block buffer (String.length long_data)
  end;
  Buffer.add_string buffer
    (gnu_header ~name ~mode ~uid ~gid ~size:(String.length data)
       ~mtime ~typeflag);
  Buffer.add_string buffer data;
  pad_to_block buffer (String.length data)

(* append_plugin_tree: sorted by file name per level,
   dir entry then recursion, files with relative path,
   anything else an io error naming the full path. *)
let pack_tar plugin_path =
  let buffer = Buffer.create 8192 in
  let rec walk relative current =
    let names =
      Sys.readdir current |> Array.to_list |> List.sort String.compare
    in
    let rec go = function
      | [] -> Ok ()
      | name :: rest -> (
          let path = Filename.concat current name in
          let rel =
            if relative = "" then name else relative ^ "/" ^ name
          in
          let stats = Unix.lstat path in
          match stats.Unix.st_kind with
          | Unix.S_DIR -> (
              append_entry buffer ~name:(rel ^ "/")
                ~mode:(0o040000 lor stats.Unix.st_perm)
                ~uid:stats.Unix.st_uid ~gid:stats.Unix.st_gid
                ~mtime:(int_of_float stats.Unix.st_mtime)
                ~typeflag:'5' ~data:"";
              match walk rel path with
              | Error _ as error -> error
              | Ok () -> go rest)
          | Unix.S_REG -> (
              match read_file_opt path with
              | None ->
                  Error
                    (Bundle.Pack_io
                       (Printf.sprintf "%s: %s" path
                          "failed to read plugin file"))
              | Some data ->
                  append_entry buffer ~name:rel
                    ~mode:(0o100000 lor stats.Unix.st_perm)
                    ~uid:stats.Unix.st_uid
                    ~gid:stats.Unix.st_gid
                    ~mtime:(int_of_float stats.Unix.st_mtime)
                    ~typeflag:'0' ~data;
                  go rest)
          | _ ->
              Error
                (Bundle.Pack_io
                   (Printf.sprintf
                      "unsupported plugin archive entry type: %s"
                      path)))
    in
    go names
  in
  match walk "" plugin_path with
  | Error _ as error -> error
  | Ok () ->
      Buffer.add_string buffer (String.make 1024 '\000');
      Ok (Buffer.contents buffer)

let pack_plugin_bundle_tar_gz ~plugin_path ~max_bytes =
  match
    Bundle.check_pack_preconditions ~path:plugin_path
      ~is_dir:(is_dir plugin_path)
      ~has_legacy_manifest_file:
        (is_file
           (Filename.concat plugin_path ".codex-plugin/plugin.json"))
      ~has_loadable_manifest:(has_loadable_manifest plugin_path)
  with
  | Error _ as error -> error
  | Ok () -> (
      match pack_tar plugin_path with
      | Error _ as error -> error
      | Ok tar ->
          let archive =
            Codex_deflate_miniz_body.gzip_encode_default tar
          in
          if String.length archive > max_bytes then
            Error
              (Bundle.Pack_archive_too_large
                 { bytes = String.length archive; max_bytes })
          else Ok archive)

(* ---- tar reader + unpack ---- *)

type raw_entry = {
  path : string;
  typeflag : char;
  size : int;
  mode : int;
  data : string;
}

let field_text header offset width =
  let raw = String.sub header offset width in
  match String.index_opt raw '\000' with
  | Some stop -> String.sub raw 0 stop
  | None -> raw

let field_number header offset width =
  match Archive.tar_parse_octal (String.sub header offset width) with
  | Ok value -> Int64.to_int value
  | Error _ -> 0

let parse_tar tar =
  let total = String.length tar in
  let rec go offset long_name pax acc =
    if offset + 512 > total then Ok (List.rev acc)
    else
      let header = String.sub tar offset 512 in
      if Archive.tar_header_is_zero_block header then
        Ok (List.rev acc)
      else
        let size = field_number header 124 12 in
        let data_start = offset + 512 in
        if data_start + size > total then
          Error "failed to read plugin bundle tar entry"
        else
          let data = String.sub tar data_start size in
          let next =
            data_start + Archive.tar_padded_size (Int64.of_int size)
          in
          let typeflag = header.[156] in
          match typeflag with
          | 'L' ->
              let name =
                match String.index_opt data '\000' with
                | Some stop -> String.sub data 0 stop
                | None -> data
              in
              go next (Some name) pax acc
          | 'K' -> go next long_name pax acc
          | 'x' | 'g' -> (
              match Archive.pax_parse_records data with
              | Ok records -> go next long_name (records @ pax) acc
              | Error _ ->
                  Error "failed to read plugin bundle tar entry")
          | _ ->
              let name =
                match List.assoc_opt "path" pax with
                | Some path -> path
                | None -> (
                    match long_name with
                    | Some name -> name
                    | None ->
                        let prefix = field_text header 345 155 in
                        let name = field_text header 0 100 in
                        if
                          prefix <> ""
                          && String.sub header 257 5 = "ustar"
                          && header.[262] = '\000'
                        then prefix ^ "/" ^ name
                        else name)
              in
              let size =
                match List.assoc_opt "size" pax with
                | Some text ->
                    Option.value (int_of_string_opt text) ~default:size
                | None -> size
              in
              let entry =
                { path = name;
                  typeflag;
                  size;
                  mode = field_number header 100 8;
                  data }
              in
              go next None [] (entry :: acc)
  in
  go 0 None [] []

let entry_kind_of_typeflag = function
  | '5' -> Bundle.Tar_dir
  | '0' | '\000' | '7' -> Bundle.Tar_file
  | '1' -> Bundle.Tar_hard_link
  | '2' -> Bundle.Tar_symlink
  | '3' -> Bundle.Tar_other "Char"
  | '4' -> Bundle.Tar_other "Block"
  | '6' -> Bundle.Tar_other "Fifo"
  | other ->
      Bundle.Tar_other (Printf.sprintf "Other(%d)" (Char.code other))

let rec mkdir_p path =
  if path = "" || path = "." || Sys.file_exists path then Ok ()
  else
    match mkdir_p (Filename.dirname path) with
    | Error _ as error -> error
    | Ok () -> (
        try
          Unix.mkdir path 0o755;
          Ok ()
        with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
        | Unix.Unix_error (err, _, _) -> Error err)

let unpack_plugin_bundle_tar_gz ~bytes ~destination ~max_total_bytes
    =
  match mkdir_p destination with
  | Error err ->
      Error
        (Bundle.Unpack_io
           { context =
               "failed to create plugin bundle extraction directory";
             source = rust_io_error err })
  | Ok () -> (
      match
        Codex_deflate_rsa_codec_body.gzip_decode
          ~max_output:(Int64.to_int max_total_bytes + 1048576)
          bytes
      with
      | Error err ->
          Error
            (Bundle.Unpack_io
               { context = "failed to read plugin bundle tar";
                 source =
                   Codex_deflate_rsa_codec_body.gzip_error_display
                     err })
      | Ok (tar, _trailing) -> (
          match parse_tar tar with
          | Error context ->
              Error
                (Bundle.Unpack_io
                   { context; source = "unexpected end of archive" })
          | Ok entries ->
              let plan_entries =
                List.map
                  (fun entry ->
                    { Bundle.entry_path = entry.path;
                      entry_kind = entry_kind_of_typeflag entry.typeflag;
                      entry_size = Int64.of_int entry.size;
                      entry_mode = entry.mode })
                  entries
              in
              match
                Bundle.plan_unpack_entries ~windows:false
                  ~destination ~max_total_bytes plan_entries
              with
              | Error _ as error -> error
              | Ok actions ->
                  let rec apply entries actions =
                    match (entries, actions) with
                    | [], [] -> Ok ()
                    | entry :: entries', action :: actions' -> (
                        match action with
                        | Bundle.Create_dir output_path -> (
                            match mkdir_p output_path with
                            | Ok () -> apply entries' actions'
                            | Error err ->
                                Error
                                  (Bundle.Unpack_io
                                     { context =
                                         "failed to create plugin \
                                          bundle directory";
                                       source = rust_io_error err }))
                        | Bundle.Write_file { output_path; mode; _ } ->
                            let parent = Filename.dirname output_path in
                            if parent = "" then
                              Error
                                (Bundle.Unpack_invalid_bundle
                                   (Printf.sprintf
                                      "plugin bundle output path has \
                                       no parent: %s"
                                      output_path))
                            else (
                              match mkdir_p parent with
                              | Error err ->
                                  Error
                                    (Bundle.Unpack_io
                                       { context =
                                           "failed to create plugin \
                                            bundle directory";
                                         source = rust_io_error err })
                              | Ok () -> (
                                  try
                                    let channel =
                                      open_out_bin output_path
                                    in
                                    output_string channel entry.data;
                                    close_out channel;
                                    Unix.chmod output_path
                                      (mode land 0o7777);
                                    apply entries' actions'
                                  with
                                  | Sys_error message ->
                                      Error
                                        (Bundle.Unpack_io
                                           { context =
                                               "failed to unpack \
                                                plugin bundle entry";
                                             source = message })
                                  | Unix.Unix_error (err, _, _) ->
                                      Error
                                        (Bundle.Unpack_io
                                           { context =
                                               "failed to unpack \
                                                plugin bundle entry";
                                             source =
                                               rust_io_error err }))))
                    | _ -> Ok ()
                  in
                  apply entries actions))

(* unpack_npm_plugin_package: fresh extracted dir via
   create_dir (never reuse, never follow a symlink),
   250MiB cap, package/ root must exist. *)
let unpack_npm_plugin_package ~bytes ~staging =
  let destination = Filename.concat staging "extracted" in
  match
    try
      Unix.mkdir destination 0o755;
      Ok ()
    with Unix.Unix_error (err, _, _) -> Error err
  with
  | Error err ->
      Error
        (Printf.sprintf
           "failed to create npm extraction directory: %s"
           (rust_io_error err))
  | Ok () -> (
      match
        unpack_plugin_bundle_tar_gz ~bytes ~destination
          ~max_total_bytes:Bundle.npm_max_extracted_bytes
      with
      | Error error ->
          Error
            (Printf.sprintf "failed to extract npm plugin package: %s"
               (Bundle.unpack_error_to_string error))
      | Ok () ->
          let plugin_root = Filename.concat destination "package" in
          if is_dir plugin_root then Ok plugin_root
          else
            Error
              (Printf.sprintf
                 "npm pack completed without creating plugin package \
                  directory %s"
                 plugin_root))
