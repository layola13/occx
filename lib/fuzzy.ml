(* fuzzysort 3.1.0 (the version opencode pins) go/single scoring,
   transcribed 1:1 from the algorithm as ported in
   packages/cli-rs/crates/ui/src/fuzzy.rs, which mirrors fuzzysort's
   prepare/algorithm/algorithmSpaces/normalize/denormalize and its
   fastpriorityqueue heap tie order. Strings are compared as UTF-16
   code units, accents folded (Fuzzy_accents), then lowercased.
   Scores handed to [score_fn] are fuzzysort's normalized scores:
   1 is a perfect match, 0 is no match; [threshold] and [limit]
   behave as fuzzysort's options of the same name. *)

let neg = Float.neg_infinity

(* --- UTF-8 decode / encode, JS whitespace, lowercase --- *)

let decode = Tui_util.decode

let codepoints s =
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      let cp, step = decode s i in
      go (i + step) (cp :: acc)
  in
  go 0 []

let encode_cp buf cp =
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
  end

(* JavaScript white space, as \s and String.prototype.trim see it. *)
let is_js_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000 || cp = 0xFEFF

(* String.prototype.toLowerCase / Rust str::to_lowercase: the
   Unicode default case conversion. Every code point whose
   lowercase is a single different code point, as (first, last,
   delta, step) ranges -- a dialog filter typed in lowercase
   must find a title in Armenian, Cherokee, Coptic, Georgian,
   Greek Extended and the rest, not only Latin/Greek/Cyrillic.
   The one multi-code-point mapping is the dotted capital I.
   Contextual final sigma is not reproduced: U+03A3 folds to
   U+03C3 in both needle and title. *)
let lowercase_ranges =
  [|
    (0x41,0x5a,32,1); (0xc0,0xd6,32,1); (0xd8,0xde,32,1); (0x100,0x12e,1,2); (0x132,0x136,1,2);
    (0x139,0x147,1,2); (0x14a,0x176,1,2); (0x178,0x178,-121,1); (0x179,0x17d,1,2); (0x181,0x181,210,1);
    (0x182,0x184,1,2); (0x186,0x186,206,1); (0x187,0x187,1,1); (0x189,0x18a,205,1); (0x18b,0x18b,1,1);
    (0x18e,0x18e,79,1); (0x18f,0x18f,202,1); (0x190,0x190,203,1); (0x191,0x191,1,1); (0x193,0x193,205,1);
    (0x194,0x194,207,1); (0x196,0x196,211,1); (0x197,0x197,209,1); (0x198,0x198,1,1); (0x19c,0x19c,211,1);
    (0x19d,0x19d,213,1); (0x19f,0x19f,214,1); (0x1a0,0x1a4,1,2); (0x1a6,0x1a6,218,1); (0x1a7,0x1a7,1,1);
    (0x1a9,0x1a9,218,1); (0x1ac,0x1ac,1,1); (0x1ae,0x1ae,218,1); (0x1af,0x1af,1,1); (0x1b1,0x1b2,217,1);
    (0x1b3,0x1b5,1,2); (0x1b7,0x1b7,219,1); (0x1b8,0x1b8,1,1); (0x1bc,0x1bc,1,1); (0x1c4,0x1c4,2,1);
    (0x1c5,0x1c5,1,1); (0x1c7,0x1c7,2,1); (0x1c8,0x1c8,1,1); (0x1ca,0x1ca,2,1); (0x1cb,0x1db,1,2);
    (0x1de,0x1ee,1,2); (0x1f1,0x1f1,2,1); (0x1f2,0x1f4,1,2); (0x1f6,0x1f6,-97,1); (0x1f7,0x1f7,-56,1);
    (0x1f8,0x21e,1,2); (0x220,0x220,-130,1); (0x222,0x232,1,2); (0x23a,0x23a,10795,1); (0x23b,0x23b,1,1);
    (0x23d,0x23d,-163,1); (0x23e,0x23e,10792,1); (0x241,0x241,1,1); (0x243,0x243,-195,1); (0x244,0x244,69,1);
    (0x245,0x245,71,1); (0x246,0x24e,1,2); (0x370,0x372,1,2); (0x376,0x376,1,1); (0x37f,0x37f,116,1);
    (0x386,0x386,38,1); (0x388,0x38a,37,1); (0x38c,0x38c,64,1); (0x38e,0x38f,63,1); (0x391,0x3a1,32,1);
    (0x3a3,0x3ab,32,1); (0x3cf,0x3cf,8,1); (0x3d8,0x3ee,1,2); (0x3f4,0x3f4,-60,1); (0x3f7,0x3f7,1,1);
    (0x3f9,0x3f9,-7,1); (0x3fa,0x3fa,1,1); (0x3fd,0x3ff,-130,1); (0x400,0x40f,80,1); (0x410,0x42f,32,1);
    (0x460,0x480,1,2); (0x48a,0x4be,1,2); (0x4c0,0x4c0,15,1); (0x4c1,0x4cd,1,2); (0x4d0,0x52e,1,2);
    (0x531,0x556,48,1); (0x10a0,0x10c5,7264,1); (0x10c7,0x10c7,7264,1); (0x10cd,0x10cd,7264,1); (0x13a0,0x13ef,38864,1);
    (0x13f0,0x13f5,8,1); (0x1c90,0x1cba,-3008,1); (0x1cbd,0x1cbf,-3008,1); (0x1e00,0x1e94,1,2); (0x1e9e,0x1e9e,-7615,1);
    (0x1ea0,0x1efe,1,2); (0x1f08,0x1f0f,-8,1); (0x1f18,0x1f1d,-8,1); (0x1f28,0x1f2f,-8,1); (0x1f38,0x1f3f,-8,1);
    (0x1f48,0x1f4d,-8,1); (0x1f59,0x1f5f,-8,2); (0x1f68,0x1f6f,-8,1); (0x1f88,0x1f8f,-8,1); (0x1f98,0x1f9f,-8,1);
    (0x1fa8,0x1faf,-8,1); (0x1fb8,0x1fb9,-8,1); (0x1fba,0x1fbb,-74,1); (0x1fbc,0x1fbc,-9,1); (0x1fc8,0x1fcb,-86,1);
    (0x1fcc,0x1fcc,-9,1); (0x1fd8,0x1fd9,-8,1); (0x1fda,0x1fdb,-100,1); (0x1fe8,0x1fe9,-8,1); (0x1fea,0x1feb,-112,1);
    (0x1fec,0x1fec,-7,1); (0x1ff8,0x1ff9,-128,1); (0x1ffa,0x1ffb,-126,1); (0x1ffc,0x1ffc,-9,1); (0x2126,0x2126,-7517,1);
    (0x212a,0x212a,-8383,1); (0x212b,0x212b,-8262,1); (0x2132,0x2132,28,1); (0x2160,0x216f,16,1); (0x2183,0x2183,1,1);
    (0x24b6,0x24cf,26,1); (0x2c00,0x2c2f,48,1); (0x2c60,0x2c60,1,1); (0x2c62,0x2c62,-10743,1); (0x2c63,0x2c63,-3814,1);
    (0x2c64,0x2c64,-10727,1); (0x2c67,0x2c6b,1,2); (0x2c6d,0x2c6d,-10780,1); (0x2c6e,0x2c6e,-10749,1); (0x2c6f,0x2c6f,-10783,1);
    (0x2c70,0x2c70,-10782,1); (0x2c72,0x2c72,1,1); (0x2c75,0x2c75,1,1); (0x2c7e,0x2c7f,-10815,1); (0x2c80,0x2ce2,1,2);
    (0x2ceb,0x2ced,1,2); (0x2cf2,0x2cf2,1,1); (0xa640,0xa66c,1,2); (0xa680,0xa69a,1,2); (0xa722,0xa72e,1,2);
    (0xa732,0xa76e,1,2); (0xa779,0xa77b,1,2); (0xa77d,0xa77d,-35332,1); (0xa77e,0xa786,1,2); (0xa78b,0xa78b,1,1);
    (0xa78d,0xa78d,-42280,1); (0xa790,0xa792,1,2); (0xa796,0xa7a8,1,2); (0xa7aa,0xa7aa,-42308,1); (0xa7ab,0xa7ab,-42319,1);
    (0xa7ac,0xa7ac,-42315,1); (0xa7ad,0xa7ad,-42305,1); (0xa7ae,0xa7ae,-42308,1); (0xa7b0,0xa7b0,-42258,1); (0xa7b1,0xa7b1,-42282,1);
    (0xa7b2,0xa7b2,-42261,1); (0xa7b3,0xa7b3,928,1); (0xa7b4,0xa7c2,1,2); (0xa7c4,0xa7c4,-48,1); (0xa7c5,0xa7c5,-42307,1);
    (0xa7c6,0xa7c6,-35384,1); (0xa7c7,0xa7c9,1,2); (0xa7d0,0xa7d0,1,1); (0xa7d6,0xa7d8,1,2); (0xa7f5,0xa7f5,1,1);
    (0xff21,0xff3a,32,1); (0x10400,0x10427,40,1); (0x104b0,0x104d3,40,1); (0x10570,0x1057a,39,1); (0x1057c,0x1058a,39,1);
    (0x1058c,0x10592,39,1); (0x10594,0x10595,39,1); (0x10c80,0x10cb2,64,1); (0x118a0,0x118bf,32,1); (0x16e40,0x16e5f,32,1);
    (0x1e900,0x1e921,34,1);
  |]

let lowercase_cp cp =
  if cp = 0x130 then [ 0x69; 0x307 ]
  else begin
    let rec find lo hi =
      if lo > hi then cp
      else begin
        let mid = (lo + hi) / 2 in
        let first, last, delta, step = lowercase_ranges.(mid) in
        if cp < first then find lo (mid - 1)
        else if cp > last then find (mid + 1) hi
        else if (cp - first) mod step = 0 then cp + delta
        else cp
      end
    in
    [ find 0 (Array.length lowercase_ranges - 1) ]
  end

(* Rust str::to_lowercase / JS toLowerCase are context-sensitive
   for Greek sigma: a word-final capital sigma (U+03A3) lowers to
   U+03C2, elsewhere to U+03C3. Word-final is the Unicode
   Final_Sigma condition: preceded by a cased letter and not
   followed by one, ignoring case-ignorable characters on both
   sides. The dialogs reach it through dialogs/model.rs tier
   (title/provider/search lowercase), dialogs/session_list.rs
   local search, and ui/fuzzy.rs lower_info. *)
let is_cased_cp cp =
  lowercase_cp cp <> [ cp ]
  || Array.exists
       (fun (first, last, delta, step) ->
         let source = cp - delta in
         source >= first && source <= last
         && (source - first) mod step = 0)
       lowercase_ranges
  (* lowercase letters no range maps onto: final sigma, micro
     sign, long s, j with caron, ypogegrammeni, dotless i *)
  || List.mem cp [ 0x3C2; 0xB5; 0x17F; 0x1F0; 0x345; 0x131 ]

let is_case_ignorable_cp cp =
  (* Mn/Me combining marks, Cf format controls, Lm modifier
     letters, and the MidLetter/MidNumLet/Single_Quote word-break
     characters (apostrophe, dot, colon, middle dot, ...) *)
  (cp >= 0x300 && cp <= 0x36F)
  || (cp >= 0x483 && cp <= 0x489)
  || (cp >= 0x591 && cp <= 0x5BD)
  || cp = 0x5BF || (cp >= 0x5C1 && cp <= 0x5C2)
  || (cp >= 0x5C4 && cp <= 0x5C7)
  || (cp >= 0x610 && cp <= 0x61A)
  || (cp >= 0x64B && cp <= 0x65F)
  || cp = 0x670 || (cp >= 0x6D6 && cp <= 0x6DC)
  || (cp >= 0x6DF && cp <= 0x6E4)
  || (cp >= 0x6E7 && cp <= 0x6E8)
  || (cp >= 0x6EA && cp <= 0x6ED)
  || (cp >= 0x1AB0 && cp <= 0x1AFF)
  || (cp >= 0x1DC0 && cp <= 0x1DFF)
  || (cp >= 0x20D0 && cp <= 0x20FF)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || (cp >= 0xFE20 && cp <= 0xFE2F)
  || cp = 0xAD || (cp >= 0x600 && cp <= 0x605) || cp = 0x61C
  || cp = 0x6DD || cp = 0x70F || (cp >= 0x890 && cp <= 0x891)
  || cp = 0x8E2 || cp = 0x180E
  || (cp >= 0x200B && cp <= 0x200F)
  || (cp >= 0x202A && cp <= 0x202E)
  || (cp >= 0x2060 && cp <= 0x2064)
  || (cp >= 0x2066 && cp <= 0x206F)
  || cp = 0xFEFF || (cp >= 0xFFF9 && cp <= 0xFFFB)
  || (cp >= 0x2B0 && cp <= 0x2C1)
  || (cp >= 0x2C6 && cp <= 0x2D1)
  || (cp >= 0x2E0 && cp <= 0x2E4)
  || cp = 0x2EC || cp = 0x2EE
  || List.mem cp
       [
         0x27; 0x2E; 0x3A; 0xB7; 0x387; 0x2BC; 0x2019; 0x2024;
         0xFE52; 0xFF07; 0xFF0E; 0xFF1A;
       ]

let lowercase_cps cps =
  if not (List.mem 0x3A3 cps) then List.concat_map lowercase_cp cps
  else begin
    let arr = Array.of_list cps in
    let count = Array.length arr in
    let cased_before index =
      let rec go at =
        if at < 0 then false
        else if is_case_ignorable_cp arr.(at) then go (at - 1)
        else is_cased_cp arr.(at)
      in
      go (index - 1)
    in
    let cased_after index =
      let rec go at =
        if at >= count then false
        else if is_case_ignorable_cp arr.(at) then go (at + 1)
        else is_cased_cp arr.(at)
      in
      go (index + 1)
    in
    List.concat
      (List.mapi
         (fun index cp ->
           if cp = 0x3A3 && cased_before index
              && not (cased_after index)
           then [ 0x3C2 ]
           else lowercase_cp cp)
         cps)
  end

(* Rust char::to_uppercase, for dialogs/model.rs modality: the
   full mappings that expand or have no lowercase counterpart,
   else the smallest code point whose lowercase is this one
   (so the digraphs take their all-caps form, not titlecase). *)
let uppercase_cp cp =
  match cp with
  | 0xDF -> [ 0x53; 0x53 ] (* sharp s -> SS *)
  | 0x3C2 -> [ 0x3A3 ] (* final sigma *)
  | 0xB5 -> [ 0x39C ] (* micro sign -> Mu *)
  | 0x17F -> [ 0x53 ] (* long s *)
  | 0x131 -> [ 0x49 ] (* dotless i *)
  | 0x1F0 -> [ 0x4A; 0x30C ] (* j with caron *)
  | 0x345 -> [ 0x399 ] (* ypogegrammeni *)
  | 0x390 -> [ 0x3AA; 0x301; 0x399 ]
  | 0x3B0 -> [ 0x3AB; 0x301; 0x3A5 ]
  | 0x587 -> [ 0x535; 0x552 ] (* Armenian ech-yiwn *)
  | 0x149 -> [ 0x2BC; 0x4E ] (* n preceded by apostrophe *)
  | 0x1E9B -> [ 0x1E60 ] (* long s with dot above *)
  | 0xFB00 -> [ 0x46; 0x46 ]
  | 0xFB01 -> [ 0x46; 0x49 ]
  | 0xFB02 -> [ 0x46; 0x4C ]
  | 0xFB03 -> [ 0x46; 0x46; 0x49 ]
  | 0xFB04 -> [ 0x46; 0x46; 0x4C ]
  | 0xFB05 | 0xFB06 -> [ 0x53; 0x54 ]
  | _ ->
      let best = ref None in
      Array.iter
        (fun (first, last, delta, step) ->
          let source = cp - delta in
          if
            source >= first && source <= last
            && (source - first) mod step = 0
          then
            match !best with
            | Some kept when kept <= source -> ()
            | _ -> best := Some source)
        lowercase_ranges;
      (match !best with Some source -> [ source ] | None -> [ cp ])

let remove_accents s =
  if String.for_all (fun c -> Char.code c < 0x80) s then s
  else begin
    let buf = Buffer.create (String.length s) in
    List.iter
      (fun cp ->
        let rec find lo hi =
          if lo > hi then None
          else
            let mid = (lo + hi) / 2 in
            let key, value = Fuzzy_accents.fold.(mid) in
            if cp = key then Some value
            else if cp < key then find lo (mid - 1)
            else find (mid + 1) hi
        in
        match find 0 (Array.length Fuzzy_accents.fold - 1) with
        | Some folded -> Buffer.add_string buf folded
        | None -> encode_cp buf cp)
      (codepoints s);
    Buffer.contents buf
  end

let utf16_units cps =
  let units = ref [] in
  List.iter
    (fun cp ->
      if cp < 0x10000 then units := cp :: !units
      else begin
        let v = cp - 0x10000 in
        units := (0xDC00 lor (v land 0x3FF)) :: (0xD800 lor (v lsr 10)) :: !units
      end)
    cps;
  Array.of_list (List.rev !units)

let lower_units text =
  (* ui/fuzzy.rs lower_info: remove_accents(text).to_lowercase(),
     a whole-string lowercase, final sigma included *)
  remove_accents text |> codepoints |> lowercase_cps |> utf16_units

let lower_info text =
  let lower = lower_units text in
  let bitflags = ref 0 in
  let space = ref false in
  Array.iter
    (fun code ->
      if code = 32 then space := true
      else begin
        let bit =
          if code >= 97 && code <= 122 then code - 97
          else if code >= 48 && code <= 57 then 26
          else if code <= 127 then 30
          else 31
        in
        bitflags := !bitflags lor (1 lsl bit)
      end)
    lower;
  (lower, !bitflags, !space)

type search = {
  lower : int array;
  bitflags : int;
  contains_space : bool;
  spaces : search list;
}

type prepared = { lower : int array; bitflags : int; next : int array }

let trim_js s =
  let cps = codepoints s in
  let rec drop = function
    | cp :: rest when is_js_whitespace cp -> drop rest
    | rest -> rest
  in
  let kept = drop cps |> List.rev |> drop |> List.rev in
  let buf = Buffer.create (String.length s) in
  List.iter (encode_cp buf) kept;
  Buffer.contents buf

(* JS s.replace(/\s+/g, " "): every run of JS whitespace becomes
   one space, leading/trailing runs included. *)
let collapse_js_whitespace s =
  let buf = Buffer.create (String.length s) in
  let in_run = ref false in
  List.iter
    (fun cp ->
      if is_js_whitespace cp then begin
        if not !in_run then Buffer.add_char buf ' ';
        in_run := true
      end
      else begin
        encode_cp buf cp;
        in_run := false
      end)
    (codepoints s);
  Buffer.contents buf

(* Rust char::is_whitespace (the Unicode White_Space property):
   JS whitespace except U+FEFF, plus U+0085. The cli-rs dialogs
   trim and split with it (str::trim / split_whitespace). *)
let is_rust_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D)
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

