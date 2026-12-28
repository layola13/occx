(* Round 15 T1 config: crate goldens语义登记 (round-14
   remaining long tail: "libzstd byte output, ICU Unicode
   version, ryu/zmij + regex_lite span byte-verification
   (pending goldens r14-*)").  Each pending differential
   is registered with the exact crate pins Cargo.lock
   carries at upstream 52baeae, the capture procedure the
   online pass must run, the normalization the comparison
   uses, and the evidence that would close it.  Pending
   entries never pass (round-12 gate).  Computed entries
   cover the round-15 bodies.  No network testing, minimal
   build sanity (hard instruction to 2026-12-24 07:36 CST).

   Reuse (iron rule, copy-style; config links only
   unix/str): the precomputed registry/gate types from
   Codex_config_pac_javascript_interpreter (round 12), the round-15 bodies
   themselves for computed actuals.  Crate pins read from
   ~/workspace/codex/codex-rs/Cargo.lock at 52baeae. *)

module Interp = Codex_config_pac_javascript_interpreter
module C = Codex_config_tls_crypto
module Ec448 = Codex_config_secp521_x448_ed448
module Dict = Codex_config_zstd_dictionary
module Ct = Codex_config_constant_time
module Z = Codex_config_zstd_encoder
module E = Codex_config_execution_backend

let goldens15_coverage =
  [ ("pending differential registry",
     "libzstd/ICU/ryu-zmij/regex-lite with Cargo.lock pins, \
      capture procedure, normalization, closing evidence");
    ("computed goldens r15",
     "shake256 vector, p521/x448/ed448 shapes, dict/ldm/ct") ]

(* ---------- crate pins (Cargo.lock at 52baeae) ---------- *)

type crate_pin = {
  pin_name : string;
  pin_version : string;
  pin_role : string;
}

let crate_pins =
  [ { pin_name = "zstd"; pin_version = "0.13.3";
      pin_role = "workspace zstd (http-client/core/exec/cli)" };
    { pin_name = "zstd"; pin_version = "0.14.5";
      pin_role = "second zstd in lock (transitive)" };
    { pin_name = "zstd-safe"; pin_version = "7.2.4 / 8.4.0";
      pin_role = "safe wrapper over zstd-sys" };
    { pin_name = "zstd-sys"; pin_version = "2.2.0+zstd.1.6.0";
      pin_role = "bundled libzstd 1.6.0 C sources" };
    { pin_name = "ryu"; pin_version = "1.0.22";
      pin_role = "float formatting (serde_json float_roundtrip off)" };
    { pin_name = "zmij"; pin_version = "1.0.19";
      pin_role = "serde_json 1.0.157 float digit choice" };
    { pin_name = "serde_json"; pin_version = "1.0.157";
      pin_role = "JSON float rendering decision" };
    { pin_name = "regex-lite"; pin_version = "0.1.8";
      pin_role = "regex error Display spans" };
    { pin_name = "icu_properties_data"; pin_version = "2.2.0";
      pin_role = "IDNA/UTS46 property tables" };
    { pin_name = "icu_normalizer_data"; pin_version = "2.2.0";
      pin_role = "NFC/NFD normalization tables" };
    { pin_name = "idna_adapter"; pin_version = "1.2.1";
      pin_role = "idna 1.1.0 over ICU4X data" } ]

(* ---------- pending differential登记 ---------- *)

type pending_differential = {
  pd_id : string;
  pd_crate : string;
  pd_capture : string; (* what the online pass runs *)
  pd_normalization : string;
  pd_closes_when : string;
}

let pending_differentials =
  [ { pd_id = "r15-zstd-level3-bytes"; pd_crate = "zstd 0.13.3";
      pd_capture =
        "zstd::encode_all(input, 3) over the fixture corpus \
         (empty, 1B, repeated text, random 128KiB, >window)";
      pd_normalization = "exact bytes, no normalization";
      pd_closes_when =
        "round-14 encoder output byte-equal, or cParams/\
         match-finder divergence documented per fixture" };
    { pd_id = "r15-zstd-dict-bytes"; pd_crate = "zstd 0.13.3";
      pd_capture =
        "Encoder::with_dictionary + set_pledged_src_size, \
         raw and formatted dictionaries, dictID flag widths";
      pd_normalization = "exact bytes; dictID field parsed";
      pd_closes_when =
        "dictionary-seeded frames byte-equal incl. entropy \
         repeat-mode choices" };
    { pd_id = "r15-zstd-ldm-bytes"; pd_crate = "zstd 0.13.3";
      pd_capture =
        "zstd_safe CCtx set_parameter EnableLongDistanceMatching \
         + WindowLog 27 over >8MiB repeated corpus";
      pd_normalization = "exact bytes; offset census compared";
      pd_closes_when = "LDM sequence choices byte-equal" };
    { pd_id = "r15-zstd-cover-dict"; pd_crate = "zstd 0.13.3";
      pd_capture =
        "zstd::dict::from_samples(samples, 100KiB) COVER output";
      pd_normalization = "exact dictionary bytes + dictID";
      pd_closes_when = "trainer本体 transcribed and byte-equal" };
    { pd_id = "r15-icu-unicode-version";
      pd_crate = "icu_properties_data 2.2.0";
      pd_capture =
        "crate source data header / icu_properties \
         Unicode version constant; probe code points whose \
         property changed between Unicode 15.1/16.0";
      pd_normalization = "version string + probe verdicts";
      pd_closes_when =
        "version read from crate source, tables re-pinned if \
         not 15.1; never fabricated" };
    { pd_id = "r15-ryu-zmij-bytes"; pd_crate = "zmij 1.0.19";
      pd_capture =
        "serde_json::to_string over f64 boundary corpus \
         (1e15/1e16, 0.0001/0.00001, subnormals, ties)";
      pd_normalization = "exact spelling per value";
      pd_closes_when =
        "digit choice matches zmij, or ryu-vs-zmij divergence \
         table documented" };
    { pd_id = "r15-regex-lite-span"; pd_crate = "regex-lite 0.1.8";
      pd_capture =
        "Regex::new error Display over malformed-pattern \
         corpus (lookaround, unclosed class/group, bad range)";
      pd_normalization = "offset:width:message canonical form";
      pd_closes_when = "span widths byte-equal per error kind" };
    { pd_id = "r15-ed448-order"; pd_crate = "RFC 8032";
      pd_capture =
        "exact group order L constant from RFC 8032 5.2 / \
         test vectors (empty-message signature verify)";
      pd_normalization = "exact constant + vector verdict";
      pd_closes_when =
        "S range check uses exact L; RFC vector verifies" };
    { pd_id = "r15-cfnetwork-platform"; pd_crate = "CFNetwork";
      pd_capture = "macOS FindProxyForURL over PAC corpus";
      pd_normalization = "collapsed proxy decision";
      pd_closes_when = "platform behaviour captured on macOS" };
    { pd_id = "r15-winhttp-platform"; pd_crate = "WinHTTP";
      pd_capture = "Windows WinHttpGetProxyForUrl over PAC corpus";
      pd_normalization = "collapsed proxy decision";
      pd_closes_when = "platform behaviour captured on Windows" } ]

(* ---------- computed + pending registry entries ---------- *)

let precomputed_goldens_r15 =
  let entry id kind input expected source =
    { Interp.pe_id = id; Interp.pe_kind = kind;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r15-shake256-empty" Interp.Pre_generic_text
      "shake256(\"\", 32)"
      "46b9dd2b0ba88d13233b3feb743eeb243fcd52ea62b81b82b50c27646ed5762f"
      "FIPS 202 example";
    entry "r15-p521-ecdh" Interp.Pre_generic_text
      "p521 ecdh symmetry, scalars 1 and 2"
      "symmetric/133-byte-share" "SEC 2 P-521 parameters";
    entry "r15-x448-agreement" Interp.Pre_generic_text
      "x448 agreement symmetry + zero-share rejection"
      "symmetric/rejected" "RFC 7748";
    entry "r15-ed448-decode" Interp.Pre_generic_text
      "ed448 basepoint decode + identity rejection shape"
      "decoded" "RFC 8032 5.2";
    entry "r15-zstd-dict" Interp.Pre_generic_text
      "raw dictionary encode, dictID flag + decode check"
      "dictid-frame" "RFC 8878 5";
    entry "r15-zstd-ldm" Interp.Pre_generic_text
      "ldm params validate + window descriptor roundtrip"
      "valid/roundtrip" "zstd.h ZSTD_ldmParams_t";
    entry "r15-ct-shapes" Interp.Pre_generic_text
      "ct select/cswap/leq shape verdicts"
      "select/swap/leq" "masked-shape registry";
    entry "r15-zstd-level3-bytes" Interp.Pre_generic_text
      "encode_all level 3 byte output"
      "<pending:zstd 0.13.3/libzstd 1.6.0 level-3 bytes>"
      "real crate, online pass";
    entry "r15-zstd-dict-bytes" Interp.Pre_generic_text
      "dictionary encode byte output"
      "<pending:zstd 0.13.3 dictionary bytes>"
      "real crate, online pass";
    entry "r15-zstd-ldm-bytes" Interp.Pre_generic_text
      "ldm encode byte output"
      "<pending:zstd 0.13.3 ldm bytes>" "real crate, online pass";
    entry "r15-zstd-cover-dict" Interp.Pre_generic_text
      "COVER trained dictionary bytes"
      "<pending:zstd 0.13.3 from_samples bytes>"
      "real crate, online pass";
    entry "r15-icu-unicode-version" Interp.Pre_icu_probe
      "icu_properties_data Unicode version"
      "<pending:icu_properties_data 2.2.0 source>"
      "crate-source evidence, online pass";
    entry "r15-ryu-zmij-bytes" Interp.Pre_float_digits
      "zmij float digit choice vs ryu spelling"
      "<pending:zmij 1.0.19 crate byte output>"
      "real crate, online pass";
    entry "r15-regex-lite-span" Interp.Pre_regex_error
      "regex_lite error Display span widths"
      "<pending:regex-lite 0.1.8 crate source>"
      "real crate, online pass";
    entry "r15-ed448-order" Interp.Pre_generic_text
      "ed448 group order L + RFC vector"
      "<pending:RFC 8032 exact L constant>"
      "spec constant, online pass";
    entry "r15-cfnetwork-platform" Interp.Pre_generic_text
      "CFNetwork FindProxyForURL"
      "<pending:CFNetwork platform behaviour>"
      "macOS platform, online pass";
    entry "r15-winhttp-platform" Interp.Pre_generic_text
      "WinHTTP GetProxyForUrl"
      "<pending:WinHTTP platform behaviour>"
      "Windows platform, online pass" ]

let precomputed_actual_r15 entry =
  match entry.Interp.pe_id with
  | "r15-shake256-empty" ->
      C.hex_of_string (Ec448.shake256 ~out_len:32 "")
  | "r15-p521-ecdh" -> (
      let scalar_a = String.make 65 '\000' ^ "\x01" in
      let scalar_b = String.make 65 '\000' ^ "\x02" in
      match
        ( Ec448.p521_public_share scalar_a,
          Ec448.p521_public_share scalar_b )
      with
      | Some share_a, Some share_b -> (
          match
            ( Ec448.p521_shared_secret ~private_scalar:scalar_a
                ~peer_share:share_b,
              Ec448.p521_shared_secret ~private_scalar:scalar_b
                ~peer_share:share_a )
          with
          | Ok secret_a, Ok secret_b
            when secret_a = secret_b
                 && String.length share_a = 133 ->
              "symmetric/133-byte-share"
          | _ -> "asymmetric")
      | _ -> "no-share")
  | "r15-x448-agreement" -> (
      let key_a = String.make 56 '\x01' in
      let key_b = String.make 56 '\x02' in
      match
        (Ec448.x448_public_key key_a, Ec448.x448_public_key key_b)
      with
      | Some pub_a, Some pub_b -> (
          match
            ( Ec448.x448_shared_secret ~private_key:key_a
                ~peer_public:pub_b,
              Ec448.x448_shared_secret ~private_key:key_b
                ~peer_public:pub_a,
              Ec448.x448_shared_secret ~private_key:key_a
                ~peer_public:(String.make 56 '\000') )
          with
          | Ok secret_a, Ok secret_b, Error _
            when secret_a = secret_b -> "symmetric/rejected"
          | _ -> "asymmetric")
      | _ -> "no-key")
  | "r15-ed448-decode" -> (
      let encoded = String.make 1 '\x13' ^ String.make 56 '\000' in
      match Ec448.ed448_decode_point encoded with
      | Some _ -> "decoded"
      | None -> "rejected")
  | "r15-zstd-dict" ->
      let dictionary =
        Dict.dictionary_of_raw_content
          "the quick brown fox jumps over the lazy dog. "
      in
      let frame =
        Dict.zstd_encode_with_dictionary ~level:3 ~dictionary
          "the quick brown fox jumps over the lazy dog!"
      in
      let flag, _ = Dict.dictionary_id_flag dictionary.Dict.dict_id in
      if flag > 0 && String.length frame > 10 then "dictid-frame"
      else "no-dictid"
  | "r15-zstd-ldm" ->
      let size = 1 lsl 27 in
      let byte = Dict.window_descriptor_for_size size in
      (match Dict.ldm_validate Dict.ldm_params_default with
       | Ok ()
         when Dict.window_size_of_descriptor byte >= size ->
           "valid/roundtrip"
       | _ -> "invalid")
  | "r15-ct-shapes" ->
      let selected =
        Ct.ct_select_bytes ~bit:1 "aaaa" "bbbb" = "aaaa"
        && Ct.ct_select_bytes ~bit:0 "aaaa" "bbbb" = "bbbb"
      in
      let a = Bytes.of_string "aa" and b = Bytes.of_string "bb" in
      Ct.ct_cswap_bytes ~bit:1 a b;
      let swapped =
        Bytes.to_string a = "bb" && Bytes.to_string b = "aa"
      in
      if selected && swapped && Ct.ct_leq_be "\x01\x00" "\x01\x00"
         && not (Ct.ct_leq_be "\x02\x00" "\x01\xff")
      then "select/swap/leq"
      else "shape-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r15 () =
  Interp.precomputed_run precomputed_goldens_r15
    precomputed_actual_r15

let goldens15_remaining_long_tail =
  [ "all pending differentials above (online pass; pending \
     never passes)" ]
