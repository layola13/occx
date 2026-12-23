(* Legacy encoding detection + decode (T2 protocol,
   differential fix round 4). Upstream protocol/src/
   exec_output.rs bytes_to_string_smart: valid UTF-8 passes
   through; otherwise chardetng 0.1.17 guess_assess(None,
   true) picks an encoding, encoding_rs 0.8.35 decodes, and
   any decode error falls back to String::from_utf8_lossy.
   A windows-1252 punctuation allowlist coerces an IBM866
   guess when the high bytes are exclusively smart
   punctuation beside ASCII letters.

   This module transcribes that contract: the punctuation
   coercion and error fallback verbatim, single-byte decode
   from the WHATWG indexes in Codex_legacy_encoding_tables,
   multibyte decode (Shift_JIS/EUC-JP/ISO-2022-JP/GBK/
   GB18030/Big5/EUC-KR/UTF-16) through the system iconv
   child (the sqlite3/zstd CLI-child engine pattern; ococ
   has no legacy codec), and a detector modelled on
   chardetng's observable behaviour: BOM sniffing, multibyte
   sequence validity, and single-byte script letter-frequency
   scoring. Detector byte-identity with chardetng's trained
   tables is not claimed (registered modelled delta); the
   upstream exec_output tests (CP1251/CP866 Cyrillic,
   windows-1252 smart punctuation, Latin-1 cafe, invalid
   bytes lossy) are covered by the selfcheck. *)

module J = Codex_json
module Tables = Codex_legacy_encoding_tables

type detected_encoding =
  | Single_byte of Tables.single_byte_encoding
  | Multibyte of string (* iconv name *)
  | Utf_16le
  | Utf_16be

let detected_name = function
  | Single_byte enc -> Tables.encoding_name enc
  | Multibyte name -> String.lowercase_ascii name
  | Utf_16le -> "utf-16le"
  | Utf_16be -> "utf-16be"

(* ---------- single-byte decode (encoding_rs) ---------- *)

(* Returns (text, had_errors); error slots decode to U+FFFD
   in encoding_rs and set had_errors, which upstream turns
   into the from_utf8_lossy fallback. *)
let decode_single_byte enc bytes =
  let table = Tables.high_half enc in
  let buf = Buffer.create (String.length bytes) in
  let had_errors = ref false in
  String.iter
    (fun c ->
      let byte = Char.code c in
      if byte < 0x80 then Buffer.add_char buf c
      else
        let cp = table.(byte - 0x80) in
        if cp < 0 then begin
          had_errors := true;
          J.utf8_encode buf 0xFFFD
        end
        else J.utf8_encode buf cp)
    bytes;
  (Buffer.contents buf, !had_errors)

let codepoints_of_single_byte enc bytes =
  let table = Tables.high_half enc in
  List.init (String.length bytes) (fun i ->
      let byte = Char.code bytes.[i] in
      if byte < 0x80 then byte else table.(byte - 0x80))

(* ---------- multibyte decode via iconv child ---------- *)

let iconv_bin () =
  match Sys.getenv_opt "OCCX_ICONV_PATH" with
  | Some path -> path
  | None -> "iconv"

let decode_iconv name bytes =
  match
    Codex_rollout_filesystem.run_capture
      [| iconv_bin (); "-f"; name; "-t"; "UTF-8" |]
      (Some bytes)
  with
  | Ok text -> Some text
  | Error _ -> None

(* ---------- windows-1252 punctuation coercion (verbatim) ---------- *)

let windows_1252_punct_bytes =
  [ 0x91; 0x92; 0x93; 0x94; 0x95; 0x96; 0x97; 0x99 ]

let looks_like_windows_1252_punctuation bytes =
  let saw_punct = ref false in
  let saw_ascii_word = ref false in
  let rejected = ref false in
  String.iter
    (fun c ->
      let byte = Char.code c in
      if byte >= 0xA0 then rejected := true;
      if byte >= 0x80 && byte <= 0x9F then
        if List.mem byte windows_1252_punct_bytes then saw_punct := true
        else rejected := true;
      if (byte >= Char.code 'a' && byte <= Char.code 'z')
         || (byte >= Char.code 'A' && byte <= Char.code 'Z')
      then saw_ascii_word := true)
    bytes;
  (not !rejected) && !saw_punct && !saw_ascii_word

(* ---------- multibyte validity ---------- *)

type multibyte_score = {
  pairs : int;
  errors : int;
  singles : int;
  distinctive_trails : int; (* trail bytes below 0xA1 *)
}

