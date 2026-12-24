(* Plugin archive/manifest live backend body semantics
   (tools side, round 13): the tar/gzip codec, archive
   signature verification, manifest full parse/resolve,
   command-migration rendering, remote catalog and reconcile
   orchestration registered as long tail after rounds 6/11/
   12, plus crate-goldens precision. Transcribed 1:1 as pure
   steps over injected results; nothing is downloaded,
   extracted, fetched or verified against a live service
   here (hard rule to 2026-12-24 07:36 CST). The tar/gzip
   header codec and CRC32 below are executable pure code;
   DEFLATE bitstream and RSA verification are host codec
   steps whose framing/validation order is transcribed.

   Upstream, by section:
   1. plugin-materialization/src/plugin_bundle_archive.rs
      (pack/unpack over tar =0.4.45 + flate2 1.1.8, workspace
      Cargo.toml) + the ustar/gzip wire formats those crates
      implement.
   2. plugin-archive-verification/src/{archive_verification,
      archive_signing_keys}.rs.
   3. plugin-materialization/src/manifest.rs resolve layer.
   4. plugin-materialization/src/command_migration{,.rs,
      /render.rs,/plugin.rs}.
   5. plugin-materialization/src/{remote,reconcile}.rs.
   6. Crate goldens precision over Codex_crate_goldens /
      Codex_precomputed_export_compare (measured at 52baeae).

   ococ reuse: Codex_plugin_bundle sha256_hex and
   Codex_fs_helper_image_codec_body base64 STANDARD reused unchanged;
   Codex_json reused for manifest/download payloads. ococ
   has no tar/gzip/RSA codec (grep: no inflate/deflate/tar
   in lib/), so the format codec is transcribed here. *)

module Json = Codex_json
module Bundle = Codex_plugin_bundle
module Fs_image = Codex_fs_helper_image_codec_body
module Goldens = Codex_crate_goldens

(* ============================================================ *)
(* 1. tar/gzip codec + bundle archive                           *)
(* ============================================================ *)

let tar_crate_version = "0.4.45"
let flate2_version = "1.1.8"
let tar_block_size = 512

(* ustar header field layout (offset, width): name 0/100,
   mode 100/8, uid 108/8, gid 116/8, size 124/12, mtime
   136/12, chksum 148/8, typeflag 156/1, linkname 157/100,
   magic 257/6 ("ustar\0"), version 263/2 ("00"), uname
   265/32, gname 297/32, devmajor 329/8, devminor 337/8,
   prefix 345/155, pad 500/12. GNU longname/longlink use
   typeflags 'L'/'K' with name "././@LongLink"; pax extended
   headers 'x' (per-file) and 'g' (global) carry
   "len key=value\n" records. *)
let ustar_fields =
  [ ("name", 0, 100); ("mode", 100, 8); ("uid", 108, 8);
    ("gid", 116, 8); ("size", 124, 12); ("mtime", 136, 12);
    ("chksum", 148, 8); ("typeflag", 156, 1);
    ("linkname", 157, 100); ("magic", 257, 6); ("version", 263, 2);
    ("uname", 265, 32); ("gname", 297, 32); ("devmajor", 329, 8);
    ("devminor", 337, 8); ("prefix", 345, 155) ]

let ustar_magic = "ustar\000"
let ustar_version = "00"
let gnu_long_name = "././@LongLink"

type tar_entry_type =
  | Tar_regular (* '0' or '\0' *)
  | Tar_hard_link (* '1' *)
  | Tar_symlink (* '2' *)
  | Tar_char_device (* '3' *)
  | Tar_block_device (* '4' *)
  | Tar_directory (* '5' *)
  | Tar_fifo (* '6' *)
  | Tar_contiguous (* '7' *)
  | Tar_pax_extended (* 'x' *)
  | Tar_pax_global (* 'g' *)
  | Tar_gnu_longname (* 'L' *)
  | Tar_gnu_longlink (* 'K' *)
  | Tar_other of char

let tar_type_of_char = function
  | '0' | '\000' -> Tar_regular
  | '1' -> Tar_hard_link
  | '2' -> Tar_symlink
  | '3' -> Tar_char_device
  | '4' -> Tar_block_device
  | '5' -> Tar_directory
  | '6' -> Tar_fifo
  | '7' -> Tar_contiguous
  | 'x' -> Tar_pax_extended
  | 'g' -> Tar_pax_global
  | 'L' -> Tar_gnu_longname
  | 'K' -> Tar_gnu_longlink
  | c -> Tar_other c

let tar_is_file = function Tar_regular | Tar_contiguous -> true
  | _ -> false

let tar_is_dir = function Tar_directory -> true | _ -> false
let tar_is_link = function Tar_hard_link | Tar_symlink -> true
  | _ -> false

(* Numeric fields: ASCII octal, zero/space padded, NUL or
   space terminated; when the value does not fit, base-256
   (binary) encoding with the high bit of the first byte
   set. Parsing trims leading spaces/NULs and stops at the
   first NUL/space. *)
let tar_parse_octal field =
  let n = String.length field in
  if n > 0 && Char.code field.[0] land 0x80 <> 0 then begin
    (* base-256 *)
    let acc = ref (Int64.of_int (Char.code field.[0] land 0x7f)) in
    for i = 1 to n - 1 do
      acc :=
        Int64.add (Int64.shift_left !acc 8)
          (Int64.of_int (Char.code field.[i]))
    done;
    Ok !acc
  end
  else begin
    let acc = ref 0L and seen = ref false and bad = ref false in
    let stop = ref false in
    String.iter
      (fun c ->
        if not !stop then
          match c with
          | ' ' | '\000' -> if !seen then stop := true
          | '0' .. '7' ->
              seen := true;
              acc :=
                Int64.add (Int64.shift_left !acc 3)
                  (Int64.of_int (Char.code c - Char.code '0'))
          | _ -> bad := true)
      field;
    if !bad then Error "invalid octal in tar header" else Ok !acc
  end

let tar_format_octal value width =
  (* width includes the terminator; tar crate writes
     zero-padded octal then NUL (mode/uid/gid/dev) or space
     (size/mtime/chksum variants are reader-tolerated). *)
  let digits = width - 1 in
  let s = Printf.sprintf "%0*Lo" digits value in
  if String.length s > digits then None else Some (s ^ "\000")

(* Checksum: unsigned sum of all 512 header bytes with the
   chksum field counted as spaces; stored as 6 octal digits,
   NUL, space. Readers also accept the signed-char sum for
   pre-POSIX archives. *)
let tar_checksum header =
  let sum = ref 0 in
  for i = 0 to tar_block_size - 1 do
    let b =
      if i >= 148 && i < 156 then Char.code ' '
      else Char.code header.[i]
    in
    sum := !sum + b
  done;
  !sum

let tar_checksum_signed header =
  let sum = ref 0 in
  for i = 0 to tar_block_size - 1 do
    let b =
      if i >= 148 && i < 156 then Char.code ' '
      else
        let c = Char.code header.[i] in
        if c >= 128 then c - 256 else c
    in
    sum := !sum + b
  done;
  !sum