let trim_rust s =
  let cps = codepoints s in
  let rec drop = function
    | cp :: rest when is_rust_whitespace cp -> drop rest
    | rest -> rest
  in
  let kept = drop cps |> List.rev |> drop |> List.rev in
  let buf = Buffer.create (String.length s) in
  List.iter (encode_cp buf) kept;
  Buffer.contents buf

let split_rust_whitespace s =
  let buf = Buffer.create 16 in
  let words = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      words := Buffer.contents buf :: !words;
      Buffer.clear buf
    end
  in
  List.iter
    (fun cp -> if is_rust_whitespace cp then flush () else encode_cp buf cp)
    (codepoints s);
  flush ();
  List.rev !words

let split_js_whitespace s =
  let buf = Buffer.create 16 in
  let words = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      words := Buffer.contents buf :: !words;
      Buffer.clear buf
    end
  in
  List.iter
    (fun cp -> if is_js_whitespace cp then flush () else encode_cp buf cp)
    (codepoints s);
  flush ();
  List.rev !words

let prepare_search text : search =
  let text = trim_js text in
  let lower, bitflags, contains_space = lower_info text in
  let spaces =
    if not contains_space then []
    else begin
      let seen = ref [] in
      split_js_whitespace text
      |> List.filter_map (fun word ->
             if word = "" || List.mem word !seen then None
             else begin
               seen := word :: !seen;
               Some
                 {
                   lower = lower_units word;
                   bitflags = 0;
                   contains_space = false;
                   spaces = [];
                 }
             end)
    end
  in
  { lower; bitflags; contains_space; spaces }