let scan_multibyte ~is_lead ~is_trail ~is_single bytes =
  let len = String.length bytes in
  let rec go i pairs errors singles distinctive =
    if i >= len then
      { pairs; errors; singles; distinctive_trails = distinctive }
    else
      let byte = Char.code bytes.[i] in
      if byte < 0x80 then go (i + 1) pairs errors singles distinctive
      else if is_single byte then
        go (i + 1) pairs errors (singles + 1) distinctive
      else if is_lead byte then
        if i + 1 < len && is_trail (Char.code bytes.[i + 1]) then
          go (i + 2) (pairs + 1) errors singles
            (distinctive
             + if Char.code bytes.[i + 1] < 0xA1 then 1 else 0)
        else go (i + 1) pairs (errors + 1) singles distinctive
      else go (i + 1) pairs (errors + 1) singles distinctive
  in
  go 0 0 0 0 0

let in_range lo hi byte = byte >= lo && byte <= hi

let multibyte_candidates bytes =
  let shift_jis =
    scan_multibyte
      ~is_lead:(fun b -> in_range 0x81 0x9F b || in_range 0xE0 0xFC b)
      ~is_trail:(fun b -> in_range 0x40 0x7E b || in_range 0x80 0xFC b)
      ~is_single:(in_range 0xA1 0xDF)
      bytes
  in
  let euc =
    scan_multibyte ~is_lead:(in_range 0xA1 0xFE)
      ~is_trail:(in_range 0xA1 0xFE) ~is_single:(fun _ -> false) bytes
  in
  let gbk =
    scan_multibyte ~is_lead:(in_range 0x81 0xFE)
      ~is_trail:(fun b -> in_range 0x40 0xFE b && b <> 0x7F)
      ~is_single:(fun _ -> false) bytes
  in
  let big5 =
    scan_multibyte ~is_lead:(in_range 0x81 0xFE)
      ~is_trail:(fun b -> in_range 0x40 0x7E b || in_range 0xA1 0xFE b)
      ~is_single:(fun _ -> false) bytes
  in
  [ ("SHIFT_JIS", shift_jis); ("EUC-JP", euc); ("GBK", gbk);
    ("BIG5", big5); ("EUC-KR", euc) ]

let has_iso_2022_jp_escape bytes =
  let len = String.length bytes in
  let rec go i =
    if i + 2 >= len then false
    else if bytes.[i] = '\x1B'
            && ((bytes.[i + 1] = '$'
                 && (bytes.[i + 2] = 'B' || bytes.[i + 2] = '@'))
                || (bytes.[i + 1] = '('
                    && (bytes.[i + 2] = 'B' || bytes.[i + 2] = 'J')))
    then true
    else go (i + 1)
  in
  go 0

(* GB18030 four-byte sequences: lead 81-FE, 30-39, 81-FE,
   30-39; presence selects GB18030 over GBK. *)
let has_gb18030_quad bytes =
  let len = String.length bytes in
  let rec go i =
    if i + 3 >= len then false
    else
      let b0 = Char.code bytes.[i] in
      let b1 = Char.code bytes.[i + 1] in
      let b2 = Char.code bytes.[i + 2] in
      let b3 = Char.code bytes.[i + 3] in
      if in_range 0x81 0xFE b0 && in_range 0x30 0x39 b1
         && in_range 0x81 0xFE b2 && in_range 0x30 0x39 b3
      then true
      else go (i + 1)
  in
  go 0


(* Decode candidate text and score its script: kana and
   common CJK/hangul outweigh the garbled kanji/hangul a
   wrong multibyte candidate produces from the same bytes. *)
let utf8_codepoints text =
  let len = String.length text in
  let rec go i acc =
    if i >= len then List.rev acc
    else
      let byte = Char.code text.[i] in
      if byte < 0x80 then go (i + 1) (byte :: acc)
      else if byte >= 0xC2 && byte <= 0xDF && i + 1 < len then
        go (i + 2)
          ((((byte land 0x1F) lsl 6)
            lor (Char.code text.[i + 1] land 0x3F))
           :: acc)
      else if byte >= 0xE0 && byte <= 0xEF && i + 2 < len then
        go (i + 3)
          ((((byte land 0x0F) lsl 12)
            lor ((Char.code text.[i + 1] land 0x3F) lsl 6)
            lor (Char.code text.[i + 2] land 0x3F))
           :: acc)
      else if byte >= 0xF0 && byte <= 0xF4 && i + 3 < len then
        go (i + 4)
          ((((byte land 0x07) lsl 18)
            lor ((Char.code text.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code text.[i + 2] land 0x3F) lsl 6)
            lor (Char.code text.[i + 3] land 0x3F))
           :: acc)
      else go (i + 1) (0xFFFD :: acc)
  in
  go 0 []