let tar_format_checksum sum = Printf.sprintf "%06o\000 " sum

let tar_header_is_zero_block block =
  let zero = ref true in
  String.iter (fun c -> if c <> '\000' then zero := false) block;
  !zero

(* Archive end: two consecutive zero blocks; readers stop
   there and ignore trailing padding to the record size
   (tar crate default record = 20 blocks when writing via
   Builder finish; entries() tolerates EOF after one zero
   block or at a block boundary). Entry data is padded to
   a 512 multiple. *)
let tar_data_blocks size =
  Int64.to_int (Int64.div (Int64.add size 511L) 512L)

let tar_padded_size size = tar_data_blocks size * tar_block_size

(* ustar name split: paths over 100 bytes split at a '/'
   into prefix (<=155) + name (<=100); no valid split means
   the writer falls back to pax/gnu longname. A trailing
   slash on directories is preserved in the name. *)
let ustar_split_path path =
  if String.length path <= 100 then Some ("", path)
  else begin
    let best = ref None in
    String.iteri
      (fun i c ->
        if c = '/' then begin
          let prefix = String.sub path 0 i in
          let name =
            String.sub path (i + 1) (String.length path - i - 1)
          in
          if String.length prefix <= 155 && String.length name <= 100
             && name <> ""
          then best := Some (prefix, name)
        end)
      path;
    !best
  end

let ustar_join_path ~prefix ~name =
  if prefix = "" then name else prefix ^ "/" ^ name

(* pax record: "%d %s=%s\n" where the length includes its
   own digits; keys path/linkpath/size/mtime override the
   ustar fields for the next entry ('x') or all following
   ('g'). *)
let pax_record key value =
  let body = Printf.sprintf " %s=%s\n" key value in
  let rec fix digits =
    let len = digits + String.length body in
    if String.length (string_of_int len) = digits then
      string_of_int len ^ body
    else fix (digits + 1)
  in
  fix 1

let pax_parse_records data =
  let n = String.length data in
  let rec go pos acc =
    if pos >= n then Ok (List.rev acc)
    else
      match String.index_from_opt data pos ' ' with
      | None -> Error "malformed pax record"
      | Some sp -> (
          match int_of_string_opt (String.sub data pos (sp - pos)) with
          | None -> Error "malformed pax record length"
          | Some len ->
              if len <= 0 || pos + len > n then
                Error "pax record overruns header"
              else
                let record = String.sub data (sp + 1) (len - (sp - pos) - 2) in
                (match String.index_opt record '=' with
                 | None -> Error "pax record missing ="
                 | Some eq ->
                     go (pos + len)
                       ((String.sub record 0 eq,
                         String.sub record (eq + 1)
                           (String.length record - eq - 1))
                        :: acc)))
  in
  go 0 []

(* gzip member (flate2 GzEncoder/GzDecoder): header 1f 8b
   08 FLG MTIME(4 LE) XFL OS; FLG bits FTEXT1 FHCRC2 FEXTRA4
   FNAME8 FCOMMENT16; optional extra/name/comment zero-
   terminated, header CRC16 = low 16 bits of CRC32 of the
   header so far. DEFLATE body (Compression::default = 6).
   Trailer CRC32 (IEEE, reflected poly 0xedb88320) of the
   uncompressed data + ISIZE mod 2^32, both LE. GzDecoder
   reads ONE member (MultiGzDecoder would read all);
   trailing garbage after the member is not consumed by
   the single-member decoder the bundle code uses. *)
let gzip_magic = "\x1f\x8b"
let gzip_method_deflate = 8
let gzip_default_compression_level = 6

let crc32_table =
  Array.init 256 (fun i ->
      let c = ref (Int32.of_int i) in
      for _ = 1 to 8 do
        c :=
          if Int32.logand !c 1l <> 0l then
            Int32.logxor 0xedb88320l (Int32.shift_right_logical !c 1)
          else Int32.shift_right_logical !c 1
      done;
      !c)

let crc32 data =
  let crc = ref 0xffffffffl in
  String.iter
    (fun ch ->
      let idx =
        Int32.to_int
          (Int32.logand
             (Int32.logxor !crc (Int32.of_int (Char.code ch)))
             0xffl)
      in
      crc :=
        Int32.logxor crc32_table.(idx)
          (Int32.shift_right_logical !crc 8))
    data;
  Int32.logxor !crc 0xffffffffl

type gzip_header = {
  flg : int;
  mtime : int32;
  xfl : int;
  os : int;
  extra : string option;
  name : string option;
  comment : string option;
  header_len : int;
}

let gzip_parse_header data =
  let n = String.length data in
  let byte i = Char.code data.[i] in
  if n < 10 then Error "gzip header truncated"
  else if byte 0 <> 0x1f || byte 1 <> 0x8b then Error "bad gzip magic"
  else if byte 2 <> gzip_method_deflate then
    Error "unknown gzip compression method"
  else
    let flg = byte 3 in
    if flg land 0xe0 <> 0 then Error "reserved gzip flag bits set"
    else
      let pos = ref 10 in
      let extra = ref None and name = ref None and comment = ref None in
      let ok = ref true in
      if flg land 4 <> 0 then begin
        if !pos + 2 > n then ok := false
        else begin
          let xlen = byte !pos lor (byte (!pos + 1) lsl 8) in
          if !pos + 2 + xlen > n then ok := false
          else begin
            extra := Some (String.sub data (!pos + 2) xlen);
            pos := !pos + 2 + xlen
          end
        end
      end;
      let read_z () =
        match String.index_from_opt data !pos '\000' with
        | None -> ok := false; None
        | Some z ->
            let s = String.sub data !pos (z - !pos) in
            pos := z + 1;
            Some s
      in
      if !ok && flg land 8 <> 0 then name := read_z ();
      if !ok && flg land 16 <> 0 then comment := read_z ();
      if !ok && flg land 2 <> 0 then begin
        if !pos + 2 > n then ok := false
        else begin
          let stored = byte !pos lor (byte (!pos + 1) lsl 8) in
          let computed =
            Int32.to_int
              (Int32.logand (crc32 (String.sub data 0 !pos)) 0xffffl)
          in
          if stored <> computed then ok := false;
          pos := !pos + 2
        end
      end;
      if not !ok then Error "gzip header malformed"
      else
        Ok
          { flg;
            mtime =
              Int32.logor (Int32.of_int (byte 4))
                (Int32.shift_left (Int32.of_int (byte 5)) 8)
              |> Int32.logor
                   (Int32.shift_left (Int32.of_int (byte 6)) 16)
              |> Int32.logor
                   (Int32.shift_left (Int32.of_int (byte 7)) 24);
            xfl = byte 8; os = byte 9; extra = !extra; name = !name;
            comment = !comment; header_len = !pos }

let gzip_trailer ~uncompressed =
  let crc = crc32 uncompressed in
  let isize = Int32.of_int (String.length uncompressed land 0xffffffff) in
  (crc, isize)

