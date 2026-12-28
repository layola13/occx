(* Completeness deepening round 63 (2026-12-26):
   constant-time primitives execution本体, semantic 1:1.
   Upstream delegates this layer to constant_time_eq
   (websocket-auth capability-token digest compare),
   subtle-style conditional select/swap in the dalek
   ladder and field arithmetic, and zeroize wipes.
   Earlier rounds carried Codex_constant_time as shaping;
   this module executes it end to end: mask/bit algebra
   over the full OCaml int range, byte equality with
   public length, the 32-byte capability-token form and
   its single error wording, limb comparisons where the
   most-significant difference wins, conditional
   select/swap/negate over ints, bytes and limbs, the
   RFC 7748 ladder swap schedule reconstructed against
   the clamped scalar bits, scalar clamping, the
   Ed25519 equation/range decision shapes, zeroize,
   redacted debug, constant-time table lookup and
   accumulate-then-decide bit folds.
   Overlap registered only: shaping from
   Codex_constant_time; nothing replaced.  DEMO
   web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module T = Codex_constant_time

let registry =
  [
    "mask of bit zero and one";
    "is zero bit zero and small nonzero";
    "is zero bit at and above 2^31 not aliased";
    "is zero bit negative and min int";
    "is nonzero bit complement";
    "lt bit equal less greater small";
    "lt bit wide 2^40 range";
    "lt bit boundary 2^62 minus one";
    "eq bit equal and differing high bit";
    "select int bit one picks first";
    "select int bit zero picks second";
    "select int negative values";
    "select bool both bits";
    "cswap int swap and keep";
    "cswap int involution";
    "cswap bytes swap and keep";
    "cswap bytes equal contents";
    "cswap bytes unequal lengths rejected";
    "eq bytes empty equal";
    "eq bytes equal and last byte differs";
    "eq bytes first byte differs";
    "eq bytes length public unequal";
    "eq bytes bit form composes";
    "eq 32 exact digest equal";
    "eq 32 wrong lengths unequal";
    "capability token authorized match";
    "capability token mismatch rejected";
    "capability token error single wording";
    "mac verify tag equal and tampered";
    "mac verify empty tags equal";
    "compare limbs equal zero padded";
    "compare limbs most significant wins";
    "compare limbs lower difference decides";
    "compare limbs differing lengths";
    "limbs equal and lt forms";
    "limbs is zero empty and nonzero";
    "select limbs bit both ways";
    "select limbs differing lengths zero extends";
    "select limbs inputs not mutated";
    "cswap limbs swap and keep";
    "conditional negate limbs selects negation";
    "ladder swap bits reconstruct clamped scalar";
    "ladder swap bits final swap is bit zero";
    "ladder swap bits short scalar rejected";
    "clamp scalar masks low and high bits";
    "clamp scalar idempotent";
    "clamp scalar wrong length rejected";
    "ed25519 equation holds equal encodings";
    "ed25519 equation rejects differing encoding";
    "scalar below order lt eq gt";
    "zeroize bytes wipes in place";
    "zeroize empty bytes no-op";
    "zeroize limbs wipes in place";
    "secret debug redacted with length";
    "ct lookup hits every index";
    "ct lookup out of range yields zero";
    "all bits conjunction empty and mixed";
    "any bit disjunction empty and mixed";
  ]

let registry_count = List.length registry

let raises_invalid f =
  try
    ignore (f ());
    false
  with Invalid_argument _ -> true

let production_agrees () =
  registry_count = 58
  && T.mask_of_bit 0 = 0 && T.mask_of_bit 1 = -1
  && T.is_zero_bit 0 = 1 && T.is_zero_bit 1 = 0
  && T.is_zero_bit 0x8000_0000 = 0
  && T.is_zero_bit (1 lsl 40) = 0
  && T.is_zero_bit (-1) = 0 && T.is_zero_bit min_int = 0
  && T.is_nonzero_bit 0 = 0 && T.is_nonzero_bit 7 = 1
  && T.lt_bit 3 3 = 0 && T.lt_bit 3 4 = 1 && T.lt_bit 4 3 = 0
  && T.lt_bit 0 (1 lsl 40) = 1 && T.lt_bit (1 lsl 40) 0 = 0
  && T.lt_bit 0 ((1 lsl 62) - 1) = 1
  && T.lt_bit ((1 lsl 62) - 1) 0 = 0
  && T.eq_bit 0x8000_0000 0 = 0 && T.eq_bit 42 42 = 1
  && T.select_int ~bit:1 10 20 = 10
  && T.select_int ~bit:0 10 20 = 20
  && T.select_int ~bit:1 (-5) 7 = -5
  && T.select_int ~bit:0 (-5) 7 = 7
  && T.select_bool ~bit:1 true false
  && not (T.select_bool ~bit:0 true false)
  && T.cswap_int ~bit:1 3 9 = (9, 3)
  && T.cswap_int ~bit:0 3 9 = (3, 9)
  && (let a, b = T.cswap_int ~bit:1 3 9 in
      T.cswap_int ~bit:1 a b = (3, 9))
  && T.cswap_bytes ~bit:1 "abc" "xyz" = ("xyz", "abc")
  && T.cswap_bytes ~bit:0 "abc" "xyz" = ("abc", "xyz")
  && T.cswap_bytes ~bit:1 "same" "same" = ("same", "same")
  && raises_invalid (fun () -> T.cswap_bytes ~bit:1 "abc" "xy")
  && T.eq_bytes "" "" && T.eq_bytes "digest" "digest"
  && not (T.eq_bytes "digest" "digesu")
  && not (T.eq_bytes "digest" "eigest")
  && not (T.eq_bytes "digest" "digest!")
  && T.eq_bytes_bit "aa" "aa" = 1 && T.eq_bytes_bit "aa" "ab" = 0
  && T.eq_32 (String.make 32 'a') (String.make 32 'a')
  && not (T.eq_32 (String.make 31 'a') (String.make 31 'a'))
  && not (T.eq_32 (String.make 32 'a') (String.make 33 'a'))
  && T.capability_token_authorized
       ~expected_sha256:(String.make 32 '\x01')
       ~presented_sha256:(String.make 32 '\x01')
  && not
       (T.capability_token_authorized
          ~expected_sha256:(String.make 32 '\x01')
          ~presented_sha256:(String.make 32 '\x02'))
  && T.capability_token_error = "invalid websocket bearer token"
  && T.mac_verify ~expected:"\x01\x02\x03" ~presented:"\x01\x02\x03"
  && not (T.mac_verify ~expected:"\x01\x02\x03" ~presented:"\x01\x02\x04")
  && T.mac_verify ~expected:"" ~presented:""
  && T.compare_limbs [| 1; 2 |] [| 1; 2; 0 |] = 0
  && T.compare_limbs [| 0xffff; 1 |] [| 0; 2 |] = -1
  && T.compare_limbs [| 5; 1 |] [| 9; 1 |] = -1
  && T.compare_limbs [| 9; 1 |] [| 5; 1 |] = 1
  && T.compare_limbs [| 0; 0; 1 |] [| 0xffff; 0xffff |] = 1
  && T.limbs_equal [| 1; 2 |] [| 1; 2 |]
  && T.limbs_lt [| 1; 2 |] [| 2; 2 |]
  && not (T.limbs_lt [| 2; 2 |] [| 2; 2 |])
  && T.limbs_is_zero [||] && T.limbs_is_zero [| 0; 0 |]
  && not (T.limbs_is_zero [| 0; 1 |])
  && T.select_limbs ~bit:1 [| 1; 2 |] [| 3; 4 |] = [| 1; 2 |]
  && T.select_limbs ~bit:0 [| 1; 2 |] [| 3; 4 |] = [| 3; 4 |]
  && T.select_limbs ~bit:1 [| 1 |] [| 3; 4 |] = [| 1; 0 |]
  && (let a = [| 1; 2 |] and b = [| 3; 4 |] in
      ignore (T.select_limbs ~bit:1 a b);
      a = [| 1; 2 |] && b = [| 3; 4 |])
  && T.cswap_limbs ~bit:1 [| 1 |] [| 2 |] = ([| 2 |], [| 1 |])
  && T.cswap_limbs ~bit:0 [| 1 |] [| 2 |] = ([| 1 |], [| 2 |])
  && T.conditional_negate_limbs ~bit:1 [| 5 |] [| 9 |] = [| 9 |]
  && T.conditional_negate_limbs ~bit:0 [| 5 |] [| 9 |] = [| 5 |]
  &&
  (let scalar =
     T.clamp_scalar
       "\xa5\x46\xe3\x6b\xf0\x52\x7c\x9d\x3b\x16\x15\x4b\x82\x46\x5e\xdd\
        \x62\x14\x4c\x0a\xc1\xfc\x5a\x18\x50\x6a\x22\x44\xba\x44\x9a\xc4"
   in
   let swaps, final = T.ladder_swap_bits scalar in
   let bit t = (Char.code scalar.[t / 8] lsr (t mod 8)) land 1 in
   (* k_254 = swaps.(254) since prev starts 0;
      k_t = k_{t+1} xor swaps.(t) *)
   let rec recon t k_next =
     if t < 0 then final = bit 0
     else
       let k_t = if t = 254 then swaps.(254) else k_next lxor swaps.(t) in
       k_t = bit t && recon (t - 1) k_t
   in
   Array.length swaps = 256 && recon 254 0)
  && raises_invalid (fun () -> T.ladder_swap_bits "short")
  && (let c = T.clamp_scalar (String.make 32 '\xff') in
      Char.code c.[0] = 248 && Char.code c.[31] = 0x7f
      && T.clamp_scalar c = c)
  && raises_invalid (fun () -> T.clamp_scalar "\xff\xff")
  && T.ed25519_equation_holds ~lhs_encoded:"point" ~rhs_encoded:"point"
  && not
       (T.ed25519_equation_holds ~lhs_encoded:"point" ~rhs_encoded:"poinu")
  && T.scalar_below_order ~scalar_limbs:[| 1 |] ~order_limbs:[| 2 |]
  && not (T.scalar_below_order ~scalar_limbs:[| 2 |] ~order_limbs:[| 2 |])
  && not (T.scalar_below_order ~scalar_limbs:[| 3 |] ~order_limbs:[| 2 |])
  && (let buf = Bytes.of_string "secret" in
      T.zeroize_bytes buf;
      Bytes.to_string buf = String.make 6 '\x00')
  && (let buf = Bytes.create 0 in
      T.zeroize_bytes buf;
      Bytes.length buf = 0)
  && (let limbs = [| 1; 2; 3 |] in
      T.zeroize_limbs limbs;
      limbs = [| 0; 0; 0 |])
  && T.secret_debug "key" "abc" = "key([REDACTED], 3 bytes)"
  && (let table = [| 10; 20; 30; 40 |] in
      T.ct_lookup table 0 = 10 && T.ct_lookup table 1 = 20
      && T.ct_lookup table 2 = 30 && T.ct_lookup table 3 = 40
      && T.ct_lookup table 4 = 0 && T.ct_lookup table (-1) = 0)
  && T.all_bits [] = 1 && T.all_bits [ 1; 1; 1 ] = 1
  && T.all_bits [ 1; 0; 1 ] = 0
  && T.any_bit [] = 0 && T.any_bit [ 0; 0 ] = 0
  && T.any_bit [ 0; 1; 0 ] = 1