let common_cjk =
  [ 0x7684; 0x4E86; 0x662F; 0x6211; 0x4E0D; 0x4EBA; 0x4E2D; 0x6587;
    0x6D4B; 0x8BD5; 0x65E5; 0x672C; 0x8A9E; 0x5728; 0x6709; 0x4E2A;
    0x4E0A; 0x8FD9; 0x4E3A; 0x4E4B; 0x5927; 0x6765; 0x4EE5; 0x4EEC;
    0x65F6; 0x8981; 0x5C31; 0x51FA; 0x4F1A; 0x53EF; 0x4E5F; 0x5BF9;
    0x751F; 0x80FD; 0x800C; 0x5B50; 0x90A3; 0x5F97; 0x65BC; 0x8457;
    0x4E0B; 0x81EA; 0x4E4B; 0x5E74; 0x904E; 0x767C; 0x5F8C; 0x4F5C;
    0x91CC; 0x7528; 0x9053; 0x884C; 0x6240; 0x7136; 0x5BB6; 0x7A2E ]

let decoded_script_score text =
  List.fold_left
    (fun acc cp ->
      acc
      + if cp = 0xFFFD then -20
        else if cp >= 0x3040 && cp <= 0x30FF then 10 (* kana *)
        else if cp >= 0xAC00 && cp <= 0xD7A3 then 8 (* hangul *)
        else if List.mem cp common_cjk then 10
        else if cp >= 0x4E00 && cp <= 0x9FFF then 4
        else if cp >= 0x3400 && cp <= 0x4DBF then 1
        else if cp < 0x80 then 0
        else 1)
    0 (utf8_codepoints text)

let best_multibyte_by_decode bytes candidates =
  List.fold_left
    (fun best (name, score) ->
      if score.errors <> 0 || score.pairs < 2 then best
      else
        match decode_iconv name bytes with
        | None -> best
        | Some text ->
            let quality =
              decoded_script_score text
              + (score.distinctive_trails * 2) + (score.singles * 2)
            in
            (match best with
             | Some (_, best_quality) when best_quality >= quality -> best
             | _ -> Some (name, quality)))
    None candidates

(* ---------- single-byte scoring ---------- *)

(* Letter-frequency weights by script. Common lowercase
   letters score highest; box-drawing, C1 controls, private
   use and rare-script letters are penalized so the right
   code page wins on short shell output. *)
let codepoint_weight cp =
  if cp < 0 then -20
  else if cp < 0x80 then 0
  else if cp >= 0x80 && cp <= 0x9F then -20
  else if cp >= 0x2500 && cp <= 0x25FF then -8 (* box/block *)
  else if cp >= 0xE000 && cp <= 0xF8FF then -20 (* private use *)
  else if cp = 0xFFFD then -20
  else if cp >= 0x430 && cp <= 0x44F then
    (* Cyrillic lowercase: frequency order o e a i n t s r... *)
    (match cp with
     | 0x43E | 0x435 | 0x430 -> 10
     | 0x438 | 0x43D | 0x442 | 0x441 | 0x440 -> 9
     | 0x432 | 0x43B | 0x43A | 0x43C | 0x434 | 0x43F | 0x443 -> 8
     | 0x44F | 0x437 | 0x44B | 0x44C | 0x433 | 0x431 | 0x447 -> 7
     | 0x439 | 0x445 | 0x436 | 0x448 | 0x44E | 0x446 -> 6
     | _ -> 5)
  else if cp >= 0x410 && cp <= 0x42F then 4 (* Cyrillic uppercase *)
  else if cp = 0x451 || cp = 0x401 then 6 (* io *)
  else if cp >= 0x400 && cp <= 0x4FF then 1 (* other Cyrillic *)
  else if cp >= 0x3B1 && cp <= 0x3C9 then 8 (* Greek lowercase *)
  else if cp >= 0x391 && cp <= 0x3A9 then 4
  else if cp >= 0x370 && cp <= 0x3FF then 2
  else if cp >= 0x5D0 && cp <= 0x5EA then 8 (* Hebrew *)
  else if cp >= 0x5B0 && cp <= 0x5FF then 3
  else if cp >= 0x627 && cp <= 0x64A then 8 (* Arabic letters *)
  else if cp >= 0x600 && cp <= 0x6FF then 3
  else if cp >= 0x0E01 && cp <= 0x0E5B then 8 (* Thai *)
  else if cp >= 0xE0 && cp <= 0xFF && cp <> 0xF7 then 8
    (* Latin-1 lowercase letters *)
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then 4
  else if cp >= 0x100 && cp <= 0x17F then 5 (* Latin Extended-A *)
  else if cp >= 0x180 && cp <= 0x24F then 2
  else if cp >= 0x1E00 && cp <= 0x1EFF then 3 (* Vietnamese etc *)
  else if cp >= 0x2010 && cp <= 0x2027 then 3 (* punctuation *)
  else if cp = 0x20AC || cp = 0x2122 then 3
  else if cp >= 0xA0 && cp <= 0xBF then 1
  else 0