(* DEFLATE framing facts the host codec must honor: blocks
   BFINAL(1) BTYPE(2: 00 stored, 01 fixed Huffman, 10
   dynamic, 11 reserved=error); stored blocks byte-align
   then LEN/NLEN ones-complement; LZ77 window 32KiB, match
   lengths 3..258, distances 1..32768. *)
let deflate_window_bytes = 32768
let deflate_min_match = 3
let deflate_max_match = 258

(* ---- plugin_bundle_archive.rs bodies ---- *)

type pack_error =
  | Pack_invalid_path of { path : string; reason : string }
  | Pack_too_large of { bytes : int; max_bytes : int }
  | Pack_io of string

let pack_error_display = function
  | Pack_invalid_path { path; reason } ->
      Printf.sprintf "invalid plugin path `%s`: %s" path reason
  | Pack_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "plugin archive would be %d bytes, exceeding maximum size of %d \
         bytes"
        bytes max_bytes
  | Pack_io source ->
      Printf.sprintf "failed to archive plugin bundle: %s" source

(* pack preconditions: dir, then .codex-plugin/plugin.json
   file OR a loadable (agent) manifest; walk sorted by file
   name at every level, dirs appended before contents
   (append_dir then recurse), files append_path_with_name
   (header mode/mtime from FS), anything else (symlink,
   fifo, ...) io Other "unsupported plugin archive entry
   type: {path}". SizeLimitedBuffer: write fails whole
   (no partial) when next_len > max, checked_add overflow
   reports usize::MAX; the limit error is downcast back to
   ArchiveTooLarge, other io stays Io. Gzip level default. *)
let pack_precondition ~is_dir ~has_legacy_manifest ~has_agent_manifest
    path =
  if not is_dir then
    Error
      (Pack_invalid_path { path; reason = "expected a plugin directory" })
  else if (not has_legacy_manifest) && not has_agent_manifest then
    Error
      (Pack_invalid_path
         { path;
           reason =
             "missing .codex-plugin/plugin.json or valid Agent Plugin \
              manifest" })
  else Ok ()

let size_limited_write ~current_len ~buf_len ~max_bytes =
  let next = current_len + buf_len in
  if next < current_len then Error (max_int, max_bytes)
  else if next > max_bytes then Error (next, max_bytes)
  else Ok next

type unpack_error =
  | Unpack_too_large of { bytes : int64; max_bytes : int64 }
  | Unpack_io of { context : string; source : string }
  | Unpack_invalid of string

let unpack_error_display = function
  | Unpack_too_large { bytes; max_bytes } ->
      Printf.sprintf
        "plugin bundle extracted size would be %Ld bytes, exceeding \
         maximum total size of %Ld bytes"
        bytes max_bytes
  | Unpack_io { context; source } ->
      Printf.sprintf "%s: %s" context source
  | Unpack_invalid message -> message

(* unpack order per entry: path checked BEFORE type dispatch
   (even directories/links must not escape); dir ->
   create_dir_all, continue (size not charged); file ->
   charge extracted size (checked_add, overflow reports
   u64::MAX), parent required, create_dir_all(parent),
   entry.unpack (header mode preserved incl. exec bit);
   hard/symlink -> InvalidBundle link wording; other types
   -> unsupported type Debug wording. Destination
   create_dir_all first; entries()/entry/path errors carry
   their contexts. *)
let unpack_contexts =
  [ "failed to create plugin bundle extraction directory";
    "failed to read plugin bundle tar";
    "failed to read plugin bundle tar entry";
    "failed to read plugin bundle tar entry path";
    "failed to create plugin bundle directory";
    "failed to unpack plugin bundle entry" ]

let enforce_extracted_size ~entry_size ~extracted ~max_total =
  let next = Int64.add extracted entry_size in
  if next < extracted then
    Error (Unpack_too_large { bytes = Int64.max_int; max_bytes = max_total })
  else if next > max_total then
    Error (Unpack_too_large { bytes = next; max_bytes = max_total })
  else Ok next

(* checked_tar_output_path: Normal components pushed (on
   Windows a component containing ':' is rejected -- push
   would reparse a drive prefix); CurDir skipped; ParentDir/
   RootDir/Prefix/colon-Normal -> escapes wording; no
   Normal component at all -> empty path wording. *)
let checked_tar_output_path ~destination ~entry_name ~is_windows =
  let components = String.split_on_char '/' entry_name in
  let rec go acc has = function
    | [] ->
        if has then Ok (destination ^ "/" ^ String.concat "/" (List.rev acc))
        else
          Error
            (Unpack_invalid "plugin bundle tar entry has an empty path")
    | ("" | ".") :: rest -> go acc has rest
    | ".." :: _ ->
        Error
          (Unpack_invalid
             (Printf.sprintf
                "plugin bundle tar entry `%s` escapes extraction root"
                entry_name))
    | comp :: rest ->
        if is_windows && String.contains comp ':' then
          Error
            (Unpack_invalid
               (Printf.sprintf
                  "plugin bundle tar entry `%s` escapes extraction root"
                  entry_name))
        else go (comp :: acc) true rest
  in
  if String.length entry_name > 0 && entry_name.[0] = '/' then
    Error
      (Unpack_invalid
         (Printf.sprintf
            "plugin bundle tar entry `%s` escapes extraction root"
            entry_name))
  else go [] false components

let unpack_link_error entry_path =
  Unpack_invalid
    (Printf.sprintf "plugin bundle tar entry `%s` is a link" entry_path)

let unpack_unsupported_error entry_path type_debug =
  Unpack_invalid
    (Printf.sprintf "plugin bundle tar entry `%s` has unsupported type %s"
       entry_path type_debug)

(* npm package: fresh staging/extracted (create_dir, not
   all -- must not pre-exist), 250MiB cap, root must be
   extracted/package dir; error wordings wrap. *)
let npm_max_extracted_bytes = 250 * 1024 * 1024

(* ============================================================ *)
(* 2. archive verification                                      *)
(* ============================================================ *)

let archive_signing_algorithm = "RSA_PKCS1_SHA256"
let max_signature_base64_bytes = 2048
let max_key_id_bytes = 512
let archive_verification_event = "codex.plugins.archive_verification"
let archive_download_failed_event = "codex.plugins.archive_download_failed"

type bundle_download_error =
  | Download_unsigned_blocked
  | Download_signature_rejected
  | Download_invalid_metadata
  | Download_url_unavailable

let bundle_download_error_name = function
  | Download_unsigned_blocked -> "unsigned_blocked"
  | Download_signature_rejected -> "signature_rejected"
  | Download_invalid_metadata -> "invalid_metadata"
  | Download_url_unavailable -> "url_unavailable"

(* RemotePluginArchiveDownload serde: bundle_download_url
   persisted; bundle_size_bytes skip_serializing, decoded
   as u64 filtered > 0 (anything else None, never an
   error); bundle_download_error flattened diagnostic,
   duplicate/malformed isolated to None, only the four
   string codes; id -> release_id non-empty string only;
   signing skip_serializing. Debug shows release_id +
   signing only (URL may carry credentials). *)
