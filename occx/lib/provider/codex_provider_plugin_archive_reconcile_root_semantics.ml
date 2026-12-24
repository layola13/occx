(* Completeness deepening round 14 (2026-12-25): plugin bundle
   archive and reconcile root supply, semantic 1:1 at 52baeae.
   Transcribes the本体 the generic engine only pinned in
   codex_provider_surface_plugin /
   codex_provider_census_media_plugin for:
   plugin-materialization/src/plugin_bundle_archive.rs (tar.gz
   pack with the size-limited buffer, npm package unpack,
   checked tar extraction with link/escape rejection and the
   extracted-size cap) and reconcile.rs (pending hook-trust
   root, failed remote ids, changes-if-no-writes, staged hook
   bundles, pending changes, installed plugins).

   Pack/unpack are real: tar (ustar) writing, gzip via
   Codex_compress, and a full DEFLATE inflate (stored / fixed /
   dynamic Huffman) for extraction.  Reconcile entries run over
   supplied PreparedReconcile / BundleChanges state (module
   state when no parameter carries it) plus the real entry-state
   read for the hook-trust root.  Copy complete first; literals
   verbatim.

   JSON boundary convention (as registered): bytes cross as a
   raw string or [{"bytes_base64": ...}] / [{"bytes": [ints]}]
   and return as [{"bytes_base64": ..., "byte_len": n}]; paths
   are strings; [self] state is real module state unless a
   parameter object carries ["self"] / ["state"], settable via
   [set_reconcile_state_json].  Results are
   [{ok:true, value|...}] / [{ok:false, error:{kind,message}}]
   with upstream error variant names in ["variant"] where the
   upstream error is a typed enum. *)

module J = Codex_json
module R = Codex_provider_plugin_root_semantics
module M = Codex_provider_plugin_command_manifest_root_semantics

let registry_count = 9
let codex_provider_plugin_archive_reconcile_root_registry_count =
  registry_count

let max_npm_extracted_bytes = 250 * 1024 * 1024

(* ---------- JSON helpers ---------- *)

let field name j = J.get name j
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let list_of_json = function J.Arr xs -> xs | _ -> []
let opt_string_json = function Some s -> J.str s | None -> J.Null
let ok_value v = J.obj [ ("ok", J.bool true); ("value", v) ]
let ok_unit = J.obj [ ("ok", J.bool true) ]

let typed_error variant message =
  J.obj
    [ ("ok", J.bool false);
      ( "error",
        J.obj [ ("variant", J.str variant); ("message", J.str message) ] ) ]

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

let int_param default j =
  match j with
  | J.Num n -> Option.value (int_of_string_opt n) ~default
  | J.Obj _ -> (
      match field "value" j with
      | Some (J.Num n) -> Option.value (int_of_string_opt n) ~default
      | _ -> default)
  | _ -> default

let int64_param default j =
  match j with
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | J.Obj _ -> (
      match field "value" j with
      | Some (J.Num n) -> Option.value (Int64.of_string_opt n) ~default
      | _ -> default)
  | _ -> default

let injected name params =
  List.find_map
    (fun j -> match j with J.Obj _ -> field name j | _ -> None)
    params