let next_beginnings target =
  let codes = remove_accents target |> codepoints |> utf16_units in
  let beginnings = ref [] in
  let was_upper = ref false in
  let was_alnum = ref false in
  Array.iteri
    (fun i code ->
      let upper = code >= 65 && code <= 90 in
      let alnum =
        upper || (code >= 97 && code <= 122) || (code >= 48 && code <= 57)
      in
      if (upper && not !was_upper) || (not !was_alnum) || not alnum then
        beginnings := i :: !beginnings;
      was_upper := upper;
      was_alnum := alnum)
    codes;
  let beginnings = Array.of_list (List.rev !beginnings) in
  let len = Array.length codes in
  let next = Array.make len 0 in
  let last_i = ref 0 in
  let last () =
    if !last_i < Array.length beginnings then Some beginnings.(!last_i)
    else None
  in
  (* fuzzysort: last starts at beginnings[0], last_i at 0, and the
     first slot already advances past it. *)
  let current = ref (last ()) in
  for i = 0 to len - 1 do
    match !current with
    | Some l when l > i -> next.(i) <- l
    | _ ->
        incr last_i;
        current := last ();
        next.(i) <- Option.value !current ~default:len
  done;
  next

let prepare target =
  let lower, bitflags, _ = lower_info target in
  { lower; bitflags; next = next_beginnings target }