let deserialize_bundle_size = function
  | Json.Int n when n > 0 -> Some n
  | _ -> None

let deserialize_release_id = function
  | Json.String id when id <> "" -> Some id
  | _ -> None

let deserialize_download_error = function
  | Some "unsigned_blocked" -> Some Download_unsigned_blocked
  | Some "signature_rejected" -> Some Download_signature_rejected
  | Some "invalid_metadata" -> Some Download_invalid_metadata
  | Some "url_unavailable" -> Some Download_url_unavailable
  | _ -> None

type signing_metadata = {
  sha256 : string;
  signature : string;
  key_id : string;
  algorithm : string;
}

type archive_verification_state =
  | Verification_absent
  | Verification_present of signing_metadata
  | Verification_malformed

(* Signing deserialize: null -> Absent, object parsing as
   SigningMetadata -> Present, object failing -> Malformed,
   any other JSON type -> Malformed. Malformed is deferred
   to download so cached versions stay reusable. *)
let classify_signing_value = function
  | Json.Null -> Verification_absent
  | Json.Object fields -> (
      match
        ( Json.member "sha256" (Json.Object fields),
          Json.member "signature" (Json.Object fields),
          Json.member "key_id" (Json.Object fields),
          Json.member "algorithm" (Json.Object fields) )
      with
      | Some (Json.String sha256), Some (Json.String signature),
        Some (Json.String key_id), Some (Json.String algorithm) ->
          Verification_present { sha256; signature; key_id; algorithm }
      | _ -> Verification_malformed)
  | Json.Bool _ | Json.Int _ | Json.Float _ | Json.Raw_number _ | Json.String _
  | Json.Array _ ->
      Verification_malformed

type verification_outcome = Verified | Not_required

let verification_outcome_name = function
  | Verified -> "verified"
  | Not_required -> "not_required"

type verification_failure =
  | Fail_malformed_metadata
  | Fail_unsupported_algorithm
  | Fail_digest_mismatch
  | Fail_digest_computation
  | Fail_authentication_required
  | Fail_signing_keys_unavailable
  | Fail_invalid_signing_keys_response
  | Fail_unknown_signing_key
  | Fail_unsupported_key_purpose
  | Fail_unsupported_key_algorithm
  | Fail_invalid_public_key
  | Fail_signature_mismatch

let verification_failure_name = function
  | Fail_malformed_metadata -> "malformed_metadata"
  | Fail_unsupported_algorithm -> "unsupported_archive_algorithm"
  | Fail_digest_mismatch -> "digest_mismatch"
  | Fail_digest_computation -> "digest_computation_failed"
  | Fail_authentication_required -> "authentication_required"
  | Fail_signing_keys_unavailable -> "signing_keys_unavailable"
  | Fail_invalid_signing_keys_response -> "invalid_signing_keys_response"
  | Fail_unknown_signing_key -> "unknown_signing_key"
  | Fail_unsupported_key_purpose -> "unsupported_key_purpose"
  | Fail_unsupported_key_algorithm -> "unsupported_key_algorithm"
  | Fail_invalid_public_key -> "invalid_public_key"
  | Fail_signature_mismatch -> "signature_mismatch"

let verification_failure_display = function
  | Fail_malformed_metadata -> "archive signature metadata is malformed"
  | Fail_unsupported_algorithm -> "archive signature algorithm is unsupported"
  | Fail_digest_mismatch ->
      "archive digest does not match its signed metadata"
  | Fail_digest_computation -> "archive digest computation failed"
  | Fail_authentication_required ->
      "authentication is required to fetch archive signing keys"
  | Fail_signing_keys_unavailable -> "archive signing keys are unavailable"
  | Fail_invalid_signing_keys_response ->
      "archive signing-key response is invalid"
  | Fail_unknown_signing_key -> "archive signing key is unknown"
  | Fail_unsupported_key_purpose ->
      "archive signing key has an unsupported purpose"
  | Fail_unsupported_key_algorithm ->
      "archive signing key has an unsupported algorithm"
  | Fail_invalid_public_key -> "archive signing public key is invalid"
  | Fail_signature_mismatch -> "archive signature does not verify"

(* DetachedSignature validation order: algorithm first
   (Unsupported, before any decoding); sha256 hex decode to
   exactly 32 bytes and re-encode equality (lowercase only)
   else Malformed; signature base64 length <= 2048 and
   key_id 1..=512 bytes else Malformed; signature STANDARD
   base64 decode, non-empty, else Malformed. *)
