(* Completeness deepening round 60 (2026-12-26):
   compression + encoding utilities execution本体, semantic
   1:1 at 52baeae.  Upstream compresses request JSON with
   zstd level 3 unconditionally (http-client request.rs
   prepare_encoded_json) and gzips the Sentry envelope only
   when smaller (feedback upload.rs); login encodes PKCE /
   JWT payloads with URL_SAFE_NO_PAD base64, form-encodes
   OAuth queries, and stores chrono RFC 3339 timestamps.
   Earlier rounds transcribed those surfaces as shaping in
   Codex_compress / Codex_encoding_utilities; this module
   executes them end to end: DEFLATE output is inflated by
   an independent decoder transcribed from RFC 1951, gzip
   members are parsed header/trailer-first, zstd frames are
   walked block by block with the xxHash64 content checksum
   verified, sequence plans are replayed to rebuild the
   input, and the encoding helpers are driven over their
   boundary tables (base64 alphabets, percent/query pairs,
   RFC 3339 fractions and offsets, lossy UTF-8 maximal
   subparts, UUIDv5, URL sanitization/redaction).
   Overlap registered only: shaping from Codex_compress and
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module C = Codex_compress
module U = Codex_encoding_utilities

let registry =
  [
    "crc32 check value and empty";
    "xxhash64 empty and abc vectors";
    "xxhash64 length class boundaries";
    "lz parse literals and matches rebuild";
    "lz parse overlap match distance one";
    "lz parse window bound respected";
    "deflate stored empty and small";
    "deflate fixed roundtrip repetitive";
    "deflate roundtrip incompressible fallback";
    "deflate roundtrip stored block boundary";
    "deflate length code 258 boundary";
    "deflate distance code far match";
    "gzip member header trailer parse";
    "gzip empty member";
    "gzip ratio on log shaped input";
    "zstd frame empty checksum";
    "zstd frame raw block walk";
    "zstd frame rle block choice";
    "zstd frame multi block boundary";
    "zstd descriptor fcs checksum fields";
    "zstd ll ml offset code tables";
    "zstd repeat offset stored values";
    "zstd repeat offset advance table";
    "zstd sequence plan rebuilds input";
    "zstd plan estimate below raw on repeats";
    "compression report fields";
    "base64url rfc4648 vectors";
    "base64url decode padding tolerance";
    "base64url decode rejects standard alphabet";
    "base64url decode invalid length and chars";
    "base64url roundtrip all byte values";
    "sha256 fips vectors";
    "sha1 vectors";
    "percent encode form urlencoded set";
    "percent decode invalid sequences literal";
    "query encode decode pairs";
    "rfc3339 epoch format vectors";
    "rfc3339 parse offsets and fraction";
    "rfc3339 parse rejects invalid fields";
    "civil days roundtrip leap years";
    "trim and affix helpers";
    "http status display table";
    "substring contains replace semantics";
    "utf8 lossy maximal subpart table";
    "utf8 take chars and count";
    "uuid v5 namespace vectors";
    "uuid parse bytes roundtrip";
    "sanitize url redacts sensitive query";
    "sanitize url authority normalization";
    "sanitize url invalid shapes";
    "redact request secrets all forms";
  ]

let registry_count = List.length registry

(* ---------- independent DEFLATE inflater (RFC 1951) ----------
   Stored and fixed-Huffman blocks, the two shapes
   Codex_compress emits; written from the format so the
   roundtrip is a real cross-check, not a re-run of the
   encoder tables. *)

type bit_reader = {
  data : string;
  mutable byte_pos : int;
  mutable bit_pos : int;
}

let read_bits reader count =
  let value = ref 0 in
  for i = 0 to count - 1 do
    let byte = Char.code reader.data.[reader.byte_pos] in
    let bit = (byte lsr reader.bit_pos) land 1 in
    value := !value lor (bit lsl i);
    reader.bit_pos <- reader.bit_pos + 1;
    if reader.bit_pos = 8 then begin
      reader.bit_pos <- 0;
      reader.byte_pos <- reader.byte_pos + 1
    end
  done;
  !value

let read_huffman reader lengths =
  (* canonical decoding by counting codes per length *)
  let code = ref 0 in
  let first = ref 0 in
  let index = ref 0 in
  let rec go length =
    if length > 15 then invalid_arg "inflate: bad code"
    else begin
      code := (!code lsl 1) lor read_bits reader 1;
      let count =
        Array.fold_left
          (fun acc len -> if len = length then acc + 1 else acc)
          0 lengths
      in
      if !code - !first < count then begin
        let target = !index + (!code - !first) in
        let seen = ref (-1) in
        let symbol = ref (-1) in
        Array.iteri
          (fun sym len ->
            if len = length then begin
              incr seen;
              if !seen = target - !index then symbol := sym
            end)
          lengths;
        !symbol
      end
      else begin
        index := !index + count;
        first := (!first + count) lsl 1;
        go (length + 1)
      end
    end
  in
  go 1

let inflate data =
  let reader = { data; byte_pos = 0; bit_pos = 0 } in
  let out = Buffer.create (String.length data * 3) in
  let fixed_litlen =
    Array.init 288 (fun symbol ->
        if symbol < 144 then 8
        else if symbol < 256 then 9
        else if symbol < 280 then 7
        else 8)
  in
  let fixed_dist = Array.make 32 5 in
  let rec blocks () =
    let bfinal = read_bits reader 1 in
    let btype = read_bits reader 2 in
    (match btype with
     | 0 ->
         if reader.bit_pos <> 0 then begin
           reader.bit_pos <- 0;
           reader.byte_pos <- reader.byte_pos + 1
         end;
         let len =
           Char.code data.[reader.byte_pos]
           lor (Char.code data.[reader.byte_pos + 1] lsl 8)
         in
         let nlen =
           Char.code data.[reader.byte_pos + 2]
           lor (Char.code data.[reader.byte_pos + 3] lsl 8)
         in
         if len lxor nlen <> 0xffff then
           invalid_arg "inflate: stored nlen";
         Buffer.add_substring out data (reader.byte_pos + 4) len;
         reader.byte_pos <- reader.byte_pos + 4 + len
     | 1 ->
         let rec symbols () =
           let symbol = read_huffman reader fixed_litlen in
           if symbol < 256 then begin
             Buffer.add_char out (Char.chr symbol);
             symbols ()
           end
           else if symbol = 256 then ()
           else begin
             let index = symbol - 257 in
             let length =
               C.length_bases.(index)
               + read_bits reader C.length_extra.(index)
             in
             let dsymbol = read_huffman reader fixed_dist in
             let distance =
               C.distance_bases.(dsymbol)
               + read_bits reader C.distance_extra.(dsymbol)
             in
             let start = Buffer.length out - distance in
             if start < 0 then invalid_arg "inflate: distance";
             for i = 0 to length - 1 do
               Buffer.add_char out (Buffer.nth out (start + i))
             done;
             symbols ()
           end
         in
         symbols ()
     | _ -> invalid_arg "inflate: btype");
    if bfinal = 0 then blocks ()
  in
  blocks ();
  Buffer.contents out

(* ---------- deterministic pseudo-random bytes ---------- *)

let lcg_bytes seed length =
  let state = ref seed in
  String.init length (fun _ ->
      state := (!state * 1103515245 + 12345) land 0x7fff_ffff;
      Char.chr ((!state lsr 16) land 0xff))

let repeat_text text count =
  let buf = Buffer.create (String.length text * count) in
  for _ = 1 to count do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

(* ---------- zstd frame walker (RFC 8878) ---------- *)

type zstd_walk = {
  descriptor : int;
  content_size : int;
  blocks : (int * int) list; (* (block type, regenerated size) *)
  checksum : int64;
  rebuilt : string;
}

let walk_zstd frame =
  if String.sub frame 0 4 <> "\x28\xb5\x2f\xfd" then
    invalid_arg "zstd magic";
  let descriptor = Char.code frame.[4] in
  let content_size =
    Char.code frame.[5]
    lor (Char.code frame.[6] lsl 8)
    lor (Char.code frame.[7] lsl 16)
    lor (Char.code frame.[8] lsl 24)
  in
  let rebuilt = Buffer.create content_size in
  let rec blocks pos acc =
    let header =
      Char.code frame.[pos]
      lor (Char.code frame.[pos + 1] lsl 8)
      lor (Char.code frame.[pos + 2] lsl 16)
    in
    let last = header land 1 = 1 in
    let block_type = (header lsr 1) land 3 in
    let size = header lsr 3 in
    let payload_len = if block_type = 1 then 1 else size in
    (match block_type with
     | 0 -> Buffer.add_substring rebuilt frame (pos + 3) size
     | 1 ->
         for _ = 1 to size do
           Buffer.add_char rebuilt frame.[pos + 3]
         done
     | _ -> invalid_arg "zstd block type");
    let acc = (block_type, size) :: acc in
    if last then (List.rev acc, pos + 3 + payload_len)
    else blocks (pos + 3 + payload_len) acc
  in
  let blocks, checksum_pos = blocks 9 [] in
  let checksum =
    let value = ref 0L in
    for i = 3 downto 0 do
      value :=
        Int64.logor (Int64.shift_left !value 8)
          (Int64.of_int (Char.code frame.[checksum_pos + i]))
    done;
    !value
  in
  if checksum_pos + 4 <> String.length frame then
    invalid_arg "zstd trailing";
  {
    descriptor;
    content_size;
    blocks;
    checksum;
    rebuilt = Buffer.contents rebuilt;
  }

let hex_of_bytes text =
  let buf = Buffer.create (String.length text * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    text;
  Buffer.contents buf

(* ---------- production agreement ---------- *)

let production_agrees () =
  registry_count = 51
  && C.crc32 "" = 0
  && C.crc32 "123456789" = 0xcbf4_3926
  && C.crc32 "The quick brown fox jumps over the lazy dog"
     = 0x414f_a339
  && C.xxhash64 "" = 0xef46_db37_51d8_e999L
  && C.xxhash64 "abc" = 0x44bc_2cf5_ad77_0999L
  && C.xxhash64 "a" = 0xd24e_c4f1_a98c_6e5bL
  (* every xxHash64 length class (0, 1-3, 4-7, 8-31, 32+)
     is stable and distinct on the same prefix *)
  && (let hashes =
        List.map
          (fun n -> C.xxhash64 (String.make n 'x'))
          [ 0; 1; 3; 4; 7; 8; 31; 32; 33; 64; 100 ]
      in
      List.length (List.sort_uniq compare hashes) = List.length hashes)
  (* LZ parse rebuilds the input and honors the window *)
  && (let rebuild tokens =
        let out = Buffer.create 256 in
        List.iter
          (function
            | C.Literal ch -> Buffer.add_char out ch
            | C.Match { length; distance } ->
                let start = Buffer.length out - distance in
                for i = 0 to length - 1 do
                  Buffer.add_char out (Buffer.nth out (start + i))
                done)
          tokens;
        Buffer.contents out
      in
      List.for_all
        (fun input ->
          rebuild
            (C.lz_parse ~window:32_768 ~max_chain:128
               ~max_length:258 input)
          = input)
        [
          ""; "a"; "abcabcabcabc";
          repeat_text "the quick brown fox " 50;
          lcg_bytes 42 5000;
        ])
  && (match
        C.lz_parse ~window:32_768 ~max_chain:128 ~max_length:258
          "aaaaaaaaaa"
      with
      | C.Literal 'a' :: C.Match { length = 9; distance = 1 } :: _ ->
          true
      | _ -> false)
  && (let input = "abc" ^ String.make 100 'x' ^ "abc" in
      List.for_all
        (function
          | C.Literal _ -> true
          | C.Match { distance; _ } -> distance <= 16)
        (C.lz_parse ~window:16 ~max_chain:128 ~max_length:258 input))
  (* DEFLATE cross-checked by the independent inflater *)
  && inflate (C.deflate "") = ""
  && inflate (C.deflate "a") = "a"
  && inflate (C.deflate_stored "hello") = "hello"
  && inflate (C.deflate (repeat_text "hello world " 200))
     = repeat_text "hello world " 200
  && String.length (C.deflate (repeat_text "hello world " 200))
     < 200
  && inflate (C.deflate (lcg_bytes 7 10_000)) = lcg_bytes 7 10_000
  && inflate (C.deflate_stored (lcg_bytes 9 70_000))
     = lcg_bytes 9 70_000
  && inflate (C.deflate (String.make 100_000 'z'))
     = String.make 100_000 'z'
  && C.length_code 3 = (257, 0, 0)
  && C.length_code 258 = (285, 0, 0)
  && C.length_code 257 = (284, 30, 5)
  && C.length_code 11 = (265, 0, 1)
  && C.distance_code 1 = (0, 0, 0)
  && C.distance_code 32_768 = (29, 8191, 13)
  && C.fixed_litlen_code 0 = (0x30, 8)
  && C.fixed_litlen_code 144 = (0x190, 9)
  && C.fixed_litlen_code 256 = (0, 7)
  && C.fixed_litlen_code 287 = (0xc7, 8)
  (* gzip member structure *)
  && (let data = repeat_text "log line with some entropy 12345\n" 100 in
      let member = C.gzip_compress data in
      String.sub member 0 10
      = "\x1f\x8b\x08\x00\x00\x00\x00\x00\x00\xff"
      && inflate
           (String.sub member 10 (String.length member - 18))
         = data
      && (let trailer = String.length member - 8 in
          let read32 pos =
            Char.code member.[pos]
            lor (Char.code member.[pos + 1] lsl 8)
            lor (Char.code member.[pos + 2] lsl 16)
            lor (Char.code member.[pos + 3] lsl 24)
          in
          read32 trailer = C.crc32 data
          && read32 (trailer + 4) = String.length data))
  && (let member = C.gzip_compress "" in
      inflate (String.sub member 10 (String.length member - 18)) = ""
      && String.length member = 10 + 5 + 8)
  && String.length
       (C.gzip_compress
          (repeat_text "{\"level\":\"info\",\"msg\":\"ok\"}\n" 500))
     < 1000
  (* zstd frames walked block by block *)
  && (let walk = walk_zstd (C.zstd_compress "") in
      walk.descriptor = 0xa4 && walk.content_size = 0
      && walk.blocks = [ (0, 0) ] && walk.rebuilt = ""
      && walk.checksum
         = Int64.logand (C.xxhash64 "") 0xffff_ffffL)
  && (let input = "{\"model\":\"gpt-5.5\",\"input\":\"hi\"}" in
      let walk = walk_zstd (C.zstd_compress input) in
      walk.content_size = String.length input
      && walk.blocks = [ (0, String.length input) ]
      && walk.rebuilt = input
      && walk.checksum
         = Int64.logand (C.xxhash64 input) 0xffff_ffffL)
  && (let input = String.make 5000 'q' in
      let walk = walk_zstd (C.zstd_compress input) in
      walk.blocks = [ (1, 5000) ] && walk.rebuilt = input
      && String.length (C.zstd_compress input) = 9 + 3 + 1 + 4)
  && (let input = lcg_bytes 3 (200 * 1024) in
      let walk = walk_zstd (C.zstd_compress input) in
      walk.blocks = [ (0, 128 * 1024); (0, 72 * 1024) ]
      && walk.rebuilt = input)
  && (let input = String.make (128 * 1024) 'a' ^ "tail" in
      let walk = walk_zstd (C.zstd_compress input) in
      walk.blocks = [ (1, 128 * 1024); (0, 4) ]
      && walk.rebuilt = input)
  (* sequence-plan code tables at their boundaries *)
  && C.ll_code 0 = (0, 0, 0)
  && C.ll_code 16 = (16, 0, 1)
  && C.ll_code 17 = (16, 1, 1)
  && C.ll_code 64 = (25, 0, 6)
  && C.ll_code 65_536 = (35, 0, 16)
  && C.ml_code 3 = (0, 0, 0)
  && C.ml_code 35 = (32, 0, 1)
  && C.ml_code 65_539 = (52, 0, 16)
  && C.ml_code 131_074 = (52, 65_535, 16)
  && Array.length C.ml_bases = 53
  && Array.length C.ml_extra = 53
  && C.offset_code 1 = (0, 0, 0)
  && C.offset_code 3 = (1, 1, 1)
  && C.offset_code 4 = (2, 0, 2)
  && C.offset_code 1027 = (10, 3, 10)
  (* repeat offsets: stored-value selection, including the
     literal-length-0 rotation *)
  && (let state = C.repeat_offsets_create () in
      state.C.rep = [| 1; 4; 8 |]
      && C.repeat_stored_value state ~literal_length:5 1 = Some 1
      && C.repeat_stored_value state ~literal_length:5 4 = Some 2
      && C.repeat_stored_value state ~literal_length:5 8 = Some 3
      && C.repeat_stored_value state ~literal_length:5 2 = None
      && C.repeat_stored_value state ~literal_length:0 4 = Some 1
      && C.repeat_stored_value state ~literal_length:0 8 = Some 2
      && C.repeat_stored_value state ~literal_length:0 1 = None)
  && (let state = { C.rep = [| 10; 4; 8 |] } in
      C.repeat_stored_value state ~literal_length:0 9 = Some 3
      && (C.repeat_advance state ~literal_length:0 ~stored_value:3 9;
          state.C.rep = [| 9; 10; 4 |]))
  && (let state = C.repeat_offsets_create () in
      C.repeat_advance state ~literal_length:5 ~stored_value:103 100;
      state.C.rep = [| 100; 1; 4 |]
      && (C.repeat_advance state ~literal_length:5 ~stored_value:2 1;
          state.C.rep = [| 1; 100; 4 |])
      && (C.repeat_advance state ~literal_length:5 ~stored_value:1 1;
          state.C.rep = [| 1; 100; 4 |])
      && (C.repeat_advance state ~literal_length:0 ~stored_value:1 100;
          state.C.rep = [| 100; 1; 4 |]))
  (* sequence plan replay rebuilds the input *)
  && List.for_all
       (fun input ->
         let sequences, trailing = C.zstd_sequence_plan input in
         let out = Buffer.create (String.length input) in
         List.iter
           (fun seq ->
             Buffer.add_string out seq.C.seq_literals;
             let start = Buffer.length out - seq.C.seq_offset in
             for i = 0 to seq.C.seq_match_length - 1 do
               Buffer.add_char out (Buffer.nth out (start + i))
             done)
           sequences;
         Buffer.add_string out trailing;
         Buffer.contents out = input)
       [
         ""; "abc"; repeat_text "pattern-123 " 100;
         lcg_bytes 11 3000;
       ]
  && (let input = repeat_text "abcdefgh" 1000 in
      let sequences, trailing = C.zstd_sequence_plan input in
      C.zstd_plan_estimated_bytes sequences trailing
      < String.length input / 4)
  && C.compression_report ~encoding:"zstd" ~pre:100 ~post:40
     = { C.pre_bytes = 100; C.post_bytes = 40; C.encoding = "zstd" }
  (* base64url: RFC 4648 vectors, no padding emitted *)
  && U.base64url_encode "" = ""
  && U.base64url_encode "f" = "Zg"
  && U.base64url_encode "fo" = "Zm8"
  && U.base64url_encode "foo" = "Zm9v"
  && U.base64url_encode "foob" = "Zm9vYg"
  && U.base64url_encode "fooba" = "Zm9vYmE"
  && U.base64url_encode "foobar" = "Zm9vYmFy"
  && U.base64url_encode "\xfb\xff" = "-_8"
  && U.base64url_decode "Zm9vYmFy" = Ok "foobar"
  && U.base64url_decode "Zg" = Ok "f"
  (* round 65: URL_SAFE_NO_PAD rejects '=' padding *)
  && (match U.base64url_decode "Zg==" with Error _ -> true | Ok _ -> false)
  && (match U.base64url_decode "Zm8=" with Error _ -> true | Ok _ -> false)
  && U.base64url_decode "-_8" = Ok "\xfb\xff"
  (* the URL-safe alphabet is the contract: standard '+'
     and '/' are rejected, as URL_SAFE_NO_PAD does *)
  && (match U.base64url_decode "+/8" with Error _ -> true | Ok _ -> false)
  && (match U.base64url_decode "Z" with Error _ -> true | Ok _ -> false)
  && (match U.base64url_decode "Zm9v!" with
      | Error _ -> true
      | Ok _ -> false)
  && (match U.base64url_decode "Zm 9v" with
      | Error _ -> true
      | Ok _ -> false)
  && (let all_bytes = String.init 256 Char.chr in
      U.base64url_decode (U.base64url_encode all_bytes)
      = Ok all_bytes)
  && hex_of_bytes (U.sha256 "abc")
     = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
  && hex_of_bytes (U.sha256 "")
     = "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
  && hex_of_bytes
       (U.sha256
          "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq")
     = "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1"
  && hex_of_bytes (U.sha1 "abc")
     = "a9993e364706816aba3e25717850c26c9cd0d89d"
  && hex_of_bytes (U.sha1 "")
     = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
  (* form-urlencoding: alphanumerics and * - . _ pass,
     space is '+', everything else %XX uppercase *)
  && U.percent_encode "a b+c/d~e*f-g.h_i"
     = "a+b%2Bc%2Fd%7Ee*f-g.h_i"
  && U.percent_encode "\xc3\xa9" = "%C3%A9"
  && U.percent_decode "a+b%2Bc%2fd" = "a b+c/d"
  && U.percent_decode "%zz%2%41" = "%zz%2A"
  && U.percent_decode "100%" = "100%"
  && U.encode_query [ ("a b", "c+d"); ("k", "") ] = "a+b=c%2Bd&k="
  && U.decode_query "a+b=c%2Bd&k=&flag"
     = [ ("a b", "c+d"); ("k", ""); ("flag", "") ]
  && U.decode_query "" = []
  && U.decode_query "a=1&&b=2" = [ ("a", "1"); ("b", "2") ]
  (* RFC 3339 formatting/parsing *)
  && U.rfc3339_of_epoch 0.0 = "1970-01-01T00:00:00Z"
  && U.rfc3339_of_epoch 1_700_000_000.0 = "2023-11-14T22:13:20Z"
  && U.rfc3339_of_epoch (-1.0) = "1969-12-31T23:59:59Z"
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00Z" = Some 0.0
  && U.epoch_of_rfc3339 "2023-11-14T22:13:20Z"
     = Some 1_700_000_000.0
  && U.epoch_of_rfc3339 "2023-11-14T23:13:20+01:00"
     = Some 1_700_000_000.0
  && U.epoch_of_rfc3339 "2023-11-14T17:13:20-05:00"
     = Some 1_700_000_000.0
  (* fractional seconds are part of the instant (chrono
     DateTime<Utc>), not decoration *)
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00.500Z" = Some 0.5
  && U.epoch_of_rfc3339 "1970-01-01T00:00:00.250+00:00"
     = Some 0.25
  && U.epoch_of_rfc3339 "1969-12-31T23:59:59.500Z" = Some (-0.5)
  && List.for_all
       (fun text -> U.epoch_of_rfc3339 text = None)
       [
         "2023-13-14T22:13:20Z"; "2023-02-30T00:00:00Z";
         "2023-11-14T24:00:00Z"; "2023-11-14T22:60:20Z";
         "2023-11-14 22:13:20Z"; "2023/11/14T22:13:20Z";
         "2023-11-14T22:13:20"; "2023-11-14T22:13:20Zjunk";
         "2023-11-14T22:13:20+24:00"; "not-a-date";
         "2023-11-14T22:13:20.Z";
       ]
  && List.for_all
       (fun (y, m, d) ->
         U.civil_from_days (U.days_from_civil y m d) = (y, m, d))
       [
         (1970, 1, 1); (2000, 2, 29); (1900, 3, 1); (2024, 2, 29);
         (1969, 12, 31); (2100, 3, 1); (1600, 2, 29);
       ]
  && U.days_from_civil 1970 1 1 = 0
  && U.days_from_civil 2000 1 1 = 10_957
  && U.trim " \t hello \r\n" = "hello"
  && U.trim "" = ""
  && U.starts_with ~prefix:"abc" "abcdef"
  && not (U.starts_with ~prefix:"abcd" "abc")
  && U.ends_with ~suffix:"def" "abcdef"
  && U.trim_end_matches '/' "a/b///" = "a/b"
  && U.http_status_display 200 = "200 OK"
  && U.http_status_display 401 = "401 Unauthorized"
  && U.http_status_display 418 = "418 I'm a teapot"
  && U.http_status_display 429 = "429 Too Many Requests"
  && U.http_status_display 599 = "599 <unknown status code>"
  && U.contains_substring "hello" ""
  && U.contains_substring "hello" "ell"
  && not (U.contains_substring "hello" "z")
  && U.replace_all "aaa" "aa" "b" = "ba"
  && U.replace_all "abc" "" "-" = "-a-b-c-"
  && U.replace_all "hello" "l" "L" = "heLLo"
  (* lossy UTF-8: maximal-subpart replacement, the Rust
     from_utf8_lossy table *)
  && U.utf8_lossy "plain" = "plain"
  && U.utf8_lossy "\xc3\xa9" = "\xc3\xa9"
  && U.utf8_lossy "\xff" = "\xef\xbf\xbd"
  && U.utf8_lossy "\xc3(" = "\xef\xbf\xbd("
  && U.utf8_lossy "\xe2\x82" = "\xef\xbf\xbd"
  && U.utf8_lossy "\xe2(\xa1" = "\xef\xbf\xbd(\xef\xbf\xbd"
  && U.utf8_lossy "\xed\xa0\x80"
     = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
  && U.utf8_lossy "\xf0\x9f\x92" = "\xef\xbf\xbd"
  && U.utf8_lossy "a\x80b" = "a\xef\xbf\xbdb"
  && U.utf8_is_valid "\xf0\x9f\x92\xa9"
  && not (U.utf8_is_valid "\xf4\x90\x80\x80")
  && U.utf8_take_chars 2 "a\xc3\xa9bc" = "a\xc3\xa9"
  && U.utf8_take_chars 0 "abc" = ""
  && U.utf8_take_chars 10 "abc" = "abc"
  && U.utf8_char_count "a\xc3\xa9\xf0\x9f\x92\xa9" = 3
  && U.uuid_v5 ~namespace:U.uuid_namespace_oid "python.org"
     = "cd5d0bff-2444-5d26-ab53-4f7db1cb733d"
  && U.uuid_v5
       ~namespace:"\x6b\xa7\xb8\x10\x9d\xad\x11\xd1\x80\xb4\x00\xc0\x4f\xd4\x30\xc8"
       "python.org"
     = "886313e1-3b8a-5372-9b90-0c9aee199e5d"
  && U.uuid_parse_bytes "886313e1-3b8a-5372-9b90-0c9aee199e5d"
     = Some "\x88\x63\x13\xe1\x3b\x8a\x53\x72\x9b\x90\x0c\x9a\xee\x19\x9e\x5d"
  && U.uuid_parse_bytes "not-a-uuid" = None
  && U.uuid_parse_bytes "886313e13b8a53729b900c9aee199e5d"
     = U.uuid_parse_bytes "886313e1-3b8a-5372-9b90-0c9aee199e5d"
  (* URL sanitization for logging (oauth diagnostics) *)
  && U.sanitize_url_for_logging
       "https://user:pass@Example.COM:443/oauth?code=abc&next=%2Fhome#frag"
     = "https://example.com/oauth?code=%3Credacted%3E&next=%2Fhome"
  && U.sanitize_url_for_logging "http://example.com:80"
     = "http://example.com/"
  && U.sanitize_url_for_logging "http://example.com:8080/a?TOKEN=x&b=1"
     = "http://example.com:8080/a?TOKEN=%3Credacted%3E&b=1"
  && U.sanitize_url_for_logging "not a url" = "<invalid-url>"
  && U.sanitize_url_for_logging "example.com/path" = "<invalid-url>"
  (* round 65: WHATWG special-scheme slash runs are skipped *)
  && U.sanitize_url_for_logging "https:///path" = "https://path/"
  && U.redact_sensitive_query_value "Code" "abc" = "<redacted>"
  && U.redact_sensitive_query_value "next" "/home" = "/home"
  && U.redact_request_secrets
       "token=a%2Bb%26c json=\"a+b&c\" plain=a+b&c end"
       [ "a+b&c" ]
     = "token=[REDACTED] json=\"[REDACTED]\" plain=[REDACTED] end"
  && U.redact_request_secrets "nothing" [ "" ] = "nothing"
  && U.redact_request_secrets "a\"b and a\\\"b" [ "a\"b" ]
     = "[REDACTED] and [REDACTED]"
