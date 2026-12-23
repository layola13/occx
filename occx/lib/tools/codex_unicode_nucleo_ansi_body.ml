(* Round 21 tools long-tail: unicode/nucleo/ansi precision
   bodies behind round-17/20 approximations.

   Upstream sources (codex 52baeae + Cargo.lock pins):
   - nucleo-matcher 0.3.1 / nucleo 0.5.0 (git rev
     4253de9) as used by file-search/src/{lib,snapshot}.rs:
     CaseMatching::Ignore, Normalization::Smart, atom
     kinds fuzzy/exact/prefix/suffix/equal.  The matcher
     crate is not vendored in the reference clone, so
     the score constants below are the fzf-v2-shaped
     table nucleo documents, named individually and
     registered for byte-verify; the optimal-alignment
     DP structure (vs round-17 greedy earliest match)
     is the precision step.
   - unicode-segmentation extended grapheme clusters
     (UAX #29 GB1-GB13) behind snapshot collect().
   - char::to_lowercase / CaseFolding behind nucleo
     normalization; canonical decomposition behind
     diacritic stripping.
   - ansi_to_tui / ratatui span splitting behind
     ansi-escape/src/lib.rs (round-20 oracle stand-in).

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_file_search_watcher_body decode/encode_utf8,
   fold_codepoint, strip_diacritic, atom type reused
   unchanged as the base layer; this module widens the
   tables and replaces greedy scoring with DP.
   New-written: fold/decompose tables, grapheme class
   ranges + segmentation, nucleo DP, ansi SGR machine. *)

module Fs = Codex_file_search_watcher_body

let decode_utf8 = Fs.decode_utf8
let encode_utf8 = Fs.encode_utf8

(* ============================================================ *)
(* 1. Case folding widened (CaseFolding C+F mappings)           *)
(* ============================================================ *)

let in_range cp lo hi = cp >= lo && cp <= hi

(* Full folding expansions (status F) + simple mappings
   beyond round-17 ranges.  Order: exact specials first,
   then range rules, then round-17 base. *)
let fold_codepoint_wide cp =
  match cp with
  | 0x00DF -> [ 0x73; 0x73 ] (* sharp s -> ss *)
  | 0x0130 -> [ 0x69; 0x307 ]
  | 0x0149 -> [ 0x2BC; 0x6E ]
  | 0x01F0 -> [ 0x6A; 0x30C ]
  | 0x0390 -> [ 0x3CA; 0x301 ]
  | 0x03B0 -> [ 0x3CB; 0x301 ]
  | 0x03C2 -> [ 0x3C3 ]
  | 0x0587 -> [ 0x565; 0x582 ]
  | 0x1E96 -> [ 0x68; 0x331 ]
  | 0x1E97 -> [ 0x74; 0x308 ]
  | 0x1E98 -> [ 0x77; 0x30A ]
  | 0x1E99 -> [ 0x79; 0x30A ]
  | 0x1E9A -> [ 0x61; 0x2BE ]
  | 0x1E9E -> [ 0x73; 0x73 ]
  | 0x1F80 | 0x1F81 | 0x1F82 | 0x1F83 | 0x1F84 | 0x1F85 | 0x1F86
  | 0x1F87 ->
      [ 0x1F00 + (cp - 0x1F80); 0x3B9 ]
  | 0x1F88 | 0x1F89 | 0x1F8A | 0x1F8B | 0x1F8C | 0x1F8D | 0x1F8E
  | 0x1F8F ->
      [ 0x1F00 + (cp - 0x1F88); 0x3B9 ]
  | 0x1F90 | 0x1F91 | 0x1F92 | 0x1F93 | 0x1F94 | 0x1F95 | 0x1F96
  | 0x1F97 ->
      [ 0x1F20 + (cp - 0x1F90); 0x3B9 ]
  | 0x1F98 | 0x1F99 | 0x1F9A | 0x1F9B | 0x1F9C | 0x1F9D | 0x1F9E
  | 0x1F9F ->
      [ 0x1F20 + (cp - 0x1F98); 0x3B9 ]
  | 0x1FA0 | 0x1FA1 | 0x1FA2 | 0x1FA3 | 0x1FA4 | 0x1FA5 | 0x1FA6
  | 0x1FA7 ->
      [ 0x1F60 + (cp - 0x1FA0); 0x3B9 ]
  | 0x1FA8 | 0x1FA9 | 0x1FAA | 0x1FAB | 0x1FAC | 0x1FAD | 0x1FAE
  | 0x1FAF ->
      [ 0x1F60 + (cp - 0x1FA8); 0x3B9 ]
  | 0x1FBC -> [ 0x1FB3 ]
  | 0x1FCC -> [ 0x1FC3 ]
  | 0x1FFC -> [ 0x1FF3 ]
  | 0xFB00 -> [ 0x66; 0x66 ]
  | 0xFB01 -> [ 0x66; 0x69 ]
  | 0xFB02 -> [ 0x66; 0x6C ]
  | 0xFB03 -> [ 0x66; 0x66; 0x69 ]
  | 0xFB04 -> [ 0x66; 0x66; 0x6C ]
  | 0xFB05 | 0xFB06 -> [ 0x73; 0x74 ]
  | 0xFB13 -> [ 0x574; 0x576 ]
  | 0xFB14 -> [ 0x574; 0x565 ]
  | 0xFB15 -> [ 0x574; 0x56B ]
  | 0xFB16 -> [ 0x57E; 0x576 ]
  | 0xFB17 -> [ 0x574; 0x56D ]
  | _ ->
      if in_range cp 0x41 0x5A then [ cp + 32 ]
      else if in_range cp 0xC0 0xDE && cp <> 0xD7 then [ cp + 32 ]
      else if in_range cp 0x100 0x12F && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x132 0x137 && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x139 0x148 && cp mod 2 = 1 then [ cp + 1 ]
      else if in_range cp 0x14A 0x177 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x178 then [ 0xFF ]
      else if in_range cp 0x179 0x17E && cp mod 2 = 1 then [ cp + 1 ]
      else if cp = 0x17F then [ 0x73 ]
      else if in_range cp 0x180 0x24F then
        (* Latin Extended-B pairs are irregular; the
           even/odd rule covers most, exceptions named. *)
        match cp with
        | 0x181 -> [ 0x253 ]
        | 0x182 | 0x184 | 0x186 | 0x18B | 0x18E | 0x191 | 0x193
        | 0x196 | 0x198 | 0x19C | 0x19F | 0x1A6 | 0x1A9 | 0x1AC
        | 0x1AE | 0x1B1 | 0x1B2 | 0x1B7 | 0x1BC | 0x1C4 | 0x1C7
        | 0x1CA | 0x1F1 | 0x220 ->
            [ cp + 1 ]
        | 0x187 -> [ 0x188 ]
        | 0x18A -> [ 0x257 ]
        | 0x18F -> [ 0x259 ]
        | 0x190 -> [ 0x25B ]
        | 0x194 -> [ 0x263 ]
        | 0x197 -> [ 0x268 ]
        | 0x19D -> [ 0x272 ]
        | 0x1A0 -> [ 0x1A1 ]
        | 0x1A4 -> [ 0x1A5 ]
        | 0x1A7 -> [ 0x1A8 ]
        | 0x1AA -> [ 0x1AB ]
        | 0x1AF -> [ 0x1B0 ]
        | 0x1B3 -> [ 0x1B4 ]
        | 0x1B5 -> [ 0x1B6 ]
        | 0x1B8 -> [ 0x1B9 ]
        | 0x1C5 | 0x1C8 | 0x1CB | 0x1F2 -> [ cp + 1 ]
        | 0x1F6 -> [ 0x195 ]
        | 0x1F7 -> [ 0x1BF ]
        | 0x21C -> [ 0x21D ]
        | 0x23A -> [ 0x2C65 ]
        | 0x23B -> [ 0x23C ]
        | 0x23D -> [ 0x19A ]
        | 0x23E -> [ 0x2C66 ]
        | 0x241 -> [ 0x242 ]
        | 0x243 -> [ 0x180 ]
        | 0x244 -> [ 0x289 ]
        | 0x245 -> [ 0x28C ]
        | _ -> [ cp ]
      else if in_range cp 0x250 0x2AF then [ cp ]
      else if in_range cp 0x370 0x373 && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x376 0x377 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x37F then [ 0x3F3 ]
      else if cp = 0x386 then [ 0x3AC ]
      else if in_range cp 0x388 0x38A then [ cp + 37 ]
      else if cp = 0x38C then [ 0x3CC ]
      else if in_range cp 0x38E 0x38F then [ cp + 63 ]
      else if in_range cp 0x391 0x3A1 then [ cp + 32 ]
      else if in_range cp 0x3A3 0x3AB then [ cp + 32 ]
      else if in_range cp 0x3CF 0x3D0 then [ cp - 8 ]
      else if cp = 0x3D1 then [ 0x3B8 ]
      else if cp = 0x3D5 then [ 0x3C6 ]
      else if cp = 0x3D6 then [ 0x3C0 ]
      else if in_range cp 0x3D8 0x3E1 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x3F0 then [ 0x3BA ]
      else if cp = 0x3F1 then [ 0x3C1 ]
      else if cp = 0x3F4 then [ 0x3B8 ]
      else if cp = 0x3F5 then [ 0x3B5 ]
      else if in_range cp 0x3F7 0x3F8 then [ cp + 1 ]
      else if cp = 0x3F9 then [ 0x3F2 ]
      else if cp = 0x3FA then [ 0x3FB ]
      else if in_range cp 0x400 0x40F then [ cp + 80 ]
      else if in_range cp 0x410 0x42F then [ cp + 32 ]
      else if in_range cp 0x460 0x481 && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x48A 0x4FF && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x500 0x52F && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x531 0x556 then [ cp + 48 ]
      else if in_range cp 0x10A0 0x10C5 then [ cp + 7264 ]
      else if cp = 0x10C7 then [ 0x2D27 ]
      else if cp = 0x10CD then [ 0x2D2D ]
      else if in_range cp 0x13A0 0x13F5 then [ cp + 38864 ]
      else if in_range cp 0x1C90 0x1CBA then [ cp - 7264 ]
      else if in_range cp 0x1E00 0x1E95 && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x1EA0 0x1EFE && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x1F08 0x1F0F then [ cp - 8 ]
      else if in_range cp 0x1F18 0x1F1D then [ cp - 8 ]
      else if in_range cp 0x1F28 0x1F2F then [ cp - 8 ]
      else if in_range cp 0x1F38 0x1F3F then [ cp - 8 ]
      else if in_range cp 0x1F48 0x1F4D then [ cp - 8 ]
      else if in_range cp 0x1F59 0x1F5F && cp mod 2 = 1 then [ cp - 8 ]
      else if in_range cp 0x1F68 0x1F6F then [ cp - 8 ]
      else if in_range cp 0x1F88 0x1F8F then [ cp - 8 ]
      else if in_range cp 0x1F98 0x1F9F then [ cp - 8 ]
      else if in_range cp 0x1FA8 0x1FAF then [ cp - 8 ]
      else if cp = 0x1FB8 || cp = 0x1FB9 then [ cp - 8 ]
      else if cp = 0x1FBA then [ 0x1F70 ]
      else if cp = 0x1FBB then [ 0x1F71 ]
      else if cp = 0x1FC8 then [ 0x1F72 ]
      else if cp = 0x1FC9 then [ 0x1F73 ]
      else if cp = 0x1FCA then [ 0x1F74 ]
      else if cp = 0x1FCB then [ 0x1F75 ]
      else if cp = 0x1FD8 || cp = 0x1FD9 then [ cp - 8 ]
      else if cp = 0x1FDA then [ 0x1F76 ]
      else if cp = 0x1FDB then [ 0x1F77 ]
      else if cp = 0x1FE8 || cp = 0x1FE9 then [ cp - 8 ]
      else if cp = 0x1FEA then [ 0x1F7A ]
      else if cp = 0x1FEB then [ 0x1F7B ]
      else if cp = 0x1FEC then [ 0x1FE5 ]
      else if cp = 0x1FF8 then [ 0x1F78 ]
      else if cp = 0x1FF9 then [ 0x1F79 ]
      else if cp = 0x1FFA then [ 0x1F7C ]
      else if cp = 0x1FFB then [ 0x1F7D ]
      else if in_range cp 0x2126 0x2126 then [ 0x3C9 ]
      else if cp = 0x212A then [ 0x6B ]
      else if cp = 0x212B then [ 0xE5 ]
      else if in_range cp 0x2160 0x216F then [ cp + 16 ]
      else if in_range cp 0x24B6 0x24CF then [ cp + 26 ]
      else if in_range cp 0x2C00 0x2C2E && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0x2C60 0x2C7B && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x2C7E then [ 0x23F ]
      else if cp = 0x2C7F then [ 0x240 ]
      else if in_range cp 0x2C80 0x2CE4 && cp mod 2 = 0 then [ cp + 1 ]
      else if cp = 0x2CEB then [ 0x2CEC ]
      else if cp = 0x2CED then [ 0x2CEE ]
      else if in_range cp 0x2D00 0x2D25 then [ cp - 7264 ]
      else if in_range cp 0xA640 0xA66D && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0xA680 0xA69B && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0xA722 0xA76F && cp mod 2 = 0 then [ cp + 1 ]
      else if in_range cp 0xA77D 0xA77E then [ cp + 1 ]
      else if cp = 0xA780 then [ 0xA781 ]
      else if in_range cp 0xA7B8 0xA7B9 then [ cp + 1 ]
      else if in_range cp 0xA7F5 0xA7F6 then [ cp + 1 ]
      else if in_range cp 0xAB70 0xABBF then [ cp - 38864 ]
      else if in_range cp 0xFF21 0xFF3A then [ cp + 32 ]
      else if in_range cp 0x10400 0x10427 then [ cp + 40 ]
      else if in_range cp 0x104B0 0x104D3 then [ cp + 40 ]
      else if in_range cp 0x10D40 0x10D65 then [ cp + 32 ]
      else if in_range cp 0x118A0 0x118BF then [ cp + 32 ]
      else if in_range cp 0x16E40 0x16E5F then [ cp + 32 ]
      else if in_range cp 0x1E900 0x1E921 then [ cp + 34 ]
      else Fs.fold_codepoint cp

let fold_string_wide s =
  encode_utf8 (List.concat_map fold_codepoint_wide (decode_utf8 s))

(* ============================================================ *)
(* 2. Canonical decomposition + diacritic strip widened         *)
(* ============================================================ *)

(* Hangul syllable decomposition is algorithmic
   (SBase/L/V/T constants from UnicodeData). *)
let hangul_decompose cp =
  let sbase = 0xAC00 and lbase = 0x1100 and vbase = 0x1161 in
  let tbase = 0x11A7 and lcount = 19 and vcount = 21 in
  let tcount = 28 in
  let ncount = vcount * tcount in
  if cp < sbase || cp >= sbase + (lcount * ncount) then None
  else
    let sindex = cp - sbase in
    let l = lbase + (sindex / ncount) in
    let v = vbase + (sindex mod ncount / tcount) in
    let t = tbase + (sindex mod tcount) in
    if t = tbase then Some [ l; v ] else Some [ l; v; t ]

(* Latin/Greek/Cyrillic canonical decompositions most
   relevant to path matching; recursive application
   gives full NFD for these ranges. *)
let decompose_codepoint cp =
  match hangul_decompose cp with
  | Some parts -> parts
  | None -> (
      match cp with
      | 0xC0 -> [ 0x41; 0x300 ] | 0xC1 -> [ 0x41; 0x301 ]
      | 0xC2 -> [ 0x41; 0x302 ] | 0xC3 -> [ 0x41; 0x303 ]
      | 0xC4 -> [ 0x41; 0x308 ] | 0xC5 -> [ 0x41; 0x30A ]
      | 0xC7 -> [ 0x43; 0x327 ]
      | 0xC8 -> [ 0x45; 0x300 ] | 0xC9 -> [ 0x45; 0x301 ]
      | 0xCA -> [ 0x45; 0x302 ] | 0xCB -> [ 0x45; 0x308 ]
      | 0xCC -> [ 0x49; 0x300 ] | 0xCD -> [ 0x49; 0x301 ]
      | 0xCE -> [ 0x49; 0x302 ] | 0xCF -> [ 0x49; 0x308 ]
      | 0xD1 -> [ 0x4E; 0x303 ]
      | 0xD2 -> [ 0x4F; 0x300 ] | 0xD3 -> [ 0x4F; 0x301 ]
      | 0xD4 -> [ 0x4F; 0x302 ] | 0xD5 -> [ 0x4F; 0x303 ]
      | 0xD6 -> [ 0x4F; 0x308 ]
      | 0xD9 -> [ 0x55; 0x300 ] | 0xDA -> [ 0x55; 0x301 ]
      | 0xDB -> [ 0x55; 0x302 ] | 0xDC -> [ 0x55; 0x308 ]
      | 0xDD -> [ 0x59; 0x301 ]
      | 0xE0 -> [ 0x61; 0x300 ] | 0xE1 -> [ 0x61; 0x301 ]
      | 0xE2 -> [ 0x61; 0x302 ] | 0xE3 -> [ 0x61; 0x303 ]
      | 0xE4 -> [ 0x61; 0x308 ] | 0xE5 -> [ 0x61; 0x30A ]
      | 0xE7 -> [ 0x63; 0x327 ]
      | 0xE8 -> [ 0x65; 0x300 ] | 0xE9 -> [ 0x65; 0x301 ]
      | 0xEA -> [ 0x65; 0x302 ] | 0xEB -> [ 0x65; 0x308 ]
      | 0xEC -> [ 0x69; 0x300 ] | 0xED -> [ 0x69; 0x301 ]
      | 0xEE -> [ 0x69; 0x302 ] | 0xEF -> [ 0x69; 0x308 ]
      | 0xF1 -> [ 0x6E; 0x303 ]
      | 0xF2 -> [ 0x6F; 0x300 ] | 0xF3 -> [ 0x6F; 0x301 ]
      | 0xF4 -> [ 0x6F; 0x302 ] | 0xF5 -> [ 0x6F; 0x303 ]
      | 0xF6 -> [ 0x6F; 0x308 ]
      | 0xF9 -> [ 0x75; 0x300 ] | 0xFA -> [ 0x75; 0x301 ]
      | 0xFB -> [ 0x75; 0x302 ] | 0xFC -> [ 0x75; 0x308 ]
      | 0xFD -> [ 0x79; 0x301 ] | 0xFF -> [ 0x79; 0x308 ]
      | 0x100 -> [ 0x41; 0x304 ] | 0x101 -> [ 0x61; 0x304 ]
      | 0x102 -> [ 0x41; 0x306 ] | 0x103 -> [ 0x61; 0x306 ]
      | 0x104 -> [ 0x41; 0x328 ] | 0x105 -> [ 0x61; 0x328 ]
      | 0x106 -> [ 0x43; 0x301 ] | 0x107 -> [ 0x63; 0x301 ]
      | 0x108 -> [ 0x43; 0x302 ] | 0x109 -> [ 0x63; 0x302 ]
      | 0x10A -> [ 0x43; 0x307 ] | 0x10B -> [ 0x63; 0x307 ]
      | 0x10C -> [ 0x43; 0x30C ] | 0x10D -> [ 0x63; 0x30C ]
      | 0x10E -> [ 0x44; 0x30C ] | 0x10F -> [ 0x64; 0x30C ]
      | 0x112 -> [ 0x45; 0x304 ] | 0x113 -> [ 0x65; 0x304 ]
      | 0x114 -> [ 0x45; 0x306 ] | 0x115 -> [ 0x65; 0x306 ]
      | 0x116 -> [ 0x45; 0x307 ] | 0x117 -> [ 0x65; 0x307 ]
      | 0x118 -> [ 0x45; 0x328 ] | 0x119 -> [ 0x65; 0x328 ]
      | 0x11A -> [ 0x45; 0x30C ] | 0x11B -> [ 0x65; 0x30C ]
      | 0x11C -> [ 0x47; 0x302 ] | 0x11D -> [ 0x67; 0x302 ]
      | 0x11E -> [ 0x47; 0x306 ] | 0x11F -> [ 0x67; 0x306 ]
      | 0x120 -> [ 0x47; 0x307 ] | 0x121 -> [ 0x67; 0x307 ]
      | 0x122 -> [ 0x47; 0x327 ] | 0x123 -> [ 0x67; 0x327 ]
      | 0x124 -> [ 0x48; 0x302 ] | 0x125 -> [ 0x68; 0x302 ]
      | 0x128 -> [ 0x49; 0x303 ] | 0x129 -> [ 0x69; 0x303 ]
      | 0x12A -> [ 0x49; 0x304 ] | 0x12B -> [ 0x69; 0x304 ]
      | 0x12C -> [ 0x49; 0x306 ] | 0x12D -> [ 0x69; 0x306 ]
      | 0x12E -> [ 0x49; 0x328 ] | 0x12F -> [ 0x69; 0x328 ]
      | 0x130 -> [ 0x49; 0x307 ]
      | 0x134 -> [ 0x4A; 0x302 ] | 0x135 -> [ 0x6A; 0x302 ]
      | 0x136 -> [ 0x4B; 0x327 ] | 0x137 -> [ 0x6B; 0x327 ]
      | 0x139 -> [ 0x4C; 0x301 ] | 0x13A -> [ 0x6C; 0x301 ]
      | 0x13B -> [ 0x4C; 0x327 ] | 0x13C -> [ 0x6C; 0x327 ]
      | 0x13D -> [ 0x4C; 0x30C ] | 0x13E -> [ 0x6C; 0x30C ]
      | 0x13F -> [ 0x4C; 0xB7 ] | 0x140 -> [ 0x6C; 0xB7 ]
      | 0x143 -> [ 0x4E; 0x301 ] | 0x144 -> [ 0x6E; 0x301 ]
      | 0x145 -> [ 0x4E; 0x327 ] | 0x146 -> [ 0x6E; 0x327 ]
      | 0x147 -> [ 0x4E; 0x30C ] | 0x148 -> [ 0x6E; 0x30C ]
      | 0x14C -> [ 0x4F; 0x304 ] | 0x14D -> [ 0x6F; 0x304 ]
      | 0x14E -> [ 0x4F; 0x306 ] | 0x14F -> [ 0x6F; 0x306 ]
      | 0x150 -> [ 0x4F; 0x30B ] | 0x151 -> [ 0x6F; 0x30B ]
      | 0x154 -> [ 0x52; 0x301 ] | 0x155 -> [ 0x72; 0x301 ]
      | 0x156 -> [ 0x52; 0x327 ] | 0x157 -> [ 0x72; 0x327 ]
      | 0x158 -> [ 0x52; 0x30C ] | 0x159 -> [ 0x72; 0x30C ]
      | 0x15A -> [ 0x53; 0x301 ] | 0x15B -> [ 0x73; 0x301 ]
      | 0x15C -> [ 0x53; 0x302 ] | 0x15D -> [ 0x73; 0x302 ]
      | 0x15E -> [ 0x53; 0x327 ] | 0x15F -> [ 0x73; 0x327 ]
      | 0x160 -> [ 0x53; 0x30C ] | 0x161 -> [ 0x73; 0x30C ]
      | 0x162 -> [ 0x54; 0x327 ] | 0x163 -> [ 0x74; 0x327 ]
      | 0x164 -> [ 0x54; 0x30C ] | 0x165 -> [ 0x74; 0x30C ]
      | 0x168 -> [ 0x55; 0x303 ] | 0x169 -> [ 0x75; 0x303 ]
      | 0x16A -> [ 0x55; 0x304 ] | 0x16B -> [ 0x75; 0x304 ]
      | 0x16C -> [ 0x55; 0x306 ] | 0x16D -> [ 0x75; 0x306 ]
      | 0x16E -> [ 0x55; 0x30A ] | 0x16F -> [ 0x75; 0x30A ]
      | 0x170 -> [ 0x55; 0x30B ] | 0x171 -> [ 0x75; 0x30B ]
      | 0x172 -> [ 0x55; 0x328 ] | 0x173 -> [ 0x75; 0x328 ]
      | 0x174 -> [ 0x57; 0x302 ] | 0x175 -> [ 0x77; 0x302 ]
      | 0x176 -> [ 0x59; 0x302 ] | 0x177 -> [ 0x79; 0x302 ]
      | 0x178 -> [ 0x59; 0x308 ]
      | 0x179 -> [ 0x5A; 0x301 ] | 0x17A -> [ 0x7A; 0x301 ]
      | 0x17B -> [ 0x5A; 0x307 ] | 0x17C -> [ 0x7A; 0x307 ]
      | 0x17D -> [ 0x5A; 0x30C ] | 0x17E -> [ 0x7A; 0x30C ]
      | 0x1A0 -> [ 0x4F; 0x31B ] | 0x1A1 -> [ 0x6F; 0x31B ]
      | 0x1AF -> [ 0x55; 0x31B ] | 0x1B0 -> [ 0x75; 0x31B ]
      | 0x1CD -> [ 0x41; 0x30C ] | 0x1CE -> [ 0x61; 0x30C ]
      | 0x1CF -> [ 0x49; 0x30C ] | 0x1D0 -> [ 0x69; 0x30C ]
      | 0x1D1 -> [ 0x4F; 0x30C ] | 0x1D2 -> [ 0x6F; 0x30C ]
      | 0x1D3 -> [ 0x55; 0x30C ] | 0x1D4 -> [ 0x75; 0x30C ]
      | 0x1E0 -> [ 0x41; 0x307; 0x304 ]
      | 0x1E1 -> [ 0x61; 0x307; 0x304 ]
      | 0x1E2 -> [ 0xC6; 0x304 ] | 0x1E3 -> [ 0xE6; 0x304 ]
      | 0x1E6 -> [ 0x47; 0x30C ] | 0x1E7 -> [ 0x67; 0x30C ]
      | 0x1E8 -> [ 0x4B; 0x30C ] | 0x1E9 -> [ 0x6B; 0x30C ]
      | 0x1EA -> [ 0x4F; 0x328 ] | 0x1EB -> [ 0x6F; 0x328 ]
      | 0x1EC -> [ 0x4F; 0x328; 0x304 ]
      | 0x1ED -> [ 0x6F; 0x328; 0x304 ]
      | 0x1EE -> [ 0x1B7; 0x30C ] | 0x1EF -> [ 0x292; 0x30C ]
      | 0x1F4 -> [ 0x47; 0x301 ] | 0x1F5 -> [ 0x67; 0x301 ]
      | 0x1F8 -> [ 0x4E; 0x300 ] | 0x1F9 -> [ 0x6E; 0x300 ]
      | 0x1FA -> [ 0x41; 0x30A; 0x301 ]
      | 0x1FB -> [ 0x61; 0x30A; 0x301 ]
      | 0x1FC -> [ 0xC6; 0x301 ] | 0x1FD -> [ 0xE6; 0x301 ]
      | 0x1FE -> [ 0xD8; 0x301 ] | 0x1FF -> [ 0xF8; 0x301 ]
      | 0x200 -> [ 0x41; 0x30F ] | 0x201 -> [ 0x61; 0x30F ]
      | 0x202 -> [ 0x41; 0x311 ] | 0x203 -> [ 0x61; 0x311 ]
      | 0x204 -> [ 0x45; 0x30F ] | 0x205 -> [ 0x65; 0x30F ]
      | 0x206 -> [ 0x45; 0x311 ] | 0x207 -> [ 0x65; 0x311 ]
      | 0x208 -> [ 0x49; 0x30F ] | 0x209 -> [ 0x69; 0x30F ]
      | 0x20A -> [ 0x49; 0x311 ] | 0x20B -> [ 0x69; 0x311 ]
      | 0x20C -> [ 0x4F; 0x30F ] | 0x20D -> [ 0x6F; 0x30F ]
      | 0x20E -> [ 0x4F; 0x311 ] | 0x20F -> [ 0x6F; 0x311 ]
      | 0x210 -> [ 0x52; 0x30F ] | 0x211 -> [ 0x72; 0x30F ]
      | 0x212 -> [ 0x52; 0x311 ] | 0x213 -> [ 0x72; 0x311 ]
      | 0x214 -> [ 0x55; 0x30F ] | 0x215 -> [ 0x75; 0x30F ]
      | 0x216 -> [ 0x55; 0x311 ] | 0x217 -> [ 0x75; 0x311 ]
      | 0x218 -> [ 0x53; 0x326 ] | 0x219 -> [ 0x73; 0x326 ]
      | 0x21A -> [ 0x54; 0x326 ] | 0x21B -> [ 0x74; 0x326 ]
      | 0x21E -> [ 0x48; 0x30C ] | 0x21F -> [ 0x68; 0x30C ]
      | 0x226 -> [ 0x41; 0x307 ] | 0x227 -> [ 0x61; 0x307 ]
      | 0x228 -> [ 0x45; 0x327 ] | 0x229 -> [ 0x65; 0x327 ]
      | 0x22A -> [ 0x4F; 0x308; 0x304 ]
      | 0x22B -> [ 0x6F; 0x308; 0x304 ]
      | 0x22C -> [ 0x4F; 0x303; 0x304 ]
      | 0x22D -> [ 0x6F; 0x303; 0x304 ]
      | 0x22E -> [ 0x4F; 0x307 ] | 0x22F -> [ 0x6F; 0x307 ]
      | 0x230 -> [ 0x4F; 0x307; 0x304 ]
      | 0x231 -> [ 0x6F; 0x307; 0x304 ]
      | 0x232 -> [ 0x59; 0x304 ] | 0x233 -> [ 0x79; 0x304 ]
      | 0x386 -> [ 0x391; 0x301 ]
      | 0x388 -> [ 0x395; 0x301 ] | 0x389 -> [ 0x397; 0x301 ]
      | 0x38A -> [ 0x399; 0x301 ]
      | 0x38C -> [ 0x39F; 0x301 ]
      | 0x38E -> [ 0x3A5; 0x301 ] | 0x38F -> [ 0x3A9; 0x301 ]
      | 0x390 -> [ 0x3CA; 0x301 ]
      | 0x3AA -> [ 0x399; 0x308 ] | 0x3AB -> [ 0x3A5; 0x308 ]
      | 0x3AC -> [ 0x3B1; 0x301 ] | 0x3AD -> [ 0x3B5; 0x301 ]
      | 0x3AE -> [ 0x3B7; 0x301 ] | 0x3AF -> [ 0x3B9; 0x301 ]
      | 0x3B0 -> [ 0x3CB; 0x301 ]
      | 0x3CA -> [ 0x3B9; 0x308 ] | 0x3CB -> [ 0x3C5; 0x308 ]
      | 0x3CC -> [ 0x3BF; 0x301 ]
      | 0x3CD -> [ 0x3C5; 0x301 ] | 0x3CE -> [ 0x3C9; 0x301 ]
      | 0x400 -> [ 0x415; 0x300 ] | 0x401 -> [ 0x415; 0x308 ]
      | 0x403 -> [ 0x413; 0x301 ] | 0x407 -> [ 0x406; 0x308 ]
      | 0x40C -> [ 0x41A; 0x301 ] | 0x40D -> [ 0x418; 0x300 ]
      | 0x40E -> [ 0x423; 0x306 ] | 0x40F -> [ 0x414; 0x306 ]
      | 0x419 -> [ 0x418; 0x306 ] | 0x439 -> [ 0x438; 0x306 ]
      | 0x450 -> [ 0x435; 0x300 ] | 0x451 -> [ 0x435; 0x308 ]
      | 0x453 -> [ 0x433; 0x301 ] | 0x457 -> [ 0x456; 0x308 ]
      | 0x45C -> [ 0x43A; 0x301 ] | 0x45D -> [ 0x438; 0x300 ]
      | 0x45E -> [ 0x443; 0x306 ] | 0x45F -> [ 0x434; 0x306 ]
      | 0x2126 -> [ 0x3A9 ]
      | 0x212A -> [ 0x4B ]
      | 0x212B -> [ 0xC5 ]
      | _ -> [ cp ])

let rec decompose_full cp =
  match decompose_codepoint cp with
  | [ single ] when single = cp -> [ cp ]
  | parts -> List.concat_map decompose_full parts

let is_combining_mark cp =
  in_range cp 0x300 0x36F || in_range cp 0x483 0x489
  || in_range cp 0x591 0x5BD || cp = 0x5BF
  || in_range cp 0x5C1 0x5C2 || in_range cp 0x5C4 0x5C7
  || in_range cp 0x610 0x61A || in_range cp 0x64B 0x65F
  || cp = 0x670 || in_range cp 0x6D6 0x6DC
  || in_range cp 0x6DF 0x6E4 || in_range cp 0x6E7 0x6E8
  || in_range cp 0x6EA 0x6ED || in_range cp 0x711 0x71A
  || in_range cp 0x74A 0x74A || in_range cp 0x7A6 0x7B0
  || in_range cp 0x7EB 0x7F3 || in_range cp 0x816 0x819
  || in_range cp 0x81B 0x823 || in_range cp 0x825 0x827
  || in_range cp 0x829 0x82D || in_range cp 0x859 0x85B
  || in_range cp 0x8D4 0x902 || cp = 0x93A || cp = 0x93C
  || in_range cp 0x941 0x948 || cp = 0x94D
  || in_range cp 0x951 0x957 || in_range cp 0x962 0x963
  || in_range cp 0x981 0x983 || cp = 0x9BC
  || in_range cp 0x9C1 0x9C4 || cp = 0x9CD
  || in_range cp 0x9E2 0x9E3 || in_range cp 0xFE00 0xFE0F
  || in_range cp 0xFE20 0xFE2F || in_range cp 0x101FD 0x102E0
  || in_range cp 0x10376 0x1037A || in_range cp 0x10A01 0x10A0F
  || in_range cp 0x10AE5 0x10AE6 || in_range cp 0x11001 0x11001
  || in_range cp 0x11038 0x11046 || cp = 0x11070
  || in_range cp 0x11073 0x11074 || in_range cp 0x1107F 0x11081
  || cp = 0x110B3 || in_range cp 0x110B7 0x110B8
  || in_range cp 0x11100 0x11102 || in_range cp 0x11127 0x1112B
  || in_range cp 0x1112D 0x11134 || in_range cp 0x11173 0x11173
  || in_range cp 0x11180 0x11181 || cp = 0x111B6
  || in_range cp 0x111BE 0x111C0 || in_range cp 0x111C2 0x111C3
  || in_range cp 0x111C9 0x111CC || in_range cp 0x1122F 0x11231
  || cp = 0x11234 || in_range cp 0x11236 0x11237
  || cp = 0x112DF || in_range cp 0x112E3 0x112EA
  || in_range cp 0x11300 0x11301 || cp = 0x1133C
  || in_range cp 0x11340 0x11340 || in_range cp 0x11366 0x1136C
  || in_range cp 0x11370 0x11374 || in_range cp 0x11438 0x1143F
  || in_range cp 0x11442 0x11444 || cp = 0x11446
  || in_range cp 0x114B3 0x114B8 || cp = 0x114BA
  || cp = 0x114BF || cp = 0x114C0 || cp = 0x114C2
  || cp = 0x114C3 || in_range cp 0x115B2 0x115B5
  || in_range cp 0x115BC 0x115BD || cp = 0x115BF
  || cp = 0x115C0 || in_range cp 0x115DC 0x115DD
  || in_range cp 0x11633 0x1163A || cp = 0x1163D
  || in_range cp 0x1163F 0x11640 || cp = 0x116AB
  || in_range cp 0x116AD 0x116AD || in_range cp 0x116B0 0x116B5
  || cp = 0x116B7 || in_range cp 0x1171D 0x1171F
  || in_range cp 0x11722 0x11725 || in_range cp 0x11727 0x1172B
  || in_range cp 0x11C30 0x11C36 || in_range cp 0x11C38 0x11C3D
  || cp = 0x11C3F || in_range cp 0x11C92 0x11CA7
  || in_range cp 0x11CAA 0x11CB0 || in_range cp 0x11CB2 0x11CB3
  || in_range cp 0x11CB5 0x11CB6 || in_range cp 0x16AF0 0x16AF4
  || in_range cp 0x16B30 0x16B36 || in_range cp 0x16F8F 0x16F92
  || in_range cp 0x1BC9D 0x1BC9E || in_range cp 0x1BCA0 0x1BCA3
  || in_range cp 0x1D167 0x1D169 || in_range cp 0x1D173 0x1D182
  || in_range cp 0x1D185 0x1D18B || in_range cp 0x1D1AA 0x1D1AD
  || in_range cp 0x1D242 0x1D244 || in_range cp 0x1DA00 0x1DA36
  || in_range cp 0x1DA3B 0x1DA6C || cp = 0x1DA75 || cp = 0x1DA84
  || in_range cp 0x1DA9B 0x1DA9F || in_range cp 0x1DAA1 0x1DAAF
  || in_range cp 0x1E000 0x1E006 || in_range cp 0x1E008 0x1E018
  || in_range cp 0x1E01B 0x1E021 || in_range cp 0x1E023 0x1E024
  || in_range cp 0x1E026 0x1E02A || in_range cp 0xE0100 0xE01EF

(* Smart normalization widened: fold, decompose, drop
   combining marks.  Special letters without canonical
   decomposition keep nucleo's explicit mappings. *)
let strip_diacritic_wide cp =
  match cp with
  | 0xE6 -> [ 0x61; 0x65 ] (* ae *)
  | 0x153 -> [ 0x6F; 0x65 ] (* oe *)
  | 0xF8 -> [ 0x6F ]
  | 0x111 -> [ 0x64 ]
  | 0x142 -> [ 0x6C ]
  | 0xFE -> [ 0x74; 0x68 ] (* thorn *)
  | 0xF0 -> [ 0x64 ] (* eth *)
  | 0xDF -> [ 0x73; 0x73 ]
  | 0x131 -> [ 0x69 ]
  | 0x14B -> [ 0x6E ]
  | 0x127 -> [ 0x68 ]
  | 0x167 -> [ 0x74 ]
  | _ ->
      decompose_full cp
      |> List.filter (fun part -> not (is_combining_mark part))

let normalize_smart s =
  decode_utf8 s
  |> List.concat_map fold_codepoint_wide
  |> List.concat_map strip_diacritic_wide
  |> encode_utf8

let needle_has_diacritic needle =
  decode_utf8 needle
  |> List.concat_map fold_codepoint_wide
  |> List.exists (fun cp -> strip_diacritic_wide cp <> [ cp ])

(* ============================================================ *)
(* 3. Extended grapheme clusters (UAX #29)                      *)
(* ============================================================ *)

type gcb_class =
  | Gcb_cr
  | Gcb_lf
  | Gcb_control
  | Gcb_extend
  | Gcb_zwj
  | Gcb_regional_indicator
  | Gcb_prepend
  | Gcb_spacing_mark
  | Gcb_l
  | Gcb_v
  | Gcb_t
  | Gcb_lv
  | Gcb_lvt
  | Gcb_other

let gcb_class_of cp =
  if cp = 0x0D then Gcb_cr
  else if cp = 0x0A then Gcb_lf
  else if cp = 0x200D then Gcb_zwj
  else if in_range cp 0x1F1E6 0x1F1FF then Gcb_regional_indicator
  else if
    in_range cp 0x1100 0x115F || in_range cp 0xA960 0xA97C
  then Gcb_l
  else if
    in_range cp 0x1160 0x11FF && cp <= 0x11A7
    || in_range cp 0xD7B0 0xD7C6
  then Gcb_v
  else if in_range cp 0x11A8 0x11FF || in_range cp 0xD7CB 0xD7FB
  then Gcb_t
  else if in_range cp 0xAC00 0xD7A3 then
    if (cp - 0xAC00) mod 28 = 0 then Gcb_lv else Gcb_lvt
  else if
    in_range cp 0x0600 0x0605 || cp = 0x06DD || cp = 0x070F
    || cp = 0x08E2 || cp = 0x0D4E || cp = 0x110BD || cp = 0x110CD
    || in_range cp 0x111C2 0x111C5 || in_range cp 0x111C9 0x111CC
    || cp = 0x10A06 || cp = 0x10A0C || cp = 0x10A15
    || in_range cp 0x10A38 0x10A3A || cp = 0x10A3F
    || in_range cp 0x10AE5 0x10AE6 || in_range cp 0x1BCA0 0x1BCA3
    || in_range cp 0x1D173 0x1D17A || cp = 0x1D17B
    || in_range cp 0x1D17C 0x1D182 || in_range cp 0x1D185 0x1D18B
    || in_range cp 0x1D1AA 0x1D1AD || in_range cp 0x1D242 0x1D244
  then Gcb_prepend
  else if
    is_combining_mark cp || cp = 0x200C
    || in_range cp 0x1F3FB 0x1F3FF
    || in_range cp 0xE0020 0xE007F
    || in_range cp 0xE0100 0xE01EF
  then Gcb_extend
  else if
    cp = 0x0903 || cp = 0x093B || in_range cp 0x093E 0x0940
    || in_range cp 0x0949 0x094C || in_range cp 0x094E 0x094F
    || in_range cp 0x0983 0x0983 || cp = 0x09BE || cp = 0x09D7
    || in_range cp 0x0A03 0x0A03 || in_range cp 0x0A3E 0x0A40
    || cp = 0x0A83 || in_range cp 0x0ABE 0x0AC0 || cp = 0x0AC9
    || in_range cp 0x0B03 0x0B03 || cp = 0x0B3E || cp = 0x0B57
    || cp = 0x0B66 || in_range cp 0x0BBE 0x0BBF || cp = 0x0BD7
    || in_range cp 0x0C01 0x0C01 || in_range cp 0x0C3E 0x0C40
    || in_range cp 0x0C81 0x0C81 || in_range cp 0x0CBE 0x0CBE
    || cp = 0x0CD5 || cp = 0x0CD6 || cp = 0x0D03
    || in_range cp 0x0D3E 0x0D40 || cp = 0x0D57 || cp = 0x0D63
    || in_range cp 0x0DCA 0x0DCA || in_range cp 0x0DCF 0x0DD1
    || cp = 0x0DD8 || in_range cp 0x0DDF 0x0DDF
    || cp = 0x0E47 || in_range cp 0x0E4C 0x0E4E
    || cp = 0x0EB3 || in_range cp 0x0EBD 0x0EBD
    || in_range cp 0x0EC8 0x0ECD || in_range cp 0x0F71 0x0F84
    || in_range cp 0x0F86 0x0F87 || cp = 0x0F8D
    || in_range cp 0x0F99 0x0FBC || cp = 0x0FC6
    || in_range cp 0x102B 0x1030 || cp = 0x1038
    || in_range cp 0x103B 0x103C || cp = 0x1056 || cp = 0x1057
    || in_range cp 0x1062 0x1064 || in_range cp 0x1067 0x106D
    || cp = 0x1085 || cp = 0x1086 || cp = 0x108D || cp = 0x109D
    || in_range cp 0x111B3 0x111B5 || cp = 0x111BF
    || in_range cp 0x111C0 0x111C0 || cp = 0x111C1
    || in_range cp 0x112E0 0x112E2 || cp = 0x11303
    || in_range cp 0x1133E 0x1133F || in_range cp 0x11341 0x11348
    || in_range cp 0x1134B 0x1134C || cp = 0x1134D || cp = 0x11357
    || in_range cp 0x11362 0x11363 || in_range cp 0x11435 0x11437
    || cp = 0x11440 || cp = 0x11441 || cp = 0x11445
    || in_range cp 0x114B1 0x114B2 || cp = 0x114B9
    || in_range cp 0x114BB 0x114BC || cp = 0x114BE
    || in_range cp 0x114C1 0x114C1 || in_range cp 0x115AF 0x115B1
    || in_range cp 0x115B8 0x115BB || cp = 0x115BE
    || in_range cp 0x115C1 0x115C9 || in_range cp 0x11630 0x11632
    || in_range cp 0x1163B 0x1163C || cp = 0x1163E
    || in_range cp 0x116AC 0x116AC || in_range cp 0x116AE 0x116AF
    || in_range cp 0x116B6 0x116B6 || in_range cp 0x11720 0x11721
    || in_range cp 0x11A01 0x11A0A || in_range cp 0x11A33 0x11A38
    || cp = 0x11A3B || cp = 0x11A3E || cp = 0x11A47
    || in_range cp 0x11A51 0x11A56 || in_range cp 0x11A59 0x11A5B
    || in_range cp 0x11A8A 0x11A96 || cp = 0x11A98
    || in_range cp 0x11C2F 0x11C2F || in_range cp 0x11C3E 0x11C3E
    || in_range cp 0x11C40 0x11C40 || in_range cp 0x11C61 0x11C6C
    || in_range cp 0x11C8F 0x11C91 || cp = 0x11CA9
    || in_range cp 0x11CB1 0x11CB1 || in_range cp 0x11CB4 0x11CB4
    || in_range cp 0x16AF5 0x16AF5 || in_range cp 0x16B35 0x16B35
    || in_range cp 0x16F51 0x16F7E || in_range cp 0x16F8F 0x16F92
    || cp = 0x1D165 || in_range cp 0x1D16D 0x1D172
  then Gcb_spacing_mark
  else if
    cp < 0x20 || in_range cp 0x7F 0x9F || cp = 0x00AD
    || cp = 0x061C || cp = 0x180E || in_range cp 0x200B 0x200F
    || in_range cp 0x202A 0x202E || in_range cp 0x2060 0x2064
    || in_range cp 0x2066 0x206F || cp = 0xFEFF
    || in_range cp 0xFFF0 0xFFF8 || in_range cp 0xE0001 0xE0001
    || in_range cp 0xE0000 0xE0FFF && not (in_range cp 0xE0100 0xE01EF)
  then Gcb_control
  else Gcb_other

let is_extended_pictographic cp =
  in_range cp 0x1F000 0x1FAFF || in_range cp 0x2600 0x27BF
  || in_range cp 0x2300 0x23FF || cp = 0x203C || cp = 0x2049
  || cp = 0x2122 || cp = 0x2139 || in_range cp 0x2194 0x2199
  || in_range cp 0x21A9 0x21AA || cp = 0x2934 || cp = 0x2935
  || in_range cp 0x2B05 0x2B07 || in_range cp 0x2B1B 0x2B1C
  || cp = 0x2B50 || cp = 0x2B55 || cp = 0x3030 || cp = 0x303D
  || cp = 0x3297 || cp = 0x3299 || cp = 0x00A9 || cp = 0x00AE

(* Indic conjunct (GB9c): consonant + [Extend|Linker]*
   Linker + [Extend|Linker]* x consonant.  Linker =
   virama-class; consonant ranges are the major Indic
   blocks. *)
let is_indic_linker cp =
  List.mem cp
    [ 0x094D; 0x09CD; 0x0ACD; 0x0B4D; 0x0BCD; 0x0C4D; 0x0CCD;
      0x0D4D; 0x0DCA; 0x17D1; 0x17D3; 0x1B45; 0xA98B; 0xA9C0;
      0xAAF6; 0xEB48; 0xEB49 ]

let is_indic_consonant cp =
  in_range cp 0x0915 0x0939 || in_range cp 0x0958 0x095F
  || in_range cp 0x0978 0x097F || in_range cp 0x0995 0x09A8
  || in_range cp 0x09AA 0x09B0 || cp = 0x09B2
  || in_range cp 0x09B6 0x09B9 || in_range cp 0x0A15 0x0A28
  || in_range cp 0x0A2A 0x0A30 || in_range cp 0x0A32 0x0A33
  || in_range cp 0x0A35 0x0A36 || in_range cp 0x0A38 0x0A39
  || in_range cp 0x0A59 0x0A5C || cp = 0x0A5E
  || in_range cp 0x0A72 0x0A74 || in_range cp 0x0A95 0x0AA8
  || in_range cp 0x0AAA 0x0AB0 || in_range cp 0x0AB2 0x0AB3
  || in_range cp 0x0AB5 0x0AB9 || in_range cp 0x0AE0 0x0AE1
  || in_range cp 0x0B15 0x0B28 || in_range cp 0x0B2A 0x0B30
  || in_range cp 0x0B32 0x0B33 || in_range cp 0x0B35 0x0B39
  || in_range cp 0x0B5C 0x0B5D || in_range cp 0x0B5F 0x0B61
  || in_range cp 0x0B95 0x0B95 || in_range cp 0x0B99 0x0B9A
  || cp = 0x0B9C || in_range cp 0x0B9E 0x0B9F
  || in_range cp 0x0BA3 0x0BA4 || in_range cp 0x0BA8 0x0BAA
  || in_range cp 0x0BAE 0x0BB9 || in_range cp 0x0C15 0x0C28
  || in_range cp 0x0C2A 0x0C33 || in_range cp 0x0C35 0x0C39
  || in_range cp 0x0C60 0x0C61 || in_range cp 0x0C95 0x0CA8
  || in_range cp 0x0CAA 0x0CB3 || in_range cp 0x0CB5 0x0CB9
  || cp = 0x0CDE || in_range cp 0x0CE0 0x0CE1
  || in_range cp 0x0D15 0x0D3A || in_range cp 0x0D60 0x0D61

(* Break decision between prev and next given cluster
   history (reversed codepoints before next). *)
let grapheme_break_before ~history prev next =
  let pc = gcb_class_of prev and nc = gcb_class_of next in
  if pc = Gcb_cr && nc = Gcb_lf then false (* GB3 *)
  else if pc = Gcb_cr || pc = Gcb_lf || pc = Gcb_control then true
    (* GB4 *)
  else if nc = Gcb_cr || nc = Gcb_lf || nc = Gcb_control then true
    (* GB5 *)
  else if pc = Gcb_l && (nc = Gcb_l || nc = Gcb_v || nc = Gcb_lv || nc = Gcb_lvt)
  then false (* GB6 *)
  else if (pc = Gcb_lv || pc = Gcb_v) && (nc = Gcb_v || nc = Gcb_t)
  then false (* GB7 *)
  else if (pc = Gcb_lvt || pc = Gcb_t) && nc = Gcb_t then false
    (* GB8 *)
  else if nc = Gcb_extend || nc = Gcb_zwj then false (* GB9 *)
  else if nc = Gcb_spacing_mark then false (* GB9a *)
  else if pc = Gcb_prepend then false (* GB9b *)
  else if is_indic_consonant next then
    (* GB9c: scan back over Extend/Linker for Linker
       then consonant *)
    let rec scan saw_linker = function
      | [] -> true
      | cp :: rest ->
          if is_indic_linker cp then scan true rest
          else if gcb_class_of cp = Gcb_extend then scan saw_linker rest
          else if saw_linker && is_indic_consonant cp then false
          else true
    in
    scan false history
  else if pc = Gcb_zwj && is_extended_pictographic next then
    (* GB11: Extended_Pictographic Extend* ZWJ x EP *)
    let rec scan = function
      | [] -> true
      | cp :: rest ->
          if gcb_class_of cp = Gcb_extend then scan rest
          else if is_extended_pictographic cp then false
          else true
    in
    (* history head is the ZWJ itself *)
    scan (match history with _ :: rest -> rest | [] -> [])
  else if pc = Gcb_regional_indicator && nc = Gcb_regional_indicator
  then
    (* GB12/13: break after even RI count *)
    let rec count n = function
      | cp :: rest when gcb_class_of cp = Gcb_regional_indicator ->
          count (n + 1) rest
      | _ -> n
    in
    count 0 history mod 2 = 0
  else true (* GB999 *)

let grapheme_clusters_wide s =
  let cps = decode_utf8 s in
  let rec go clusters current history = function
    | [] ->
        List.rev
          (if current = [] then clusters
           else List.rev current :: clusters)
    | cp :: rest -> (
        match current with
        | [] -> go clusters [ cp ] (cp :: history) rest
        | prev :: _ ->
            if grapheme_break_before ~history prev cp then
              go (List.rev current :: clusters) [ cp ]
                (cp :: history) rest
            else go clusters (cp :: current) (cp :: history) rest)
  in
  go [] [] [] cps

let grapheme_count s = List.length (grapheme_clusters_wide s)

(* ============================================================ *)
(* 4. Nucleo optimal-alignment scoring (DP)                     *)
(* ============================================================ *)

(* Score table (fzf-v2 lineage, nucleo-matcher): match
   16, gap start -3, gap extension -1, boundary bonus
   8 (delimiter 9, whitespace 10 in nucleo's char-class
   table), camel/number transition 7, consecutive 4,
   first-char bonus multiplier 2.  Registered for
   byte-verify against nucleo-matcher 0.3.1. *)
let nucleo_score_match = 16
let nucleo_score_gap_start = -3
let nucleo_score_gap_extension = -1
let nucleo_bonus_boundary = 8
let nucleo_bonus_boundary_delimiter = 9
let nucleo_bonus_boundary_white = 10
let nucleo_bonus_camel_case = 7
let nucleo_bonus_consecutive = 4
let nucleo_bonus_first_char_multiplier = 2

type char_class = Cls_white | Cls_delimiter | Cls_non_word
  | Cls_lower | Cls_upper | Cls_letter | Cls_number

let char_class_of cp =
  if
    cp = 0x20 || cp = 0x09 || cp = 0x0A || cp = 0x0D
    || cp = 0x0B || cp = 0x0C || cp = 0xA0 || cp = 0x1680
    || in_range cp 0x2000 0x200A || cp = 0x2028 || cp = 0x2029
    || cp = 0x202F || cp = 0x205F || cp = 0x3000
  then Cls_white
  else if List.mem cp [ 0x2F; 0x2C; 0x3A; 0x3B; 0x5C ] then
    Cls_delimiter
  else if cp >= 0x61 && cp <= 0x7A then Cls_lower
  else if cp >= 0x41 && cp <= 0x5A then Cls_upper
  else if cp >= 0x30 && cp <= 0x39 then Cls_number
  else if
    in_range cp 0xC0 0x2FF && cp <> 0xD7 && cp <> 0xF7
    || in_range cp 0x370 0x1FFF || in_range cp 0x3040 0x30FF
    || in_range cp 0x3400 0x9FFF || in_range cp 0xAC00 0xD7A3
    || in_range cp 0xF900 0xFAFF
  then
    if fold_codepoint_wide cp <> [ cp ] then Cls_upper
    else Cls_letter
  else Cls_non_word

(* Bonus for matching haystack position i given the
   original (unfolded) codepoints. *)
let nucleo_bonus_at orig i =
  if i = 0 then nucleo_bonus_boundary_white
  else
    let prev = char_class_of orig.(i - 1) in
    let cur = char_class_of orig.(i) in
    match (prev, cur) with
    | Cls_white, (Cls_lower | Cls_upper | Cls_letter | Cls_number) ->
        nucleo_bonus_boundary_white
    | Cls_delimiter, (Cls_lower | Cls_upper | Cls_letter | Cls_number) ->
        nucleo_bonus_boundary_delimiter
    | Cls_non_word, (Cls_lower | Cls_upper | Cls_letter | Cls_number) ->
        nucleo_bonus_boundary
    | Cls_lower, Cls_upper -> nucleo_bonus_camel_case
    | (Cls_lower | Cls_upper | Cls_letter), Cls_number ->
        nucleo_bonus_camel_case
    | Cls_number, (Cls_lower | Cls_upper | Cls_letter) ->
        nucleo_bonus_camel_case
    | _ -> 0

(* Normalize haystack for matching: fold wide, strip
   diacritics when needle is plain (Smart), keep map to
   original scalar indices. *)
let normalize_haystack ~smart haystack =
  let cps = decode_utf8 haystack in
  let out = ref [] and map = ref [] in
  List.iteri
    (fun orig_idx cp ->
      let folded = fold_codepoint_wide cp in
      let parts =
        if smart then List.concat_map strip_diacritic_wide folded
        else folded
      in
      List.iter
        (fun part ->
          out := part :: !out;
          map := orig_idx :: !map)
        parts)
    cps;
  (Array.of_list (List.rev !out), Array.of_list (List.rev !map))

let normalize_needle ~smart needle =
  let folded =
    List.concat_map fold_codepoint_wide (decode_utf8 needle)
  in
  if smart then List.concat_map strip_diacritic_wide folded
  else folded

(* Optimal alignment DP (fzf v2): D[i][j] = score of
   needle[..i] matched ending exactly at hay[j];
   H[i][j] = best score of needle[..i] within hay[..j].
   Consecutive bonus applies when previous needle char
   matched at j-1.  Backtrack prefers the alignment
   nucleo reports (latest positions on ties via >=). *)
let nucleo_fuzzy_score ~needle ~haystack =
  let smart = not (needle_has_diacritic needle) in
  let hay, map = normalize_haystack ~smart haystack in
  let orig = Array.of_list (decode_utf8 haystack) in
  let ndl = Array.of_list (normalize_needle ~smart needle) in
  let hn = Array.length hay and nn = Array.length ndl in
  if nn = 0 then Some (0, [])
  else if nn > hn then None
  else
    let bonus =
      Array.init hn (fun j -> nucleo_bonus_at orig map.(j))
    in
    let neg = -1_000_000 in
    let d = Array.make_matrix nn hn neg in
    let h = Array.make_matrix nn hn neg in
    for i = 0 to nn - 1 do
      let prev_score = ref neg in
      let gap_penalty = ref nucleo_score_gap_start in
      for j = 0 to hn - 1 do
        if ndl.(i) = hay.(j) then begin
          let score =
            if i = 0 then
              (j * nucleo_score_gap_extension)
              + nucleo_score_match
              + (bonus.(j) * nucleo_bonus_first_char_multiplier)
            else if j = 0 then neg
            else
              max
                (h.(i - 1).(j - 1) + nucleo_score_match + bonus.(j))
                (d.(i - 1).(j - 1) + nucleo_score_match
                 + max bonus.(j) nucleo_bonus_consecutive)
          in
          d.(i).(j) <- score;
          prev_score := max score (!prev_score + !gap_penalty);
          gap_penalty := nucleo_score_gap_extension;
          h.(i).(j) <- !prev_score
        end
        else begin
          prev_score := !prev_score + !gap_penalty;
          gap_penalty := nucleo_score_gap_extension;
          h.(i).(j) <- !prev_score
        end
      done
    done;
    if h.(nn - 1).(hn - 1) <= neg / 2 then None
    else
      (* backtrack *)
      let positions = ref [] in
      let i = ref (nn - 1) and j = ref (hn - 1) in
      let in_gap = ref false in
      while !i >= 0 && !j >= 0 do
        if
          d.(!i).(!j) > neg / 2
          && (not !in_gap || d.(!i).(!j) = h.(!i).(!j))
          && d.(!i).(!j) = h.(!i).(!j)
        then begin
          positions := !j :: !positions;
          in_gap :=
            !i > 0 && !j > 0
            && h.(!i).(!j)
               = d.(!i - 1).(!j - 1) + nucleo_score_match
                 + max bonus.(!j) nucleo_bonus_consecutive
               && d.(!i - 1).(!j - 1) > h.(!i - 1).(!j - 1);
          decr i;
          decr j
        end
        else decr j
      done;
      if List.length !positions <> nn then None
      else
        let indices =
          !positions |> List.map (fun p -> map.(p))
          |> List.sort_uniq compare
        in
        Some (max 0 h.(nn - 1).(hn - 1), indices)

(* Non-fuzzy atom kinds over the widened normalization:
   exact = substring with fuzzy-score of the occurrence,
   prefix/suffix/equal anchored.  Scores keep nucleo's
   ordering: anchored kinds outrank fuzzy via the same
   match/bonus accounting on the matched span. *)
let nucleo_span_score ~haystack ~start ~len =
  let orig = Array.of_list (decode_utf8 haystack) in
  let score = ref 0 in
  for k = 0 to len - 1 do
    let j = start + k in
    if j < Array.length orig then
      score :=
        !score + nucleo_score_match
        + (if k = 0 then
             nucleo_bonus_at orig j
             * nucleo_bonus_first_char_multiplier
           else max (nucleo_bonus_at orig j) nucleo_bonus_consecutive)
  done;
  !score

let nucleo_atom_score atom haystack =
  let smart = not (needle_has_diacritic atom.Fs.needle_text) in
  let hay, map = normalize_haystack ~smart haystack in
  let ndl =
    Array.of_list (normalize_needle ~smart atom.Fs.needle_text)
  in
  let hn = Array.length hay and nn = Array.length ndl in
  let matches_at pos =
    pos + nn <= hn
    &&
    let rec go k = k >= nn || (hay.(pos + k) = ndl.(k) && go (k + 1)) in
    go 0
  in
  let indices_of pos =
    List.init nn (fun k -> map.(pos + k)) |> List.sort_uniq compare
  in
  match atom.Fs.kind with
  | Fs.Fuzzy ->
      nucleo_fuzzy_score ~needle:atom.Fs.needle_text ~haystack
  | Fs.Exact ->
      let rec find pos best =
        if pos + nn > hn then best
        else if matches_at pos then
          let score =
            nucleo_span_score ~haystack ~start:map.(pos) ~len:nn
            + (pos * nucleo_score_gap_extension)
          in
          let best =
            match best with
            | Some (s, _) when s >= score -> best
            | _ -> Some (score, indices_of pos)
          in
          find (pos + 1) best
        else find (pos + 1) best
      in
      if nn = 0 then Some (0, []) else find 0 None
  | Fs.Prefix ->
      if nn > 0 && matches_at 0 then
        Some
          ( nucleo_span_score ~haystack ~start:0 ~len:nn,
            indices_of 0 )
      else if nn = 0 then Some (0, [])
      else None
  | Fs.Suffix ->
      if nn > 0 && matches_at (hn - nn) then
        Some
          ( nucleo_span_score ~haystack ~start:map.(hn - nn) ~len:nn
            + ((hn - nn) * nucleo_score_gap_extension),
            indices_of (hn - nn) )
      else if nn = 0 then Some (0, [])
      else None
  | Fs.Equal ->
      if hn = nn && matches_at 0 then
        Some
          ( nucleo_span_score ~haystack ~start:0 ~len:nn,
            indices_of 0 )
      else None

let nucleo_pattern_score atoms haystack =
  let total = ref 0 and indices = ref [] and ok = ref true in
  List.iter
    (fun atom ->
      match nucleo_atom_score atom haystack with
      | Some (score, idx) ->
          if atom.Fs.negative then ok := false
          else begin
            total := !total + min score 0xFFFF;
            indices := idx @ !indices
          end
      | None -> if not atom.Fs.negative then ok := false)
    atoms;
  if !ok then Some (!total, List.sort_uniq compare !indices)
  else None

(* ============================================================ *)
(* 5. ansi_to_tui SGR span machine                              *)
(* ============================================================ *)

type ansi_color =
  | Ansi_reset_color
  | Ansi_indexed of int
  | Ansi_rgb of int * int * int

type ansi_style = {
  fg : ansi_color;
  bg : ansi_color;
  bold : bool;
  dim : bool;
  italic : bool;
  underline : bool;
  (* ratatui Modifier underline style from 4:n subparams:
     0 none, 1 single, 2 double, 3 curly, 4 dotted,
     5 dashed; plain 4 is single *)
  underline_style : int;
  underline_color : ansi_color;
  blink : bool;
  reverse : bool;
  hidden : bool;
  crossed_out : bool;
}

let ansi_style_default =
  {
    fg = Ansi_reset_color;
    bg = Ansi_reset_color;
    bold = false;
    dim = false;
    italic = false;
    underline = false;
    underline_style = 0;
    underline_color = Ansi_reset_color;
    blink = false;
    reverse = false;
    hidden = false;
    crossed_out = false;
  }

type ansi_span = { span_text : string; span_style : ansi_style }

(* Apply one SGR parameter list.  Extended colors:
   38;5;n / 38;2;r;g;b (colon forms 38:5:n etc. are
   normalized to semicolons by the parser); 58 underline
   color; 4:n underline styles collapse to underline
   bool (ratatui UnderlineStyle kept as code list). *)
let ansi_apply_sgr style codes =
  let rec go style = function
    | [] -> style
    | 0 :: rest -> go ansi_style_default rest
    | 1 :: rest -> go { style with bold = true } rest
    | 2 :: rest -> go { style with dim = true } rest
    | 3 :: rest -> go { style with italic = true } rest
    | 4 :: rest ->
        go { style with underline = true; underline_style = 1 } rest
    | 5 :: rest -> go { style with blink = true } rest
    | 6 :: rest -> go { style with blink = true } rest
    | 7 :: rest -> go { style with reverse = true } rest
    | 8 :: rest -> go { style with hidden = true } rest
    | 9 :: rest -> go { style with crossed_out = true } rest
    | 21 :: rest -> go { style with bold = false } rest
    | 22 :: rest -> go { style with bold = false; dim = false } rest
    | 23 :: rest -> go { style with italic = false } rest
    | 24 :: rest ->
        go { style with underline = false; underline_style = 0 } rest
    | 25 :: rest -> go { style with blink = false } rest
    | 27 :: rest -> go { style with reverse = false } rest
    | 28 :: rest -> go { style with hidden = false } rest
    | 29 :: rest -> go { style with crossed_out = false } rest
    | 38 :: 5 :: n :: rest ->
        go { style with fg = Ansi_indexed n } rest
    | 38 :: 2 :: r :: g :: b :: rest ->
        go { style with fg = Ansi_rgb (r, g, b) } rest
    | 38 :: rest -> go style rest
    | 39 :: rest -> go { style with fg = Ansi_reset_color } rest
    | 48 :: 5 :: n :: rest ->
        go { style with bg = Ansi_indexed n } rest
    | 48 :: 2 :: r :: g :: b :: rest ->
        go { style with bg = Ansi_rgb (r, g, b) } rest
    | 48 :: rest -> go style rest
    | 49 :: rest -> go { style with bg = Ansi_reset_color } rest
    | 58 :: 5 :: n :: rest ->
        go { style with underline_color = Ansi_indexed n } rest
    | 58 :: 2 :: r :: g :: b :: rest ->
        go { style with underline_color = Ansi_rgb (r, g, b) } rest
    | 58 :: rest -> go style rest
    | 59 :: rest ->
        go { style with underline_color = Ansi_reset_color } rest
    | code :: rest when code >= 30 && code <= 37 ->
        go { style with fg = Ansi_indexed (code - 30) } rest
    | code :: rest when code >= 40 && code <= 47 ->
        go { style with bg = Ansi_indexed (code - 40) } rest
    | code :: rest when code >= 90 && code <= 97 ->
        go { style with fg = Ansi_indexed (code - 90 + 8) } rest
    | code :: rest when code >= 100 && code <= 107 ->
        go { style with bg = Ansi_indexed (code - 100 + 8) } rest
    | _ :: rest -> go style rest
  in
  go style codes

(* Parse into lines of spans.  CSI sequences other than
   SGR are dropped; OSC (incl. OSC 8 hyperlinks) dropped
   through BEL or ST; other ESC sequences dropped with
   their final byte; tabs already expanded upstream.
   Adjacent spans with equal style merge; empty spans
   never emitted; trailing newline yields final empty
   line; empty input yields no lines. *)
let ansi_parse_wide s =
  let len = String.length s in
  let lines = ref [] in
  let spans = ref [] in
  let buf = Buffer.create 64 in
  let style = ref ansi_style_default in
  let flush_span () =
    if Buffer.length buf > 0 then begin
      let text = Buffer.contents buf in
      Buffer.clear buf;
      match !spans with
      | prev :: rest when prev.span_style = !style ->
          spans :=
            { prev with span_text = prev.span_text ^ text } :: rest
      | _ ->
          spans := { span_text = text; span_style = !style } :: !spans
    end
  in
  let flush_line () =
    flush_span ();
    lines := List.rev !spans :: !lines;
    spans := []
  in
  let rec go i =
    if i >= len then ()
    else if s.[i] = '\x1b' && i + 1 < len && s.[i + 1] = '[' then begin
      let rec scan j =
        if j >= len then j
        else
          let c = s.[j] in
          if c >= '@' && c <= '~' then j else scan (j + 1)
      in
      let j = scan (i + 2) in
      if j < len && s.[j] = 'm' then begin
        flush_span ();
        let params = String.sub s (i + 2) (j - i - 2) in
        (* SGR params: ';' separates codes, ':' introduces
           subparams (4:3 curly underline, 38:2::r:g:b
           colon RGB with empty colorspace id, 38:5:n).
           Flatten colon groups to the semicolon code list,
           except 4:n which sets the underline style. *)
        let groups =
          if params = "" then [ [ 0 ] ]
          else
            List.map
              (fun part ->
                List.map
                  (fun sub ->
                    if sub = "" then 0
                    else
                      Option.value (int_of_string_opt sub)
                        ~default:0)
                  (String.split_on_char ':' part))
              (String.split_on_char ';' params)
        in
        List.iter
          (fun group ->
            match group with
            | [ 4; n ] ->
                style :=
                  {
                    !style with
                    underline = n <> 0;
                    underline_style = n;
                  }
            | [ (38 | 48 | 58) as code; 2; _cs; r; g; b ] ->
                style :=
                  ansi_apply_sgr !style [ code; 2; r; g; b ]
            | codes -> style := ansi_apply_sgr !style codes)
          groups
      end;
      go (min len (j + 1))
    end
    else if s.[i] = '\x1b' && i + 1 < len && s.[i + 1] = ']' then begin
      let rec scan j =
        if j >= len then len
        else if s.[j] = '\x07' then j + 1
        else if s.[j] = '\x1b' && j + 1 < len && s.[j + 1] = '\\'
        then j + 2
        else scan (j + 1)
      in
      go (scan (i + 2))
    end
    else if s.[i] = '\x1b' && i + 1 < len then
      (* Fe/Fs escape: drop ESC + intermediates + final *)
      let rec scan j =
        if j >= len then len
        else
          let c = s.[j] in
          if c >= ' ' && c <= '/' then scan (j + 1) else j + 1
      in
      go (scan (i + 1))
    else if s.[i] = '\n' then begin
      flush_line ();
      go (i + 1)
    end
    else if s.[i] = '\r' then
      (* CR alone is dropped by ansi_to_tui line split;
         CRLF collapses via the LF arm. *)
      go (i + 1)
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  flush_line ();
  if s = "" then [] else List.rev !lines