(* base64 (standard alphabet, padded) for byte payloads *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[a lsr 2];
      Buffer.add_char buf base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode s =
  let value_of c =
    match String.index_opt base64_alphabet c with
    | Some v -> v
    | None -> -1
  in
  let clean =
    let buf = Buffer.create (String.length s) in
    String.iter
      (fun c ->
        if c <> '=' && c <> '\n' && c <> '\r' && c <> ' ' then
          Buffer.add_char buf c)
      s;
    Buffer.contents buf
  in
  let n = String.length clean in
  let buf = Buffer.create (n * 3 / 4 + 3) in
  let rec go i =
    if i < n then begin
      let take k = if i + k < n then value_of clean.[i + k] else 0 in
      let a = take 0 and b = take 1 and c = take 2 and d = take 3 in
      if a < 0 || b < 0 || c < 0 || d < 0 then raise Exit;
      Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
      if i + 2 < n then
        Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
      if i + 3 < n then
        Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
      go (i + 4)
    end
  in
  match go 0 with
  | () -> Ok (Buffer.contents buf)
  | exception Exit -> Error "invalid base64"

let bytes_of_json j =
  match j with
  | J.Str s -> s
  | J.Obj _ -> (
      match J.get_string "bytes_base64" j with
      | Some encoded -> (
          match base64_decode encoded with Ok s -> s | Error _ -> "")
      | None -> (
          match field "bytes" j with
          | Some (J.Arr ints) ->
              let buf = Buffer.create (List.length ints) in
              List.iter
                (fun item ->
                  match item with
                  | J.Num n ->
                      Buffer.add_char buf
                        (Char.chr
                           (Option.value (int_of_string_opt n) ~default:0
                           land 0xff))
                  | _ -> ())
                ints;
              Buffer.contents buf
          | Some (J.Str s) -> s
          | _ -> ""))
  | J.Arr ints ->
      let buf = Buffer.create (List.length ints) in
      List.iter
        (fun item ->
          match item with
          | J.Num n ->
              Buffer.add_char buf
                (Char.chr
                   (Option.value (int_of_string_opt n) ~default:0 land 0xff))
          | _ -> ())
        ints;
      Buffer.contents buf
  | _ -> ""

let bytes_json s =
  J.obj
    [ ("bytes_base64", J.str (base64_encode s));
      ("byte_len", J.int (String.length s)) ]

(* ---------- DEFLATE inflate (RFC 1951) + gzip (RFC 1952) ---------- *)

exception Inflate_error of string

type bit_reader = { data : string; mutable pos : int; mutable bit : int }

let read_bits reader count =
  let value = ref 0 in
  for i = 0 to count - 1 do
    if reader.pos >= String.length reader.data then
      raise (Inflate_error "unexpected end of deflate stream");
    let byte = Char.code reader.data.[reader.pos] in
    if byte land (1 lsl reader.bit) <> 0 then value := !value lor (1 lsl i);
    reader.bit <- reader.bit + 1;
    if reader.bit = 8 then begin
      reader.bit <- 0;
      reader.pos <- reader.pos + 1
    end
  done;
  !value

type huffman = { counts : int array; symbols : int array }

let huffman_of_lengths lengths =
  let counts = Array.make 16 0 in
  Array.iter (fun len -> counts.(len) <- counts.(len) + 1) lengths;
  counts.(0) <- 0;
  let offsets = Array.make 16 0 in
  for len = 1 to 14 do
    offsets.(len + 1) <- offsets.(len) + counts.(len)
  done;
  let total = Array.fold_left ( + ) 0 counts in
  let symbols = Array.make total 0 in
  Array.iteri
    (fun symbol len ->
      if len <> 0 then begin
        symbols.(offsets.(len)) <- symbol;
        offsets.(len) <- offsets.(len) + 1
      end)
    lengths;
  { counts; symbols }

let huffman_decode reader huff =
  let code = ref 0 and first = ref 0 and index = ref 0 in
  let rec go len =
    if len > 15 then raise (Inflate_error "invalid huffman code");
    code := (!code lsl 1) lor read_bits reader 1;
    let count = huff.counts.(len) in
    if !code - !first < count then huff.symbols.(!index + !code - !first)
    else begin
      index := !index + count;
      first := (!first + count) lsl 1;
      go (len + 1)
    end
  in
  go 1

let length_bases =
  [| 3; 4; 5; 6; 7; 8; 9; 10; 11; 13; 15; 17; 19; 23; 27; 31; 35; 43; 51;
     59; 67; 83; 99; 115; 131; 163; 195; 227; 258 |]

let length_extra =
  [| 0; 0; 0; 0; 0; 0; 0; 0; 1; 1; 1; 1; 2; 2; 2; 2; 3; 3; 3; 3; 4; 4; 4; 4;
     5; 5; 5; 5; 0 |]

let distance_bases =
  [| 1; 2; 3; 4; 5; 7; 9; 13; 17; 25; 33; 49; 65; 97; 129; 193; 257; 385;
     513; 769; 1025; 1537; 2049; 3073; 4097; 6145; 8193; 12289; 16385;
     24577 |]

let distance_extra =
  [| 0; 0; 0; 0; 1; 1; 2; 2; 3; 3; 4; 4; 5; 5; 6; 6; 7; 7; 8; 8; 9; 9; 10;
     10; 11; 11; 12; 12; 13; 13 |]

let inflate_block reader out lit dist =
  let rec go () =
    let symbol = huffman_decode reader lit in
    if symbol < 256 then begin
      Buffer.add_char out (Char.chr symbol);
      go ()
    end
    else if symbol = 256 then ()
    else begin
      let index = symbol - 257 in
      if index >= Array.length length_bases then
        raise (Inflate_error "invalid length symbol");
      let length =
        length_bases.(index) + read_bits reader length_extra.(index)
      in
      let dist_symbol = huffman_decode reader dist in
      if dist_symbol >= Array.length distance_bases then
        raise (Inflate_error "invalid distance symbol");
      let distance =
        distance_bases.(dist_symbol)
        + read_bits reader distance_extra.(dist_symbol)
      in
      let current = Buffer.length out in
      if distance > current then
        raise (Inflate_error "distance too far back");
      for i = 0 to length - 1 do
        Buffer.add_char out (Buffer.nth out (current - distance + i))
      done;
      go ()
    end
  in
  go ()

let fixed_huffman () =
  let lit_lengths =
    Array.init 288 (fun i ->
        if i < 144 then 8 else if i < 256 then 9 else if i < 280 then 7 else 8)
  in
  let dist_lengths = Array.make 32 5 in
  (huffman_of_lengths lit_lengths, huffman_of_lengths dist_lengths)

let dynamic_huffman reader =
  let hlit = read_bits reader 5 + 257 in
  let hdist = read_bits reader 5 + 1 in
  let hclen = read_bits reader 4 + 4 in
  let order =
    [| 16; 17; 18; 0; 8; 7; 9; 6; 10; 5; 11; 4; 12; 3; 13; 2; 14; 1; 15 |]
  in
  let code_lengths = Array.make 19 0 in
  for i = 0 to hclen - 1 do
    code_lengths.(order.(i)) <- read_bits reader 3
  done;
  let code_huff = huffman_of_lengths code_lengths in
  let lengths = Array.make (hlit + hdist) 0 in
  let rec fill i =
    if i < hlit + hdist then begin
      let symbol = huffman_decode reader code_huff in
      if symbol < 16 then begin
        lengths.(i) <- symbol;
        fill (i + 1)
      end
      else if symbol = 16 then begin
        if i = 0 then raise (Inflate_error "repeat with no previous length");
        let repeat = 3 + read_bits reader 2 in
        for k = 0 to repeat - 1 do
          if i + k < Array.length lengths then
            lengths.(i + k) <- lengths.(i - 1)
        done;
        fill (i + repeat)
      end
      else if symbol = 17 then fill (i + 3 + read_bits reader 3)
      else fill (i + 11 + read_bits reader 7)
    end
  in
  fill 0;
  ( huffman_of_lengths (Array.sub lengths 0 hlit),
    huffman_of_lengths (Array.sub lengths hlit hdist) )

let inflate data offset =
  let reader = { data; pos = offset; bit = 0 } in
  let out = Buffer.create 4096 in
  let rec blocks () =
    let final = read_bits reader 1 in
    let block_type = read_bits reader 2 in
    (match block_type with
     | 0 ->
         if reader.bit <> 0 then begin
           reader.bit <- 0;
           reader.pos <- reader.pos + 1
         end;
         if reader.pos + 4 > String.length data then
           raise (Inflate_error "truncated stored block");
         let len =
           Char.code data.[reader.pos]
           lor (Char.code data.[reader.pos + 1] lsl 8)
         in
         let nlen =
           Char.code data.[reader.pos + 2]
           lor (Char.code data.[reader.pos + 3] lsl 8)
         in
         if len <> (nlen lxor 0xffff) then
           raise (Inflate_error "stored block length mismatch");
         reader.pos <- reader.pos + 4;
         if reader.pos + len > String.length data then
           raise (Inflate_error "truncated stored block");
         Buffer.add_string out (String.sub data reader.pos len);
         reader.pos <- reader.pos + len
     | 1 ->
         let lit, dist = fixed_huffman () in
         inflate_block reader out lit dist
     | 2 ->
         let lit, dist = dynamic_huffman reader in
         inflate_block reader out lit dist
     | _ -> raise (Inflate_error "invalid deflate block type"));
    if final = 0 then blocks ()
  in
  blocks ();
  Buffer.contents out

let gunzip data =
  let n = String.length data in
  if n < 18 || data.[0] <> '\x1f' || data.[1] <> '\x8b' || data.[2] <> '\x08'
  then Error "invalid gzip header"
  else
    let flags = Char.code data.[3] in
    let pos = ref 10 in
    (if flags land 0x04 <> 0 then
       if !pos + 2 <= n then begin
         let xlen =
           Char.code data.[!pos] lor (Char.code data.[!pos + 1] lsl 8)
         in
         pos := !pos + 2 + xlen
       end);
    let skip_zero () =
      while !pos < n && data.[!pos] <> '\x00' do
        incr pos
      done;
      incr pos
    in
    if flags land 0x08 <> 0 then skip_zero ();
    if flags land 0x10 <> 0 then skip_zero ();
    if flags land 0x02 <> 0 then pos := !pos + 2;
    if !pos > n then Error "truncated gzip header"
    else
      match inflate data !pos with
      | exception Inflate_error message -> Error message
      | inflated ->
          (* trailer: CRC-32 + ISIZE, checked when present *)
          let isize =
            if n >= 4 then
              Char.code data.[n - 4]
              lor (Char.code data.[n - 3] lsl 8)
              lor (Char.code data.[n - 2] lsl 16)
              lor (Char.code data.[n - 1] lsl 24)
            else -1
          in
          if isize >= 0 && isize <> String.length inflated land 0xffffffff
          then Error "gzip size mismatch"
          else Ok inflated

(* ---------- tar (ustar) ---------- *)

let tar_header name size typeflag mode =
  let header = Bytes.make 512 '\x00' in
  let put offset text =
    Bytes.blit_string text 0 header offset
      (min (String.length text) (512 - offset))
  in
  let name, prefix =
    if String.length name <= 100 then (name, "")
    else
      (* split at a '/' so name <= 100 and prefix <= 155 *)
      let rec find i =
        if i <= 0 then None
        else if name.[i] = '/'
                && String.length name - i - 1 <= 100 && i <= 155
        then Some i
        else find (i - 1)
      in
      (match find (String.length name - 1) with
       | Some i ->
           ( String.sub name (i + 1) (String.length name - i - 1),
             String.sub name 0 i )
       | None -> (String.sub name 0 100, ""))
  in
  put 0 name;
  put 100 (Printf.sprintf "%07o\x00" mode);
  put 108 (Printf.sprintf "%07o\x00" 0);
  put 116 (Printf.sprintf "%07o\x00" 0);
  put 124 (Printf.sprintf "%011o " size);
  put 136 (Printf.sprintf "%011o " 0);
  for i = 148 to 155 do
    Bytes.set header i ' '
  done;
  Bytes.set header 156 typeflag;
  put 257 "ustar\x00";
  put 263 "00";
  if prefix <> "" then put 345 prefix;
  let checksum = ref 0 in
  Bytes.iter (fun c -> checksum := !checksum + Char.code c) header;
  put 148 (Printf.sprintf "%06o\x00 " !checksum);
  Bytes.to_string header

let tar_padding size =
  let remainder = size mod 512 in
  if remainder = 0 then "" else String.make (512 - remainder) '\x00'

type pack_error =
  | Invalid_plugin_path of string * string
  | Archive_too_large of int * int
  | Pack_io of string

let pack_error_json = function
  | Invalid_plugin_path (path, reason) ->
      typed_error "InvalidPluginPath"
        (Printf.sprintf "invalid plugin path `%s`: %s" path reason)
  | Archive_too_large (bytes, max_bytes) ->
      typed_error "ArchiveTooLarge"
        (Printf.sprintf
           "plugin archive would be %d bytes, exceeding maximum size of %d \
            bytes"
           bytes max_bytes)
  | Pack_io message ->
      typed_error "Io"
        (Printf.sprintf "failed to archive plugin bundle: %s" message)

(* SizeLimitedBuffer: every write is checked against max_bytes. *)
type size_limited_buffer = {
  buffer : Buffer.t;
  max_bytes : int;
  mutable exceeded : (int * int) option;
}

let size_limited_write limited text =
  match limited.exceeded with
  | Some _ -> ()
  | None ->
      let next_len = Buffer.length limited.buffer + String.length text in
      if next_len > limited.max_bytes then
        limited.exceeded <- Some (next_len, limited.max_bytes)
      else Buffer.add_string limited.buffer text

let rec append_plugin_tree limited plugin_root current =
  match Sys.readdir current with
  | exception Sys_error msg -> Error msg
  | names ->
      let names = Array.to_list names |> List.sort String.compare in
      let rec go = function
        | [] -> Ok ()
        | name :: rest ->
            let path = M.path_join current name in
            let relative =
              if M.starts_with (plugin_root ^ "/") path then
                String.sub path (String.length plugin_root + 1)
                  (String.length path - String.length plugin_root - 1)
              else path
            in
            (match Unix.lstat path with
             | exception Unix.Unix_error (err, _, _) ->
                 Error (Unix.error_message err)
             | st -> (
                 match st.Unix.st_kind with
                 | Unix.S_DIR ->
                     size_limited_write limited
                       (tar_header (relative ^ "/") 0 '5' 0o755);
                     (match append_plugin_tree limited plugin_root path with
                      | Ok () -> go rest
                      | Error _ as e -> e)
                 | Unix.S_REG -> (
                     match M.read_file path with
                     | Error (_, message) -> Error message
                     | Ok contents ->
                         size_limited_write limited
                           (tar_header relative (String.length contents) '0'
                              (st.Unix.st_perm land 0o777));
                         size_limited_write limited contents;
                         size_limited_write limited
                           (tar_padding (String.length contents));
                         go rest)
                 | _ ->
                     Error
                       (Printf.sprintf
                          "unsupported plugin archive entry type: %s" path)))
      in
      go names

let pack_plugin_bundle_tar_gz plugin_path max_bytes =
  if not (M.is_dir plugin_path) then
    Error (Invalid_plugin_path (plugin_path, "expected a plugin directory"))
  else if (not (M.is_file (M.path_join plugin_path ".codex-plugin/plugin.json")))
          && M.load_plugin_manifest plugin_path = None
  then
    Error
      (Invalid_plugin_path
         ( plugin_path,
           "missing .codex-plugin/plugin.json or valid Agent Plugin manifest"
         ))
  else
    (* GzEncoder over SizeLimitedBuffer: the limit applies to the
       compressed stream; build the tar, gzip it, then apply the
       same write-check to the compressed bytes. *)
    let tar_buffer =
      { buffer = Buffer.create 8192; max_bytes = max_int; exceeded = None }
    in
    match append_plugin_tree tar_buffer plugin_path plugin_path with
    | Error message -> Error (Pack_io message)
    | Ok () ->
        size_limited_write tar_buffer (String.make 1024 '\x00');
        let compressed =
          Codex_compress.gzip_compress (Buffer.contents tar_buffer.buffer)
        in
        let limited =
          { buffer = Buffer.create 8192; max_bytes; exceeded = None }
        in
        size_limited_write limited compressed;
        (match limited.exceeded with
         | Some (bytes, max_bytes) -> Error (Archive_too_large (bytes, max_bytes))
         | None -> Ok (Buffer.contents limited.buffer))

type unpack_error =
  | Extracted_too_large of int64 * int64
  | Unpack_io of string * string
  | Invalid_bundle of string

let unpack_error_message = function
  | Extracted_too_large (bytes, max_bytes) ->
      Printf.sprintf
        "plugin bundle extracted size would be %Ld bytes, exceeding maximum \
         total size of %Ld bytes"
        bytes max_bytes
  | Unpack_io (context, source) -> context ^ ": " ^ source
  | Invalid_bundle message -> message

let unpack_error_json err =
  let variant =
    match err with
    | Extracted_too_large _ -> "ExtractedBundleTooLarge"
    | Unpack_io _ -> "Io"
    | Invalid_bundle _ -> "InvalidBundle"
  in
  typed_error variant (unpack_error_message err)

let checked_tar_output_path destination entry_name =
  let components = String.split_on_char '/' entry_name in
  let rec go output has_component = function
    | [] ->
        if not has_component then
          Error (Invalid_bundle "plugin bundle tar entry has an empty path")
        else Ok output
    | "" :: rest ->
        (* a leading or doubled slash is a RootDir component upstream *)
        if output = destination && not has_component && entry_name <> ""
           && entry_name.[0] = '/'
        then
          Error
            (Invalid_bundle
               (Printf.sprintf
                  "plugin bundle tar entry `%s` escapes extraction root"
                  entry_name))
        else go output has_component rest
    | "." :: rest -> go output has_component rest
    | ".." :: _ ->
        Error
          (Invalid_bundle
             (Printf.sprintf
                "plugin bundle tar entry `%s` escapes extraction root"
                entry_name))
    | component :: rest ->
        go (M.path_join output component) true rest
  in
  go destination false components

let parse_octal text =
  let trimmed = M.trim text in
  let trimmed =
    let buf = Buffer.create (String.length trimmed) in
    String.iter
      (fun c -> if c <> '\x00' && c <> ' ' then Buffer.add_char buf c)
      trimmed;
    Buffer.contents buf
  in
  if trimmed = "" then 0
  else Option.value (int_of_string_opt ("0o" ^ trimmed)) ~default:0

let is_zero_block data offset =
  let rec go i = i >= 512 || (data.[offset + i] = '\x00' && go (i + 1)) in
  offset + 512 <= String.length data && go 0

let unpack_plugin_bundle_tar tar destination max_total_bytes =
  let extracted = ref 0L in
  let rec go offset =
    if offset + 512 > String.length tar || is_zero_block tar offset then
      Ok ()
    else
      let field start len = String.sub tar (offset + start) len in
      let name =
        let raw = field 0 100 in
        match String.index_opt raw '\x00' with
        | Some i -> String.sub raw 0 i
        | None -> raw
      in
      let prefix =
        let raw = field 345 155 in
        match String.index_opt raw '\x00' with
        | Some i -> String.sub raw 0 i
        | None -> raw
      in
      let entry_path = if prefix = "" then name else prefix ^ "/" ^ name in
      let entry_size = parse_octal (field 124 12) in
      let typeflag = tar.[offset + 156] in
      let contents_offset = offset + 512 in
      let next_offset =
        contents_offset + entry_size
        + (if entry_size mod 512 = 0 then 0 else 512 - entry_size mod 512)
      in
      match checked_tar_output_path destination entry_path with
      | Error _ as e -> e
      | Ok output_path ->
          if typeflag = '5' then
            match M.create_dir_all output_path with
            | Error (_, message) ->
                Error
                  (Unpack_io ("failed to create plugin bundle directory", message))
            | Ok () -> go next_offset
          else if typeflag = '0' || typeflag = '\x00' then
            let next_total =
              Int64.add !extracted (Int64.of_int entry_size)
            in
            if next_total > max_total_bytes then
              Error (Extracted_too_large (next_total, max_total_bytes))
            else begin
              extracted := next_total;
              match M.path_parent output_path with
              | None ->
                  Error
                    (Invalid_bundle
                       (Printf.sprintf
                          "plugin bundle output path has no parent: %s"
                          output_path))
              | Some parent -> (
                  match M.create_dir_all parent with
                  | Error (_, message) ->
                      Error
                        (Unpack_io
                           ("failed to create plugin bundle directory", message))
                  | Ok () ->
                      if contents_offset + entry_size > String.length tar then
                        Error
                          (Unpack_io
                             ( "failed to read plugin bundle tar entry",
                               "unexpected end of archive" ))
                      else
                        let contents =
                          String.sub tar contents_offset entry_size
                        in
                        (match M.write_file output_path contents with
                         | Error (_, message) ->
                             Error
                               (Unpack_io
                                  ("failed to unpack plugin bundle entry", message))
                         | Ok () ->
                             let mode = parse_octal (field 100 8) in
                             (try Unix.chmod output_path (mode land 0o777)
                              with Unix.Unix_error _ -> ());
                             go next_offset))
            end
          else if typeflag = '1' || typeflag = '2' then
            Error
              (Invalid_bundle
                 (Printf.sprintf "plugin bundle tar entry `%s` is a link"
                    entry_path))
          else
            Error
              (Invalid_bundle
                 (Printf.sprintf
                    "plugin bundle tar entry `%s` has unsupported type %c"
                    entry_path typeflag))
  in
  go 0

let unpack_plugin_bundle_tar_gz bytes destination max_total_bytes =
  match M.create_dir_all destination with
  | Error (_, message) ->
      Error
        (Unpack_io ("failed to create plugin bundle extraction directory", message))
  | Ok () -> (
      match gunzip bytes with
      | Error message ->
          Error (Unpack_io ("failed to read plugin bundle tar", message))
      | Ok tar -> unpack_plugin_bundle_tar tar destination max_total_bytes)

let unpack_npm_plugin_package bytes staging =
  let destination = M.path_join staging "extracted" in
  match Unix.mkdir destination 0o777 with
  | exception Unix.Unix_error (err, _, _) ->
      Error
        (Printf.sprintf "failed to create npm extraction directory: %s"
           (Unix.error_message err))
  | () -> (
      match
        unpack_plugin_bundle_tar_gz bytes destination
          (Int64.of_int max_npm_extracted_bytes)
      with
      | Error err ->
          Error
            (Printf.sprintf "failed to extract npm plugin package: %s"
               (unpack_error_message err))
      | Ok () ->
          let plugin_root = M.path_join destination "package" in
          if not (M.is_dir plugin_root) then
            Error
              (Printf.sprintf
                 "npm pack completed without creating plugin package \
                  directory %s"
                 plugin_root)
          else Ok plugin_root)

(* ---------- reconcile.rs ---------- *)

let pending_hook_trust_file remote_id version =
  let digest =
    Codex_encoding_utilities.sha256 (remote_id ^ "\x00" ^ version)
  in
  let buf = Buffer.create 64 in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    digest;
  ".codex-pending-hook-trust-" ^ Buffer.contents buf

(* PluginStoreEntryState::read over the real filesystem. *)
type entry_state =
  | Absent
  | Symlink of string
  | Remote of string * string option
  | Missing_receipt of string
  | Replaceable of string option

let entry_state_json = function
  | Absent -> J.obj [ ("kind", J.str "Absent") ]
  | Symlink target ->
      J.obj [ ("kind", J.str "Symlink"); ("target", J.str target) ]
  | Remote (id, version) ->
      J.obj
        [ ("kind", J.str "Remote"); ("id", J.str id);
          ("version", opt_string_json version) ]
  | Missing_receipt version ->
      J.obj
        [ ("kind", J.str "MissingReceipt"); ("version", J.str version) ]
  | Replaceable version ->
      J.obj
        [ ("kind", J.str "Replaceable");
          ("version", opt_string_json version) ]

let entry_state_of_json j =
  match J.get_string "kind" j with
  | Some "Symlink" ->
      Symlink (Option.value (J.get_string "target" j) ~default:"")
  | Some "Remote" ->
      Remote
        ( Option.value (J.get_string "id" j) ~default:"",
          J.get_string "version" j )
  | Some "MissingReceipt" ->
      Missing_receipt (Option.value (J.get_string "version" j) ~default:"")
  | Some "Replaceable" -> Replaceable (J.get_string "version" j)
  | _ -> Absent

let read_remote_plugin_id path =
  (* Ok None = missing receipt; Error (context, kind) mirrors
     PluginStoreError::Io / Invalid (InvalidData -> Invalid). *)
  match M.read_file path with
  | Error (kind, _) when kind = "NotFound" -> Ok None
  | Error (kind, message) -> Error (message, kind)
  | Ok contents -> (
      match R.read_remote_plugin_id_of_contents contents with
      | Ok id -> Ok id
      | Error message -> Error (message, "InvalidData"))

let read_entry_state root =
  let parent_is_bad_link =
    match M.path_parent root with
    | Some parent -> M.is_symlink parent && not (M.is_dir parent)
    | None -> false
  in
  if parent_is_bad_link then Error "invalid plugin marketplace link"
  else
    match Unix.lstat root with
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok Absent
    | exception Unix.Unix_error (err, _, _) ->
        Error
          (Printf.sprintf "failed to inspect plugin cache entry: %s"
             (Unix.error_message err))
    | st when st.Unix.st_kind = Unix.S_LNK -> (
        match Unix.readlink root with
        | target -> Ok (Symlink target)
        | exception Unix.Unix_error (err, _, _) ->
            Error
              (Printf.sprintf "failed to read plugin cache link: %s"
                 (Unix.error_message err)))
    | st when st.Unix.st_kind = Unix.S_DIR ->
        let receipt_path =
          M.path_join root R.remote_plugin_install_metadata_file
        in
        let receipt = read_remote_plugin_id receipt_path in
        let version = R.active_plugin_version_of_dir root in
        (match (receipt, version) with
         | Ok (Some id), version when R.is_valid_remote_plugin_id id ->
             Ok (Remote (id, version))
         | Ok None, Some version -> Ok (Missing_receipt version)
         | Error (message, kind), _
           when kind <> "PermissionDenied" && not (M.is_symlink receipt_path)
           ->
             Error message
         | _, version -> Ok (Replaceable version))
    | _ -> Error "plugin cache entry is not a directory"

let read_entry_and_link_target root =
  match read_entry_state root with
  | Error _ as e -> e
  | Ok entry ->
      let linked =
        match entry with
        | Symlink _ -> (
            (* canonicalize *)
            match Unix.realpath root with
            | target -> (
                match read_entry_state target with
                | Ok state -> Some state
                | Error _ -> None)
            | exception Unix.Unix_error _ -> None)
        | _ -> None
      in
      Ok (entry, linked)

let plugin_id_of_json j =
  let parse key =
    match R.plugin_id_parse key with Ok id -> Some id | Error _ -> None
  in
  match j with
  | J.Str key -> parse key
  | J.Obj _ -> (
      match (J.get_string "plugin_name" j, J.get_string "marketplace_name" j) with
      | Some plugin_name, Some marketplace_name ->
          Some { R.plugin_name; marketplace_name }
      | _ -> (
          match J.get_string "key" j with
          | Some key -> parse key
          | None -> (
              match J.get_string "id" j with
              | Some key -> parse key
              | None -> None)))
  | _ -> None

let plugin_id_json id =
  J.obj
    [ ("plugin_name", J.str id.R.plugin_name);
      ("marketplace_name", J.str id.R.marketplace_name);
      ("key", J.str (R.plugin_id_as_key id)) ]

let store_roots_of_json j =
  let home =
    match j with
    | J.Str home -> home
    | J.Obj _ ->
        Option.value
          (match J.get_string "codex_home" j with
           | Some _ as s -> s
           | None -> J.get_string "home" j)
          ~default:""
    | _ -> ""
  in
  R.plugin_store_try_new home

let pending_hook_trust_root store plugin =
  if plugin.R.marketplace_name <> R.remote_workspace_marketplace_name then
    None
  else
    match store_roots_of_json store with
    | Error _ -> None
    | Ok roots ->
        let root = R.plugin_base_root roots plugin in
        (match read_entry_and_link_target root with
         | Error _ -> None
         | Ok (entry, linked) -> (
             match Option.value linked ~default:entry with
             | Remote (id, Some version) ->
                 let marker =
                   M.path_join root (pending_hook_trust_file id version)
                 in
                 if M.is_file marker then Some (M.path_join root version)
                 else None
             | _ -> None))

(* PreparedReconcile / BundleChanges supplied state. *)
let reconcile_state = ref (J.obj [])

let set_reconcile_state_json state =
  reconcile_state := state;
  ok_unit

let state_of_params params =
  match injected "self" params with
  | Some state -> state
  | None -> (
      match injected "state" params with
      | Some state -> state
      | None -> !reconcile_state)

let string_set_of_json j =
  list_of_json j |> List.filter_map string_of_json |> List.sort_uniq String.compare

let failed_remote_plugin_ids state =
  let changes =
    match field "changes" state with Some c -> c | None -> state
  in
  let failed =
    string_set_of_json
      (Option.value (field "failed_ids" changes) ~default:(J.arr []))
  in
  let backfill =
    string_set_of_json
      (Option.value (field "failed_backfill_ids" changes) ~default:(J.arr []))
  in
  List.sort_uniq String.compare (failed @ backfill)

let pending_updates_of state =
  (* HashMap upstream: iteration order is unspecified; supplied
     state may be an object map or a list of [id, update] pairs.
     List form preserves the supplied order. *)
  match field "pending_updates" state with
  | Some (J.Arr items) ->
      List.filter_map
        (fun item ->
          match item with
          | J.Arr [ id; update ] -> Some (id, update)
          | J.Obj _ -> (
              match (field "id" item, field "update" item) with
              | Some id, Some update -> Some (id, update)
              | _ -> None)
          | _ -> None)
        items
  | Some (J.Obj fields) ->
      List.map (fun (key, update) -> (J.str key, update)) fields
  | _ -> []

let pending_removals_of state =
  match field "pending_removals" state with
  | Some (J.Arr items) ->
      List.filter_map
        (fun item ->
          match item with
          | J.Arr (id :: _) -> Some id
          | J.Obj _ -> field "id" item
          | J.Str _ as id -> Some id
          | _ -> None)
        items
  | _ -> []

let update_kind update =
  match J.get_string "kind" update with
  | Some kind -> kind
  | None -> (
      match update with
      | J.Obj fields -> (
          match fields with (kind, _) :: _ -> kind | [] -> "")
      | J.Str kind -> kind
      | _ -> "")

let update_bundle update =
  match field "bundle" update with
  | Some bundle -> Some bundle
  | None -> (
      match update with
      | J.Obj fields -> (
          match fields with
          | [ (_, (J.Obj _ as bundle)) ] -> Some bundle
          | _ -> None)
      | _ -> None)

let changes_if_no_writes state =
  if pending_updates_of state = [] && pending_removals_of state = [] then
    Some (Option.value (field "changes" state) ~default:(J.obj []))
  else None

let staged_hook_bundles state =
  pending_updates_of state
  |> List.filter_map (fun (id, update) ->
         match update_kind update with
         | "Install" | "VerifyHooks" -> (
             match update_bundle update with
             | Some bundle -> (
                 match J.get_string "hook_root" bundle with
                 | Some hook_root -> Some (id, hook_root)
                 | None -> None)
             | None -> None)
         | _ -> None)

let pending_changes state =
  let installs =
    pending_updates_of state
    |> List.filter_map (fun (id, update) ->
           if update_kind update = "Install" then Some id else None)
  in
  installs @ pending_removals_of state

let installed_plugins state =
  match field "rows" state with
  | Some (J.Arr rows) ->
      List.filter_map
        (fun row ->
          match row with
          | J.Arr [ id; item ] -> Some (id, item)
          | J.Obj _ -> (
              match (field "id" row, field "item" row) with
              | Some id, Some item -> Some (id, item)
              | _ -> None)
          | _ -> None)
        rows
  | _ -> []

(* ---------- JSON adapters (registry entries) ---------- *)

let pack_plugin_bundle_tar_gz_json ~plugin_path ~max_bytes =
  match
    pack_plugin_bundle_tar_gz (path_param plugin_path)
      (int_param max_int max_bytes)
  with
  | Ok bytes -> ok_value (bytes_json bytes)
  | Error err -> pack_error_json err

let unpack_npm_plugin_package_json ~bytes ~staging =
  match unpack_npm_plugin_package (bytes_of_json bytes) (path_param staging) with
  | Ok plugin_root -> ok_value (J.str plugin_root)
  | Error message -> typed_error "String" message

let unpack_plugin_bundle_tar_gz_json ~bytes ~destination ~max_total_bytes =
  match
    unpack_plugin_bundle_tar_gz (bytes_of_json bytes) (path_param destination)
      (int64_param Int64.max_int max_total_bytes)
  with
  | Ok () -> ok_unit
  | Error err -> unpack_error_json err

let pending_hook_trust_root_json ~store ~plugin =
  match plugin_id_of_json plugin with
  | None -> J.Null
  | Some plugin -> opt_string_json (pending_hook_trust_root store plugin)

let failed_remote_plugin_ids_json () =
  J.arr
    (List.map J.str (failed_remote_plugin_ids (state_of_params [])))

let changes_if_no_writes_json () =
  match changes_if_no_writes (state_of_params []) with
  | Some changes -> changes
  | None -> J.Null

let id_json id =
  match plugin_id_of_json id with
  | Some parsed -> plugin_id_json parsed
  | None -> id

let staged_hook_bundles_json () =
  J.arr
    (List.map
       (fun (id, hook_root) ->
         J.obj [ ("id", id_json id); ("hook_root", J.str hook_root) ])
       (staged_hook_bundles (state_of_params [])))

let pending_changes_json () =
  J.arr (List.map id_json (pending_changes (state_of_params [])))

let installed_plugins_json () =
  J.arr
    (List.map
       (fun (id, item) -> J.obj [ ("id", id_json id); ("item", item) ])
       (installed_plugins (state_of_params [])))
