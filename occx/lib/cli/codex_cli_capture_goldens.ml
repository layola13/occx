(* Cli round-17 crate goldens semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Deepens the round-16 registered long tail item "miniz
   compressed-block byte identity at the crate's exact
   code-buffer schedule (crate-captured vectors still
   needed)" and prepares the differential loop's golden
   machinery without running any comparison:

   1. Golden-case verdict classification: given an oracle
      capture and an occx capture (stdout, stderr, exit
      code), classify exact / version-skew-only / stream
      swap / exit mismatch / byte diff with first-diff
      offset.  Pure function over captures; capturing itself
      is differential-round work and is not done here.
   2. Version-skew masking rules as data: the registered
      oracle (codex-cli 0.164.0-alpha.9) vs upstream
      52baeae differences from the completion section of
      COVERAGE.md, expressed as line-level mask rules the
      verdict classifier applies before byte comparison.
      The spec is not rolled back (lion policy); masking is
      comparison-side only.
   3. Format-determined byte goldens that need no crate
      capture: zlib header FCHECK for every FLEVEL, gzip
      XFL per level class, deflate sync-flush empty stored
      block marker, stored-block 65535 splitting, CRC-32 /
      Adler-32 check values, base64 RFC 4648 vectors over
      the round-10 primitives.  Compressed-block identity
      at the crate schedule stays registered unclaimed.

   Nothing was run live (hard rule): minimum compile sanity
   only; goldens are hand-derived from RFC 1950/1951/1952
   and RFC 4648.

   Reuse: in-library only -- Codex_cli_codec_hash_primitives
   (crc32, base64, hex), Codex_cli_deflate_optimal_parse (level
   strategy dispatch), Codex_cli_miniz_schedule_goldens (framing
   headers).  ococ lib/json.ml and sqrequest/ checked:
   opencode/Bun shapes, nothing carried verbatim per lion
   criterion; no link to ocaml_opencode_lib.
   New-write share: 100% of this module. *)

module P = Codex_cli_codec_hash_primitives

(* ================================================================ *)
(* 1. Capture verdict classification                                *)
(* ================================================================ *)

type capture = {
  cap_stdout : string;
  cap_stderr : string;
  cap_exit : int;
}

type verdict =
  | Exact
  | Version_skew_only (* equal after masking rules, section 2 *)
  | Stream_swap (* stdout/stderr exchanged, bytes otherwise equal *)
  | Exit_mismatch of int * int (* oracle, occx *)
  | Byte_diff of string * int (* stream name, first-diff offset *)

let verdict_name = function
  | Exact -> "exact"
  | Version_skew_only -> "version-skew-only"
  | Stream_swap -> "stream-swap"
  | Exit_mismatch _ -> "exit-mismatch"
  | Byte_diff _ -> "byte-diff"

let first_diff_offset a b =
  let n = min (String.length a) (String.length b) in
  let rec go i =
    if i >= n then
      if String.length a = String.length b then None else Some n
    else if a.[i] <> b.[i] then Some i
    else go (i + 1)
  in
  go 0

(* ================================================================ *)
(* 2. Version-skew masking rules (comparison-side only)             *)
(* ================================================================ *)

(* A mask rule drops lines containing [mr_needle] from both
   captures before comparison.  Rules name the registered
   oracle/upstream skew; they never edit the spec. *)
type mask_rule = { mr_name : string; mr_needle : string }

let version_skew_masks =
  [
    { mr_name = "oracle-only apply subcommand"; mr_needle = "apply" };
    { mr_name = "oracle-only cloud subcommand"; mr_needle = "cloud" };
    { mr_name = "oracle-only stdio-to-uds"; mr_needle = "stdio-to-uds" };
    { mr_name = "occx-only git-credential"; mr_needle = "git-credential" };
    { mr_name = "occx-only migrate-nfs-db"; mr_needle = "migrate-nfs-db" };
    { mr_name = "version line"; mr_needle = "codex-cli " };
  ]

let contains_substring haystack needle =
  let hn = String.length haystack and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      if i + nn > hn then false
      else if String.sub haystack i nn = needle then true
      else go (i + 1)
    in
    go 0

let apply_masks masks text =
  text
  |> String.split_on_char '\n'
  |> List.filter (fun line ->
         not
           (List.exists
              (fun m -> contains_substring line m.mr_needle)
              masks))
  |> String.concat "\n"

let classify_verdict ~oracle ~occx =
  if oracle = occx then Exact
  else if oracle.cap_exit <> occx.cap_exit then
    Exit_mismatch (oracle.cap_exit, occx.cap_exit)
  else if
    oracle.cap_stdout = occx.cap_stderr
    && oracle.cap_stderr = occx.cap_stdout
    && oracle.cap_stdout <> oracle.cap_stderr
  then Stream_swap
  else if
    apply_masks version_skew_masks oracle.cap_stdout
    = apply_masks version_skew_masks occx.cap_stdout
    && apply_masks version_skew_masks oracle.cap_stderr
       = apply_masks version_skew_masks occx.cap_stderr
  then Version_skew_only
  else
    match first_diff_offset oracle.cap_stdout occx.cap_stdout with
    | Some offset -> Byte_diff ("stdout", offset)
    | None -> (
        match first_diff_offset oracle.cap_stderr occx.cap_stderr with
        | Some offset -> Byte_diff ("stderr", offset)
        | None -> Exact)