let is_lower_hex_digest s =
  String.length s = 64
  &&
  let ok = ref true in
  String.iter
    (fun c ->
      if not ((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')) then
        ok := false)
    s;
  !ok

let validate_signing_metadata meta =
  if meta.algorithm <> archive_signing_algorithm then
    Error Fail_unsupported_algorithm
  else if not (is_lower_hex_digest meta.sha256) then
    Error Fail_malformed_metadata
  else if String.length meta.signature > max_signature_base64_bytes
          || meta.key_id = ""
          || String.length meta.key_id > max_key_id_bytes
  then Error Fail_malformed_metadata
  else
    match Fs_image.base64_decode meta.signature with
    | Ok bytes when bytes <> "" -> Ok bytes
    | _ -> Error Fail_malformed_metadata

(* verify() order: Absent -> NotRequired (bytes returned,
   no key fetch); Malformed -> MalformedMetadata; detached
   validation; SHA-256 on spawn_blocking (join failure ->
   DigestComputationFailed); digest equality (Mismatch)
   BEFORE key lookup; key fetch; archive_kind from key
   purpose; key algorithm check; SPKI base64 decode +
   RSA_PKCS1_2048_8192_SHA256 parse (InvalidPublicKey);
   verify_digest_sig (SignatureMismatch). Telemetry outcome
   is the failure name or verified/not_required, archive_
   kind stays "unknown" until a key is fetched. RSA
   PKCS#1 v1.5 verify: m = s^e mod n, EM must equal
   00 01 FF..FF 00 || DigestInfo(SHA-256) || digest, key
   2048..8192 bits. *)
let verify_steps =
  [ "absent_not_required_or_malformed"; "detached_validation";
    "sha256_blocking"; "digest_equality"; "key_lookup";
    "key_algorithm"; "spki_decode_parse"; "rsa_verify_digest" ]

let sha256_digest_info_prefix =
  "\x30\x31\x30\x0d\x06\x09\x60\x86\x48\x01\x65\x03\x04\x02\x01\x05\x00\
   \x04\x20"

let archive_digest_hex bytes = Bundle.sha256_hex bytes

(* Signing keys: purposes, caps, endpoint shape. *)
let marketplace_archive_purpose = "PLUGIN_RELEASE_ARCHIVE_SIGNING"
let eval_archive_purpose = "EVAL_PLUGIN_RELEASE_ARCHIVE_SIGNING"
let max_cached_scopes = 8
let max_signing_keys = 64
let max_signing_keys_response_bytes = 128 * 1024
let max_public_key_base64_bytes = 16 * 1024

let signing_keys_url service_base_url =
  let rec trim s =
    if s <> "" && s.[String.length s - 1] = '/' then
      trim (String.sub s 0 (String.length s - 1))
    else s
  in
  trim service_base_url ^ "/ps/plugins/signing-keys"

let archive_kind_of_purpose = function
  | p when p = marketplace_archive_purpose -> "release"
  | p when p = eval_archive_purpose -> "eval"
  | _ -> "unknown"

(* Cache scope: missing/empty Authorization -> fresh
   uncached scope every time (custom-header auth always
   fetches); else scope key = (endpoint, SHA-256 over
   headers sorted by name, "name:value\n" each -- all
   headers, not just Authorization). Scopes LRU: move hit
   to front, truncate to 8. *)
let scope_cacheable ~authorization_present_nonempty =
  authorization_present_nonempty

let scope_fingerprint headers =
  let sorted = List.sort (fun (a, _) (b, _) -> compare a b) headers in
  Bundle.sha256_hex
    (String.concat ""
       (List.map (fun (n, v) -> n ^ ":" ^ v ^ "\n") sorted))

let scope_lru_touch scopes key =
  let rest = List.filter (fun k -> k <> key) scopes in
  let all = key :: rest in
  let rec take n = function
    | [] -> []
    | _ when n = 0 -> []
    | x :: xs -> x :: take (n - 1) xs
  in
  take max_cached_scopes all

(* Scoped fetch single-flight: fresh cached key returns
   without the refresh semaphore; waiters whose observed
   completed_fetches changed share the completed result
   even if expired/absent; a caller that will fetch first
   clears last_fetch (failed refresh may mean lost access);
   completed_fetches wrapping_add 1 per fetch. Freshness:
   expires_at <= now is stale (strictly future required);
   TTL overflow saturates to now (immediately stale). *)
let cached_key_fresh ~expires_at ~now = expires_at > now

(* fetch_signing_keys validation: send error / non-success
   / final URL != requested (redirect dropped credentials)
   -> SigningKeysUnavailable; declared or streamed body
   > 128KiB -> InvalidResponse; JSON parse -> Invalid;
   total keys 1..=64; per key: non-empty id, public key
   base64 <= 16KiB, no duplicate id across BOTH lists;
   purpose must match its list (keys=marketplace,
   eval_keys=eval; older servers put eval keys in keys --
   those become UnsupportedKeyPurpose entries, not fetch
   failure). Unknown id at lookup -> UnknownSigningKey. *)
type signing_key_view = {
  sk_id : string;
  sk_purpose : string;
  sk_algorithm : string;
  sk_public_key_b64_len : int;
}

let validate_signing_keys ~keys ~eval_keys =
  let total = List.length keys + List.length eval_keys in
  if total = 0 || total > max_signing_keys then
    Error Fail_invalid_signing_keys_response
  else
    let seen = ref [] and bad = ref false in
    List.iter
      (fun k ->
        if k.sk_id = ""
           || k.sk_public_key_b64_len > max_public_key_base64_bytes
           || List.mem k.sk_id !seen
        then bad := true;
        seen := k.sk_id :: !seen)
      (keys @ eval_keys);
    if !bad then Error Fail_invalid_signing_keys_response else Ok ()

let signing_key_entry ~expected_purpose key =
  if key.sk_purpose = expected_purpose then Ok key
  else Error Fail_unsupported_key_purpose

(* ============================================================ *)
(* 3. manifest.rs resolve layer                                 *)
(* ============================================================ *)

let max_default_prompt_count = 3
let max_default_prompt_len = 512
let agent_plugin_manifest_relative_path = "plugin.json"

type manifest_format = Format_legacy | Format_agent_plugin

(* Raw manifest: camelCase, every field defaulted, unknown
   fields ignored (no deny_unknown_fields). name default
   "", keywords [], extensions raw JSON. Untagged unions:
   paths string|array|invalid, mcpServers string|object|
   invalid, hooks string|array|inline|inline-list|invalid,
   defaultPrompt string|list|invalid with per-entry
   string|invalid. Interface aliases websiteURL /
   privacyPolicyURL / termsOfServiceURL. *)
let interface_field_aliases =
  [ ("websiteUrl", "websiteURL");
    ("privacyPolicyUrl", "privacyPolicyURL");
    ("termsOfServiceUrl", "termsOfServiceURL") ]

let json_value_type = function
  | Json.Null -> "null"
  | Json.Bool _ -> "boolean"
  | Json.Int _ | Json.Float _ | Json.Raw_number _ -> "number"
  | Json.String _ -> "string"
  | Json.Array _ -> "array"
  | Json.Object _ -> "object"

(* resolve_raw: blank/whitespace name falls back to plugin
   root basename (raw name kept untrimmed otherwise);
   version trimmed, empty -> None; interface dropped
   entirely when no field survives resolution. *)
let resolve_manifest_name ~raw_name ~root_basename =
  let trimmed =
    let s = raw_name in
    let n = String.length s in
    let i = ref 0 and j = ref (n - 1) in
    while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                     || s.[!i] = '\r') do incr i done;
    while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n'
                       || s.[!j] = '\r') do decr j done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  if trimmed = "" then
    match root_basename with Some b -> b | None -> raw_name
  else raw_name

let resolve_manifest_version = function
  | None -> None
  | Some v ->
      let t =
        let n = String.length v in
        let i = ref 0 and j = ref (n - 1) in
        while !i < n && v.[!i] = ' ' do incr i done;
        while !j >= !i && v.[!j] = ' ' do decr j done;
        if !j < !i then "" else String.sub v !i (!j - !i + 1)
      in
      if t = "" then None else Some t

(* resolve_manifest_path warnings (field interpolated):
   empty path is silent None; must start "./", not "./"
   alone, no ".." component (Windows convention also splits
   on backslash), not rooted (leading '/' or Windows
   drive/backslash root), join must succeed and stay under
   root. Every rejection is warn + None, never an error. *)
type manifest_path_rejection =
  | Path_empty_silent
  | Path_missing_dot_slash
  | Path_dot_slash_only
  | Path_parent_component
  | Path_escapes_root
  | Path_join_failed of string

let manifest_path_warning ~field = function
  | Path_empty_silent -> None
  | Path_missing_dot_slash ->
      Some
        (Printf.sprintf
           "ignoring %s: path must start with `./` relative to plugin root"
           field)
  | Path_dot_slash_only ->
      Some (Printf.sprintf "ignoring %s: path must not be `./`" field)
  | Path_parent_component ->
      Some (Printf.sprintf "ignoring %s: path must not contain '..'" field)
  | Path_escapes_root ->
      Some
        (Printf.sprintf "ignoring %s: path must stay within the plugin root"
           field)
  | Path_join_failed err ->
      Some
        (Printf.sprintf
           "ignoring %s: path must resolve under plugin root: %s" field err)