let find_sub haystack needle from =
  let h = Array.length haystack and n = Array.length needle in
  if n = 0 then Some (min from h)
  else begin
    let rec go i =
      if i > h - n then None
      else begin
        let rec eq j = j = n || (haystack.(i + j) = needle.(j) && eq (j + 1)) in
        if eq 0 then Some i else go (i + 1)
      end
    in
    go from
  end

(* algorithm: score of one search against one target, plus the match
   indexes it scored. *)
let single search codes next =
  let search_len = Array.length search in
  let target_len = Array.length codes in
  if search_len = 0 || target_len = 0 then None
  else begin
    let simple = Array.make search_len 0 in
    let rec scan search_i target_i =
      if target_i >= target_len then false
      else if search.(search_i) = codes.(target_i) then begin
        simple.(search_i) <- target_i;
        if search_i + 1 = search_len then true
        else scan (search_i + 1) (target_i + 1)
      end
      else scan search_i (target_i + 1)
    in
    if not (scan 0 0) then None
    else begin
      let strict = Array.make search_len 0 in
      let success = ref false in
      let search_i = ref 0 in
      let target_i = ref (if simple.(0) = 0 then 0 else next.(simple.(0) - 1)) in
      let backtracks = ref 0 in
      if !target_i <> target_len then begin
        let stop = ref false in
        while not !stop do
          if !target_i >= target_len then begin
            if !search_i = 0 then stop := true
            else begin
              incr backtracks;
              if !backtracks > 200 then stop := true
              else begin
                decr search_i;
                target_i := next.(strict.(!search_i))
              end
            end
          end
          else if search.(!search_i) = codes.(!target_i) then begin
            strict.(!search_i) <- !target_i;
            incr search_i;
            if !search_i = search_len then begin
              success := true;
              stop := true
            end
            else incr target_i
          end
          else target_i := next.(!target_i)
        done
      end;
      let substring =
        ref (if search_len <= 1 then None else find_sub codes search simple.(0))
      in
      let substring_beginning =
        ref
          (match !substring with
           | Some i -> i = 0 || next.(i - 1) = i
           | None -> false)
      in
      (match !substring with
       | Some found when not !substring_beginning ->
           let i = ref 0 in
           let searching = ref true in
           while !searching && !i < Array.length next do
             if
               !i > found
               && (let rec eq s =
                     s = search_len
                     || (!i + s < target_len
                         && codes.(!i + s) = search.(s)
                         && eq (s + 1))
                   in
                   eq 0)
             then begin
               substring := Some !i;
               substring_beginning := true;
               searching := false
             end
             else i := next.(!i)
           done
       | _ -> ());
      let is_substring = Option.is_some !substring in
      let score_of matches =
        let score = ref 0.0 in
        let groups = ref 0.0 in
        for i = 1 to search_len - 1 do
          if matches.(i) - matches.(i - 1) <> 1 then begin
            score := !score -. float_of_int matches.(i);
            groups := !groups +. 1.0
          end
        done;
        let unmatched =
          float_of_int (matches.(search_len - 1) - matches.(0) - (search_len - 1))
        in
        score := !score -. ((12.0 +. unmatched) *. !groups);
        if matches.(0) <> 0 then
          score := !score -. (float_of_int (matches.(0) * matches.(0)) *. 0.2);
        if not !success then score := !score *. 1000.0
        else begin
          let unique = ref 1 in
          let i = ref next.(0) in
          while !i < target_len do
            incr unique;
            i := next.(!i)
          done;
          if !unique > 24 then
            score := !score *. (float_of_int (!unique - 24) *. 10.0)
        end;
        let longer = float_of_int (target_len - search_len) /. 2.0 in
        score := !score -. longer;
        let bonus = 1.0 +. float_of_int (search_len * search_len) in
        if is_substring then score := !score /. bonus;
        if !substring_beginning then score := !score /. bonus;
        !score -. longer
      in
      let best =
        match (!success, !substring) with
        | false, Some start -> Array.init search_len (fun i -> start + i)
        | false, None -> simple
        | true, Some start when !substring_beginning ->
            Array.init search_len (fun i -> start + i)
        | true, _ -> strict
      in
      Some (score_of best, best)
    end
  end