let single_byte_score enc bytes =
  List.fold_left
    (fun acc cp -> acc + codepoint_weight cp)
    0
    (codepoints_of_single_byte enc bytes)

(* Preference order breaks ties the way chardetng's priors
   favour the common shell code pages. *)
let single_byte_preference =
  Tables.
    [ Windows_1252; Windows_1251; Ibm866; Windows_1250; Windows_1254;
      Windows_1253; Windows_1255; Windows_1256; Windows_874;
      Windows_1257; Windows_1258; Koi8_r; Koi8_u; Iso_8859_2;
      Iso_8859_15 ]

let detect_single_byte bytes =
  let candidates =
    List.filter
      (fun enc -> List.mem enc Tables.all_single_byte_encodings)
      single_byte_preference
    @ List.filter
        (fun enc -> not (List.mem enc single_byte_preference))
        Tables.all_single_byte_encodings
  in
  match candidates with
  | [] -> Tables.Windows_1252
  | first :: rest ->
      List.fold_left
        (fun best enc ->
          if single_byte_score enc bytes > single_byte_score best bytes
          then enc
          else best)
        first rest

(* ---------- detection ---------- *)

let starts_with bytes prefix =
  let len = String.length prefix in
  String.length bytes >= len && String.sub bytes 0 len = prefix

let detect_encoding bytes =
  if starts_with bytes "\xEF\xBB\xBF" then
    (* encoding_rs BOM sniffing: UTF-8 BOM is consumed *)
    Multibyte "UTF-8"
  else if starts_with bytes "\xFF\xFE" then Utf_16le
  else if starts_with bytes "\xFE\xFF" then Utf_16be
  else if looks_like_windows_1252_punctuation bytes then
    Single_byte Tables.Windows_1252
  else if has_iso_2022_jp_escape bytes then Multibyte "ISO-2022-JP"
  else
    let high_bytes =
      String.fold_left
        (fun acc c -> if Char.code c >= 0x80 then acc + 1 else acc)
        0 bytes
    in
    let candidates = multibyte_candidates bytes in
    let best_multibyte = best_multibyte_by_decode bytes candidates in
    (* Short high-byte runs that read as a coherent
       single-byte script word (CP1251/CP866 Cyrillic in the
       upstream tests) must not be claimed by a multibyte
       candidate whose pairs merely happen to be valid;
       multibyte wins on distinctive trail bytes, kana
       singles, or a longer run. *)
    let single = detect_single_byte bytes in
    let single_quality =
      if high_bytes = 0 then 0
      else single_byte_score single bytes / high_bytes
    in
    match best_multibyte with
    | Some (name, quality)
      when quality > 0
           && high_bytes >= 4
           && List.exists
                (fun (candidate, score) ->
                  candidate = name && score.errors = 0 && score.pairs >= 2
                  && score.pairs * 2 >= high_bytes - 1
                  && (score.distinctive_trails > 0 || score.singles > 0
                      || score.pairs >= 6 || single_quality < 6))
                candidates ->
        Multibyte (if name = "GBK" && has_gb18030_quad bytes then "GB18030" else name)
    | _ -> Single_byte single

(* ---------- bytes_to_string_smart contract ---------- *)

let decode_detected detected bytes =
  match detected with
  | Single_byte enc ->
      let text, had_errors = decode_single_byte enc bytes in
      if had_errors then J.utf8_lossy bytes else text
  | Multibyte "UTF-8" ->
      (* BOM consumed, remainder lossy like encoding_rs *)
      let rest =
        String.sub bytes 3 (String.length bytes - 3)
      in
      J.utf8_lossy rest
  | Multibyte name -> (
      match decode_iconv name bytes with
      | Some text -> text
      | None -> J.utf8_lossy bytes)
  | Utf_16le -> (
      match decode_iconv "UTF-16LE" bytes with
      | Some text ->
          (* strip the decoded BOM *)
          if starts_with text "\xEF\xBB\xBF" then
            String.sub text 3 (String.length text - 3)
          else text
      | None -> J.utf8_lossy bytes)
  | Utf_16be -> (
      match decode_iconv "UTF-16BE" bytes with
      | Some text ->
          if starts_with text "\xEF\xBB\xBF" then
            String.sub text 3 (String.length text - 3)
          else text
      | None -> J.utf8_lossy bytes)

let bytes_to_string_smart bytes =
  if bytes = "" then ""
  else if J.utf8_lossy bytes = bytes then bytes (* valid UTF-8 *)
  else decode_detected (detect_encoding bytes) bytes