let classify_manifest_path ~is_windows_convention path =
  if path = "" then Error Path_empty_silent
  else if String.length path < 2 || String.sub path 0 2 <> "./" then
    Error Path_missing_dot_slash
  else
    let relative = String.sub path 2 (String.length path - 2) in
    if relative = "" then Error Path_dot_slash_only
    else
      let components =
        if is_windows_convention then
          String.split_on_char '/'
            (String.map (fun c -> if c = '\\' then '/' else c) relative)
        else String.split_on_char '/' relative
      in
      if List.mem ".." components then Error Path_parent_component
      else if relative.[0] = '/'
              || (is_windows_convention
                  && (relative.[0] = '\\'
                      || (String.length relative >= 2
                          && relative.[1] = ':'
                          && ((relative.[0] >= 'a' && relative.[0] <= 'z')
                              || (relative.[0] >= 'A'
                                  && relative.[0] <= 'Z')))))
      then Error Path_escapes_root
      else Ok relative

(* Paths/hooks/mcpServers invalid-shape warnings; hooks
   Paths/InlineList empty after filtering -> None; inline
   single always Some; mcpServers object re-serialized to a
   JSON string (BTreeMap key order), failure warn + None. *)
let manifest_invalid_warnings =
  [ ("hooks",
     "ignoring hooks: expected a string, string array, object, or \
      object array; found {type}");
    ("mcpServers", "ignoring mcpServers: expected a string or object; \
                    found {type}");
    ("paths", "ignoring {field}: expected a string or string array; \
               found {type}") ]

(* Default prompts: whitespace-collapsed (split_whitespace
   join " "), empty rejected, > 512 CHARS rejected, list
   capped at 3 accepted (the 4th slot warns once and
   breaks, even if later entries are invalid); invalid
   entries warn with indexed field and are skipped without
   consuming a slot. Warning shape: ignoring {field}:
   {message} with manifest path attached. *)
let collapse_whitespace s =
  let parts =
    String.split_on_char ' ' s
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.concat_map (String.split_on_char '\r')
    |> List.filter (fun p -> p <> "")
  in
  String.concat " " parts

let char_count s =
  (* UTF-8 code points: count non-continuation bytes *)
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xc0 <> 0x80 then incr n)
    s;
  !n

let resolve_default_prompt_str prompt =
  let collapsed = collapse_whitespace prompt in
  if collapsed = "" then Error "prompt must not be empty"
  else if char_count collapsed > max_default_prompt_len then
    Error
      (Printf.sprintf "prompt must be at most %d characters"
         max_default_prompt_len)
  else Ok collapsed

type prompt_entry = Prompt_string of string | Prompt_invalid of Json.t

let resolve_default_prompts entries =
  let rec go accepted warnings = function
    | [] -> (List.rev accepted, List.rev warnings)
    | _ :: _ when List.length accepted >= max_default_prompt_count ->
        ( List.rev accepted,
          List.rev
            (Printf.sprintf "maximum of %d prompts is supported"
               max_default_prompt_count
             :: warnings) )
    | Prompt_string p :: rest -> (
        match resolve_default_prompt_str p with
        | Ok prompt -> go (prompt :: accepted) warnings rest
        | Error message -> go accepted (message :: warnings) rest)
    | Prompt_invalid value :: rest ->
        go accepted
          (Printf.sprintf "expected a string, found %s"
             (json_value_type value)
           :: warnings)
          rest
  in
  go [] [] entries

(* Onboarding skill: extensions["com.openai"].onboardingSkill
   string, "./" prefix optional (normalized to exactly one),
   then ordinary path resolution under field name
   extensions["com.openai"].onboardingSkill. *)
let onboarding_skill_field = "extensions[\"com.openai\"].onboardingSkill"

let normalize_onboarding_path path =
  let stripped =
    if String.length path >= 2 && String.sub path 0 2 = "./" then
      String.sub path 2 (String.length path - 2)
    else path
  in
  "./" ^ stripped

(* load_plugin_command_paths: no manifest -> None; manifest
   read/parse errors are io errors (InvalidData for JSON);
   commands absent -> None; present paths resolved and
   converted to host paths, any conversion error fails the
   whole call. parse dispatch: manifest at root plugin.json
   is AgentPlugin format, everything else legacy. *)
let manifest_format_of_path ~is_root_plugin_json =
  if is_root_plugin_json then Format_agent_plugin else Format_legacy

(* ============================================================ *)
(* 4. command_migration                                         *)
(* ============================================================ *)

let command_skill_prefix = "source-command"
let max_skill_name_len = 64
let plugin_commands_dir = "commands"
let max_migrated_command_skill_bytes = 4_000

type description_mode = Require_frontmatter | Use_source_name_fallback

(* slugify: ASCII alnum lowercased, every other char is a
   dash run collapsed to one, trimmed; empty -> "migrated".
   Non-ASCII chars are dash material (chars, not bytes). *)
let slugify_name value =
  let buf = Buffer.create (String.length value) in
  let last_dash = ref false in
  String.iter
    (fun c ->
      if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') then begin
        Buffer.add_char buf c;
        last_dash := false
      end
      else if c >= 'A' && c <= 'Z' then begin
        Buffer.add_char buf (Char.lowercase_ascii c);
        last_dash := false
      end
      else if not !last_dash then begin
        Buffer.add_char buf '-';
        last_dash := true
      end)
    value;
  let slug = Buffer.contents buf in
  let trim_dashes s =
    let n = String.length s in
    let i = ref 0 and j = ref (n - 1) in
    while !i < n && s.[!i] = '-' do incr i done;
    while !j >= !i && s.[!j] = '-' do decr j done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  let slug = trim_dashes slug in
  if slug = "" then "migrated" else slug

let command_skill_name source_name =
  slugify_name (command_skill_prefix ^ "-" ^ source_name)

(* Frontmatter: only "---\n" or "---\r\n" opener; closer is
   the earliest of six delimiter spellings by position
   (min end, ties by delimiter order in the list);
   no closer -> whole content is body, no description.
   Description: YAML mapping, first key whose trimmed name
   is "description", scalar string trimmed / bool / number
   stringified; null/seq/map/tagged -> None; YAML parse
   failure -> None (body still split). *)
let frontmatter_delimiters =
  [ "\r\n---\r\n"; "\r\n---\n"; "\n---\r\n"; "\n---\n"; "\r\n---";
    "\n---" ]

let find_substring haystack needle start =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub haystack i m = needle then Some i
    else go (i + 1)
  in
  go start

let frontmatter_end rest =
  let candidates =
    List.filter_map
      (fun delimiter ->
        Option.map
          (fun end_ -> (end_, end_ + String.length delimiter))
          (find_substring rest delimiter 0))
      frontmatter_delimiters
  in
  match candidates with
  | [] -> None
  | first :: rest_c ->
      Some
        (List.fold_left
           (fun best cand -> if fst cand < fst best then cand else best)
           first rest_c)