(* algorithmSpaces; only the score is kept. *)
let spaces (search : search) (target : prepared) partial_match partial =
  let count = List.length search.spaces in
  let moved = ref None in
  let score = ref 0.0 in
  let first_seen = ref 0 in
  let any = ref false in
  let failed = ref false in
  List.iteri
    (fun i (word : search) ->
      if not !failed then begin
        partial.(i) <- neg;
        let next =
          match !moved with Some m -> m | None -> target.next
        in
        match single word.lower target.lower next with
        | None -> if not partial_match then failed := true
        | Some (result, indexes) ->
            any := true;
            if
              i <> count - 1
              && (let rec consecutive j =
                    j >= Array.length indexes
                    || (indexes.(j) - indexes.(j - 1) = 1 && consecutive (j + 1))
                  in
                  consecutive 1)
            then begin
              let beginning = indexes.(Array.length indexes - 1) + 1 in
              let m =
                match !moved with
                | Some m -> m
                | None ->
                    let m = Array.copy target.next in
                    moved := Some m;
                    m
              in
              let replace = m.(beginning - 1) in
              let at = ref (beginning - 1) in
              while !at >= 0 && m.(!at) = replace do
                m.(!at) <- beginning;
                decr at
              done
            end;
            score := !score +. (result /. float_of_int count);
            partial.(i) <- result /. float_of_int count;
            if indexes.(0) < !first_seen then
              score :=
                !score -. (float_of_int (!first_seen - indexes.(0)) *. 2.0);
            first_seen := indexes.(0)
      end)
    search.spaces;
  if !failed then None
  else if partial_match && not !any then None
  else
    match single search.lower target.lower target.next with
    | Some (whole, _) when whole > !score ->
        if partial_match then
          Array.iteri
            (fun i _ -> partial.(i) <- whole /. float_of_int count)
            partial;
        Some whole
    | _ -> Some !score