(* ================================================================ *)
(* 3. Format-determined byte goldens                                *)
(* ================================================================ *)

(* RFC 1950 zlib header: CMF=0x78 (32K window, deflate),
   FLG with FLEVEL in the top two bits and FCHECK making
   (CMF*256+FLG) mod 31 = 0.  Level classes follow flate2:
   0-1 fastest (FLEVEL 0), 2-5 fast (1), 6 default (2),
   7-9 maximum (3); level 10 uber is unspellable via flate2
   (round-16) and clamps to the maximum class here. *)
let zlib_flevel level =
  if level <= 1 then 0 else if level <= 5 then 1
  else if level = 6 then 2
  else 3

let zlib_header level =
  let cmf = 0x78 in
  let flg_base = zlib_flevel level lsl 6 in
  let rem = (cmf * 256 + flg_base) mod 31 in
  let flg = flg_base + ((31 - rem) mod 31) in
  String.make 1 (Char.chr cmf) ^ String.make 1 (Char.chr flg)

(* RFC 1952 gzip header: ID1 ID2 CM FLG MTIME(4) XFL OS.
   XFL=2 for maximum compression (level 9), 4 for fastest
   (level 1), 0 otherwise; OS=255 unknown in flate2 output
   unless the builder sets it. *)
let gzip_xfl level = if level = 9 then 2 else if level = 1 then 4 else 0

let gzip_header level =
  let b = Bytes.make 10 '\000' in
  Bytes.set b 0 '\x1f';
  Bytes.set b 1 '\x8b';
  Bytes.set b 2 '\x08';
  Bytes.set b 8 (Char.chr (gzip_xfl level));
  Bytes.set b 9 '\xff';
  Bytes.to_string b

(* RFC 1951 sync flush: empty non-final stored block,
   byte-aligned: 00 00 00 FF FF after alignment padding. *)
let sync_flush_marker = "\x00\x00\x00\xff\xff"

(* Stored blocks carry at most 65535 bytes; the block count
   for a payload is format-determined. *)
let stored_block_count payload_len =
  if payload_len = 0 then 1
  else (payload_len + 65534) / 65535

(* Check values: CRC-32 and Adler-32 of "123456789" are the
   canonical catalogue values; base64 vectors are RFC 4648
   section 10. *)
let crc32_check = 0xcbf43926l
let adler32_check = 0x091e01del

let base64_vectors =
  [
    ("", ""); ("f", "Zg=="); ("fo", "Zm8="); ("foo", "Zm9v");
    ("foob", "Zm9vYg=="); ("fooba", "Zm9vYmE=");
    ("foobar", "Zm9vYmFy");
  ]

(* ================================================================ *)
(* 4. Goldens (hand-derived)                                        *)
(* ================================================================ *)

let cap stdout stderr exit =
  { cap_stdout = stdout; cap_stderr = stderr; cap_exit = exit }

let capture_goldens_check () =
  [
    ( "exact verdict",
      classify_verdict ~oracle:(cap "a\n" "" 0) ~occx:(cap "a\n" "" 0)
      = Exact );
    ( "exit mismatch verdict",
      classify_verdict ~oracle:(cap "" "e\n" 2) ~occx:(cap "" "e\n" 1)
      = Exit_mismatch (2, 1) );
    ( "stream swap verdict",
      classify_verdict ~oracle:(cap "out\n" "err\n" 0)
        ~occx:(cap "err\n" "out\n" 0)
      = Stream_swap );
    ( "version skew verdict",
      classify_verdict
        ~oracle:(cap "codex-cli 0.164.0-alpha.9\napply\n" "" 0)
        ~occx:(cap "codex-cli 0.0.0\ngit-credential\n" "" 0)
      = Version_skew_only );
    ( "byte diff offset",
      classify_verdict ~oracle:(cap "abc\n" "" 0) ~occx:(cap "abd\n" "" 0)
      = Byte_diff ("stdout", 2) );
    ("mask count", List.length version_skew_masks = 6);
    ( "zlib header level 6",
      P.hex_of_bytes (zlib_header 6) = "789c" );
    ( "zlib header level 1",
      P.hex_of_bytes (zlib_header 1) = "7801" );
    ( "zlib header level 9",
      P.hex_of_bytes (zlib_header 9) = "78da" );
    ( "zlib fcheck all levels",
      List.for_all
        (fun level ->
          let h = zlib_header level in
          (Char.code h.[0] * 256 + Char.code h.[1]) mod 31 = 0)
        [ 0; 1; 2; 3; 4; 5; 6; 7; 8; 9; 10 ] );
    ( "gzip header level 9 xfl",
      P.hex_of_bytes (gzip_header 9) = "1f8b08000000000002ff" );
    ( "gzip header level 1 xfl",
      P.hex_of_bytes (gzip_header 1) = "1f8b08000000000004ff" );
    ( "sync flush marker",
      P.hex_of_bytes sync_flush_marker = "000000ffff" );
    ("stored blocks empty", stored_block_count 0 = 1);
    ("stored blocks boundary", stored_block_count 65535 = 1);
    ("stored blocks split", stored_block_count 65536 = 2);
    ("crc32 check value", P.crc32 "123456789" = crc32_check);
    ("adler32 check value", P.adler32 "123456789" = adler32_check);
    ( "base64 rfc4648 vectors",
      List.for_all
        (fun (raw, enc) -> P.base64_encode raw = enc)
        base64_vectors );
  ]