let parse_command_content content =
  let rest =
    if String.length content >= 4 && String.sub content 0 4 = "---\n" then
      Some (String.sub content 4 (String.length content - 4))
    else if String.length content >= 5
            && String.sub content 0 5 = "---\r\n"
    then Some (String.sub content 5 (String.length content - 5))
    else None
  in
  match rest with
  | None -> (None, content)
  | Some rest -> (
      match frontmatter_end rest with
      | None -> (None, content)
      | Some (end_, body_start) ->
          ( Some (String.sub rest 0 end_),
            String.sub rest body_start (String.length rest - body_start) ))

(* Unsupported template features: $ARGUMENTS, $<digit>
   anywhere, {{ together with }}, !` or ! `, or any
   whitespace token starting with @ plus non-empty rest.
   README.md stem always skipped; name over 64 chars
   skipped; description required per mode. *)
let contains_numbered_placeholder template =
  let n = String.length template in
  let found = ref false in
  for i = 0 to n - 2 do
    if template.[i] = '$' && template.[i + 1] >= '0'
       && template.[i + 1] <= '9'
    then found := true
  done;
  !found

let has_unsupported_template_features template =
  find_substring template "$ARGUMENTS" 0 <> None
  || contains_numbered_placeholder template
  || (find_substring template "{{" 0 <> None
      && find_substring template "}}" 0 <> None)
  || find_substring template "!`" 0 <> None
  || find_substring template "! `" 0 <> None
  || List.exists
       (fun token ->
         String.length token > 1 && token.[0] = '@')
       (String.split_on_char ' ' template
        |> List.concat_map (String.split_on_char '\t')
        |> List.concat_map (String.split_on_char '\n'))

let command_skill_description ~description ~source_name ~mode =
  match description with
  | Some d when collapse_whitespace d <> "" -> Some d
  | _ -> (
      match mode with
      | Require_frontmatter -> None
      | Use_source_name_fallback ->
          Some (Printf.sprintf "Migrated source command `%s`" source_name))

let command_supported ~file_stem ~source_name ~description ~body ~mode =
  if file_stem = "README" then None
  else
    match command_skill_description ~description ~source_name ~mode with
    | None -> None
    | Some _ ->
        let name = command_skill_name source_name in
        if char_count name > max_skill_name_len
           || has_unsupported_template_features body
        then None
        else Some name

(* Source discovery: a file source counts only with .md
   extension; a directory is walked recursively (dirs
   recursed, .md files collected, symlinks neither -- file_
   type follows DirEntry, not target), final list sorted.
   Source name: file stem for a file source; else relative
   path without extension, components joined "-"
   (non-UTF8 components dropped). Unique: group by skill
   name in BTreeMap order; a name with two distinct source
   files is dropped entirely (collision = skip both), same
   file twice dedups. *)
let unique_command_sources sources =
  (* sources: (name, source_file, source_name) *)
  let names =
    List.sort_uniq compare (List.map (fun (n, _, _) -> n) sources)
  in
  List.filter_map
    (fun name ->
      let files =
        List.filter (fun (n, _, _) -> n = name) sources
        |> List.sort_uniq (fun (_, a, _) (_, b, _) -> compare a b)
      in
      match files with [ single ] -> Some single | _ -> None)
    names

(* rewrite_terms: doc file name -> AGENTS.md case-insensitive
   with word boundaries, then each term variant -> Codex
   case-insensitive, then case-sensitive variants -> Codex.
   Boundary = adjacent byte not [A-Za-z0-9_]; search advances
   one byte after each candidate (overlaps reconsidered);
   replacement text is not rescanned in the same pass.
   yaml_string: double-quoted, backslash then quote escaped
   (newlines NOT escaped -- verbatim in the scalar). *)
let is_word_byte c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let replace_with_boundaries ~case_insensitive input needle replacement =
  if needle = "" then input
  else
    let haystack =
      if case_insensitive then String.lowercase_ascii input else input
    in
    let needle' =
      if case_insensitive then String.lowercase_ascii needle else needle
    in
    let n = String.length input and m = String.length needle' in
    let buf = Buffer.create n in
    let last_emitted = ref 0 and search = ref 0 in
    let rec go () =
      match find_substring haystack needle' !search with
      | None -> ()
      | Some start ->
          let end_ = start + m in
          let before_ok =
            start = 0 || not (is_word_byte input.[start - 1])
          in
          let after_ok = end_ = n || not (is_word_byte input.[end_]) in
          if before_ok && after_ok then begin
            Buffer.add_string buf
              (String.sub input !last_emitted (start - !last_emitted));
            Buffer.add_string buf replacement;
            last_emitted := end_
          end;
          search := start + 1;
          go ()
    in
    go ();
    if !last_emitted = 0 then input
    else begin
      Buffer.add_string buf
        (String.sub input !last_emitted (n - !last_emitted));
      Buffer.contents buf
    end

let yaml_string value =
  let escaped =
    String.concat "\\\\" (String.split_on_char '\\' value)
  in
  "\"" ^ String.concat "\\\"" (String.split_on_char '"' escaped) ^ "\""

(* render_command_skill exact shape; body trimmed then
   rewritten, empty body placeholder, description rewritten
   (not trimmed here), trailing newline. *)
let render_command_skill ~body ~name ~description ~source_name
    ~rewrite =
  let trimmed =
    let s = body in
    let n = String.length s in
    let i = ref 0 and j = ref (n - 1) in
    let ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
    while !i < n && ws s.[!i] do incr i done;
    while !j >= !i && ws s.[!j] do decr j done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  let body = rewrite trimmed in
  let template_body =
    if body = "" then "No command template body was found." else body
  in
  Printf.sprintf
    "---\nname: %s\ndescription: %s\n---\n\n# %s\n\nUse this skill when \
     the user asks to run the migrated source command `%s`.\n\n## \
     Command Template\n\n%s\n"
    (yaml_string name)
    (yaml_string (rewrite description))
    name source_name template_body

(* import: existing target dir skipped (never overwritten);
   rendered over the size limit skipped (plugin profile
   4000 bytes, generic unbounded); create_dir_all + write
   SKILL.md; imported names in source order. Plugin
   migration deletes the whole migrated-skills root first
   (dir remove_dir_all, file remove_file), sources from
   manifest command paths or commands/, RequireFrontmatter,
   rewrite profile is identity doc name with no variants. *)