let algorithm (search : search) target allow_spaces partial_match partial =
  if (not allow_spaces) && search.contains_space then
    spaces search target partial_match partial
  else
    match single search.lower target.lower target.next with
    | Some (score, _) -> Some score
    | None -> None

let normalize score =
  if score = neg then 0.0
  else if score > 1.0 then score
  else Float.exp ((((-.score +. 1.0) ** 0.04307) -. 1.0) *. -2.0)

let denormalize score =
  if score = 0.0 then neg
  else if score > 1.0 then score
  else 1.0 -. (((log score /. -2.0) +. 1.0) ** (1.0 /. 0.04307))

(* fastpriorityqueue as fuzzysort hacks it: a min-heap on the score,
   polled in this exact order, ties included. *)
type heap = { mutable items : (float * int) array; mutable len : int }

let heap_create () = { items = Array.make 16 (0.0, 0); len = 0 }

let heap_sift heap =
  let o = heap.len in
  let a = ref 0 in
  let v = heap.items.(0) in
  let c = ref 1 in
  while !c < o do
    let s = !c + 1 in
    a := !c;
    if s < o && fst heap.items.(s) < fst heap.items.(!c) then a := s;
    heap.items.((!a - 1) lsr 1) <- heap.items.(!a);
    c := 1 + (!a lsl 1)
  done;
  let rec up () =
    if !a > 0 then begin
      let f = (!a - 1) lsr 1 in
      if fst v < fst heap.items.(f) then begin
        heap.items.(!a) <- heap.items.(f);
        a := f;
        up ()
      end
    end
  in
  up ();
  heap.items.(!a) <- v

let heap_add heap item =
  if Array.length heap.items <= heap.len then begin
    let grown = Array.make (max 16 (2 * Array.length heap.items)) (0.0, 0) in
    Array.blit heap.items 0 grown 0 heap.len;
    heap.items <- grown
  end;
  let a = ref heap.len in
  heap.len <- heap.len + 1;
  let rec up () =
    if !a > 0 then begin
      let parent = (!a - 1) lsr 1 in
      if fst item < fst heap.items.(parent) then begin
        heap.items.(!a) <- heap.items.(parent);
        a := parent;
        up ()
      end
    end
  in
  up ();
  heap.items.(!a) <- item

let heap_poll heap =
  if heap.len = 0 then None
  else begin
    let top = heap.items.(0) in
    heap.len <- heap.len - 1;
    heap.items.(0) <- heap.items.(heap.len);
    heap_sift heap;
    Some top
  end

(* fuzzysort.go: [keys] gives each target's searchable strings
   (empty/missing keys match nothing), [score_fn] receives the
   per-key normalized scores, fuzzysort's own normalized score for
   the target (best key, with a bonus for matching several), and
   the target index. Returns matching indexes, best first. *)
let go ?(threshold = 0.0) ?(limit = max_int) ~keys ~score_fn search targets =
  if search = "" then []
  else begin
    let search = prepare_search search in
    let threshold = denormalize threshold in
    let heap = heap_create () in
    let partial = Array.make (List.length search.spaces) neg in
    let best = Array.make (List.length search.spaces) neg in
    List.iteri
      (fun index target ->
        let prepared =
          keys target
          |> List.map (function
               | Some key when key <> "" -> Some (prepare key)
               | _ -> None)
        in
        let bitflags =
          List.fold_left
            (fun flags -> function
              | Some (p : prepared) -> flags lor p.bitflags
              | None -> flags)
            0 prepared
        in
        if search.bitflags land bitflags = search.bitflags then begin
          Array.fill best 0 (Array.length best) neg;
          let results = Array.make (List.length prepared) neg in
          List.iteri
            (fun key target ->
              match target with
              | None -> ()
              | Some target -> (
                  match
                    algorithm search target false search.contains_space partial
                  with
                  | None -> ()
                  | Some result ->
                      results.(key) <- result;
                      if search.contains_space then
                        for i = 0 to Array.length best - 1 do
                          if partial.(i) > -1000.0 && best.(i) > neg then begin
                            let tmp = (best.(i) +. partial.(i)) /. 4.0 in
                            if tmp > best.(i) then best.(i) <- tmp
                          end;
                          if partial.(i) > best.(i) then best.(i) <- partial.(i)
                        done))
            prepared;
          let matched =
            if search.contains_space then
              not (Array.exists (fun s -> s = neg) best)
            else not (Array.for_all (fun s -> s = neg) results)
          in
          if matched then begin
            let combined =
              if search.contains_space then
                Array.fold_left ( +. ) 0.0 best
              else
                Array.fold_left
                  (fun combined result ->
                    let bonus =
                      if result > -1000.0 && combined > neg then
                        max ((combined +. result) /. 4.0) combined
                      else combined
                    in
                    max bonus result)
                  neg results
            in
            let normalized = Array.map normalize results in
            let total =
              score_fn (Array.to_list normalized) (normalize combined) index
            in
            if total <> 0.0 && not (Float.is_nan total) then begin
              let total = denormalize total in
              if total >= threshold then begin
                if heap.len < limit then heap_add heap (total, index)
                else if limit > 0 && total > fst heap.items.(0) then begin
                  heap.items.(0) <- (total, index);
                  heap_sift heap
                end
              end
            end
          end
        end)
      targets;
    let out = Array.make heap.len 0 in
    for slot = Array.length out - 1 downto 0 do
      match heap_poll heap with
      | Some (_, index) -> out.(slot) <- index
      | None -> ()
    done;
    Array.to_list out
  end