let import_decision ~target_exists ~rendered_len ~max_bytes =
  if target_exists then `Skip_existing
  else
    match max_bytes with
    | Some limit when rendered_len > limit -> `Skip_too_large
    | _ -> `Import

(* ============================================================ *)
(* 5. remote.rs + reconcile.rs                                  *)
(* ============================================================ *)

let remote_global_marketplace_name = "openai-curated-remote"
let remote_created_by_me_marketplace_name = "created-by-me-remote"
let remote_workspace_marketplace_name = "workspace-directory"
let remote_workspace_shared_with_me_marketplace_name =
  "workspace-shared-with-me"

let remote_catalog_timeout_secs = 30
let remote_installed_fetch_timeout_secs = 60
let max_remote_installed_plugin_pages = 100
let remote_plugin_list_page_limit = 200
let oai_product_sku_header = "OAI-Product-Sku"
let codex_product_sku = "codex"

(* Installed marketplace display order is a fixed six-pair
   table (name, display name); reconcile removal scan
   walks marketplaces in this order. *)
let remote_installed_marketplace_display_order_names =
  [ remote_global_marketplace_name; remote_created_by_me_marketplace_name;
    remote_workspace_marketplace_name;
    remote_workspace_shared_with_me_marketplace_name ]

(* Reconcile budgets: parallel downloads env
   CODEX_MAX_PARALLEL_PLUGIN_DOWNLOADS parsed usize,
   default 1, clamped 1..=8; batch byte budget 16MiB.
   Selection All carries optional plugin settings (hook
   claim), RequiresExecutor includes unknown requirements. *)
let max_parallel_downloads = 8
let max_batch_bytes = 16 * 1024 * 1024
let parallel_downloads_env = "CODEX_MAX_PARALLEL_PLUGIN_DOWNLOADS"

let download_limit env_value =
  let parsed =
    match env_value with
    | Some v -> (match int_of_string_opt v with
        | Some n when n >= 0 -> n
        | _ -> 1)
    | None -> 1
  in
  max 1 (min max_parallel_downloads parsed)

(* Pending hook-trust marker name (already in
   Codex_plugin_bundle as a filename rule; the reconcile
   claim semantics): claim removes the marker file --
   success queues a hook check, NotFound is silent, other
   errors warn only; a claim never changes the receipt or
   consumes a concurrent upgrade's marker (name is keyed
   by remote id + version). pending_hook_trust_root only
   for workspace marketplace, linked entry wins over the
   symlink entry, marker must be a file. *)
type claim_outcome = Claim_queued | Claim_absent | Claim_warned

let claim_outcome_of_remove = function
  | `Removed -> Claim_queued
  | `Not_found -> Claim_absent
  | `Other_error -> Claim_warned

(* plan() decision table per row: version trimmed; hook
   check only for All(Some settings) + workspace + enabled
   + allows_plugin. Same remote id+version installed:
   no hook check or no marker -> no-op (pending removed);
   marker -> VerifyOnly. MissingReceipt at same version
   with a valid on-disk install manifest -> BackfillReceipt
   no-op. Everything else (Remote other/Symlink/Missing
   Receipt/Replaceable/Absent) -> validate bundle, hook
   plan InstallAndVerify or Skip. Local plugins must not
   share marketplace+name with a remote plugin (the
   MissingReceipt arm is the only local-looking state that
   avoids replacement). *)
type entry_state =
  | Entry_remote of { id : string; version : string option }
  | Entry_symlink
  | Entry_missing_receipt of string
  | Entry_replaceable
  | Entry_absent

type hook_trust_plan = Hook_skip | Hook_install_and_verify
                     | Hook_verify_only

type plan_decision =
  | Plan_noop
  | Plan_backfill_receipt
  | Plan_stage of hook_trust_plan

let reconcile_plan ~entry ~plugin_id ~version ~check_hooks
    ~marker_is_file ~manifest_valid =
  match entry with
  | Entry_remote { id; version = Some local }
    when id = plugin_id && Some local = version ->
      if not check_hooks then Plan_noop
      else if not marker_is_file then Plan_noop
      else Plan_stage Hook_verify_only
  | Entry_missing_receipt local
    when Some local = version && manifest_valid ->
      Plan_backfill_receipt
  | Entry_remote _ | Entry_symlink | Entry_missing_receipt _
  | Entry_replaceable | Entry_absent ->
      Plan_stage
        (if check_hooks then Hook_install_and_verify else Hook_skip)

(* stage(): download verify (signature section above)
   before staging; executor selection writes the pending
   marker into entry/ with create_new (existing marker is
   an error "failed to stage pending hook trust"); staging
   task join failure -> Invalid "plugin staging task
   failed"; Hook_skip clears hook_root on the staged
   bundle. find_removals: unlisted ids in display-order
   marketplaces whose entry state is not Absent; symlinked
   marketplace root that is not a dir skipped; NotFound
   root skipped; non-UTF8 names and invalid PluginIds
   skipped silently. commit rechecks ownership (a
   non-participating writer may have replaced entries
   during download) and does no network I/O.
   changes_if_no_writes only when no pending updates AND
   no removals. failed ids = failed union failed-backfill,
   BTreeSet order. *)
let staging_task_failed = "plugin staging task failed"
let stage_marker_error = "failed to stage pending hook trust"

let changes_if_no_writes ~pending_updates ~pending_removals =
  pending_updates = 0 && pending_removals = 0

(* ============================================================ *)
(* 6. Crate goldens precision                                   *)
(* ============================================================ *)

(* Measured at 52baeae (find codex-rs -name '*.snap'):
   1,991 total = tui 1,670 + core 264 + cli 27 + ext 14 +
   mermaid 9 + app-server 5 + exec-server-cli 1 +
   codex-mcp 1. Tools-adjacent crates exec-server,
   code-mode{,-host,-runtime}, plugin-materialization,
   core-plugins, utils/image hold ZERO snapshots -- their
   goldens are inline assertions and the two singletons:
   codex-mcp connection-manager init-error display (server
   names quoted, XX placeholder for startup_timeout_sec)
   and exec-server-cli standalone help. insta 1.46.3,
   workspace-pinned, no insta config file in tree. *)
let snap_counts_by_crate =
  [ ("tui", 1670); ("core", 264); ("cli", 27); ("ext", 14);
    ("mermaid", 9); ("app-server", 5); ("exec-server-cli", 1);
    ("codex-mcp", 1) ]

let snap_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 snap_counts_by_crate

let tools_adjacent_zero_snap_crates =
  [ "exec-server"; "code-mode"; "code-mode-host"; "code-mode-runtime";
    "code-mode-protocol"; "plugin-materialization"; "core-plugins";
    "plugin-archive-verification"; "utils/image"; "tools";
    "apply-patch" ]

(* Precision rules for the verify pass: snapshot body is
   byte-compared after the header block; the expression
   line is metadata, not compared against occx; XX-style
   placeholders in a golden are literal bytes to reproduce,
   not wildcards; a .snap.new beside a .snap is a pending
   accept, never a pass; filename crate__module__test
   segments split on double underscore only (single
   underscores stay inside segments). *)
let snap_filename_segments filename =
  let base =
    if String.length filename > 5
       && String.sub filename (String.length filename - 5) 5 = ".snap"
    then String.sub filename 0 (String.length filename - 5)
    else filename
  in
  let rec go s =
    match find_substring s "__" 0 with
    | None -> [ s ]
    | Some i ->
        String.sub s 0 i
        :: go (String.sub s (i + 2) (String.length s - i - 2))
  in
  go base

let snap_new_is_pending filename =
  String.length filename > 9
  && String.sub filename (String.length filename - 9) 9 = ".snap.new"

let _ = Goldens.insta_version
let _ = Json.Null