(* fuzzysort.single: normalized score of one search in one target. *)
let single_score search target =
  if search = "" || target = "" then None
  else begin
    let search = prepare_search search in
    let partial = Array.make (List.length search.spaces) neg in
    match algorithm search (prepare target) false false partial with
    | Some score -> Some (normalize score)
    | None -> None
  end

(* a.localeCompare(b) for the root locale, as Bun's ICU orders
   ASCII: punctuation and symbols first in ICU's order, then
   digits, then letters without regard to case; ties go to
   lowercase first, then to code points. Other characters sort
   after letters by code point. Transcribed from
   packages/cli-rs/crates/api-types/src/js.rs locale_compare. *)
let locale_symbols = " _-,;:!?.'\"()[]{}@*/\\&#%`^+<=>|~$"

let locale_primary cp =
  let rec find i =
    if i >= String.length locale_symbols then None
    else if Char.code locale_symbols.[i] = cp then Some i
    else find (i + 1)
  in
  match find 0 with
  | Some index -> (0, index)
  | None ->
      if cp >= 0x30 && cp <= 0x39 then (1, cp)
      else if cp >= 0x41 && cp <= 0x5A then (2, cp + 32)
      else if cp >= 0x61 && cp <= 0x7A then (2, cp)
      else (3, cp)

let is_uppercase_cp cp =
  (cp >= 0x41 && cp <= 0x5A)
  || (cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7)
  || (cp >= 0x391 && cp <= 0x3AB && cp <> 0x3A2)
  || (cp >= 0x410 && cp <= 0x42F)

let rec compare_lists compare a b =
  match (a, b) with
  | [], [] -> 0
  | [], _ -> -1
  | _, [] -> 1
  | x :: xs, y :: ys ->
      let c = compare x y in
      if c <> 0 then c else compare_lists compare xs ys

let locale_compare a b =
  let a_cps = codepoints a and b_cps = codepoints b in
  let primary =
    compare_lists
      (fun (a1, a2) (b1, b2) ->
        let c = compare a1 b1 in
        if c <> 0 then c else compare a2 b2)
      (List.map locale_primary a_cps)
      (List.map locale_primary b_cps)
  in
  if primary <> 0 then primary
  else begin
    let case =
      compare_lists compare
        (List.map is_uppercase_cp a_cps)
        (List.map is_uppercase_cp b_cps)
    in
    if case <> 0 then case else String.compare a b
  end

(* Rust str::to_lowercase, via lowercase_cp, with the
   context-sensitive final sigma *)
let lowercase_string s =
  let buf = Buffer.create (String.length s) in
  s |> codepoints |> lowercase_cps |> List.iter (encode_cp buf);
  Buffer.contents buf

(* dialogs/theme_list.rs + dialogs/settings.rs values(): theme
   names sort_by_key(|name| name.to_lowercase()) -- a stable
   sort on the lowercased name, so "a-b" precedes "a_b" and
   equal-fold names keep registry order (not localeCompare). *)
let sort_lowercase names =
  List.stable_sort
    (fun a b -> String.compare (lowercase_string a) (lowercase_string b))
    names

(* localeCompare with sensitivity "base": only base letters count,
   case and accents ignored. *)
let locale_compare_base a b =
  let fold s =
    remove_accents s |> codepoints |> List.concat_map lowercase_cp
    |> List.map locale_primary
  in
  compare_lists
    (fun (a1, a2) (b1, b2) ->
      let c = compare a1 b1 in
      if c <> 0 then c else compare a2 b2)
    (fold a) (fold b)
