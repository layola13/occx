(* Nucleo matcher chars::normalize (nucleo-matcher
   0.3.1, chars/normalize.rs): Latin variants of ASCII
   letters map to a single ASCII codepoint, everything
   else is identity.  Transcribed 1:1 from the crate
   DATA1 (277 entries, U+00C0..U+036F), DATA2 (167,
   U+1D00..U+1EF1) and DATA3 (9, U+2071..U+2184)
   tables, including the crate generate_table defect:
   it writes DATA1[j].1 for the j-th entry of every
   table, so DATA2/DATA3 values are the DATA1 prefix
   values, not the declared ones (e.g. U+1D03 -> 'A',
   not 'B'; U+2071 -> 'A', not 'i').  DATA2's tail
   (U+1EA4..U+1EF1 block, appended out of order after
   U+1EF9) is unreachable in generate_table and stays
   identity, as do U+1EF3/U+1EF5/U+1EF7/U+1EF9 (past
   DATA2_END).  Effective non-identity mappings below
   were produced by simulating generate_table exactly.
   Residual: docs.rs rendering joins 7 DATA2 lines and
   the U+2098/U+2099 DATA3 line with a second entry;
   declared lengths (167/9) match line counts, so the
   second joined entries (U+1E3B, U+1E59, U+1E77,
   U+1E87, U+1E93, U+1EBB, U+1EF9, U+2099) are treated
   as rendering artifacts and stay identity. *)

let parse_pairs s =
  String.split_on_char ',' s
  |> List.map (fun item ->
         match String.split_on_char ':' item with
         | [ k; v ] ->
             (int_of_string ("0x" ^ k), int_of_string ("0x" ^ v))
         | _ -> invalid_arg "nucleo normalize pairs")
  |> Array.of_list

let table =
  parse_pairs
    ("C0:41,C1:41,C2:41,C3:41,C4:41,C5:41,C7:43,C8:45,C9:45,CA:45,CB:45,CC:49,CD:49,CE:49,CF:49,D1:4E,D2:4"
     ^ "F,D3:4F,D4:4F,D5:4F,D6:4F,D8:4F,D9:55,DA:55,DB:55,DC:55,DD:59,DF:73,E0:61,E1:61,E2:61,E3:61,E4:61,E5"
     ^ ":61,E7:63,E8:65,E9:65,EA:65,EB:65,EC:69,ED:69,EE:69,EF:69,F1:6E,F2:6F,F3:6F,F4:6F,F5:6F,F6:6F,F8:6F,"
     ^ "F9:75,FA:75,FB:75,FC:75,FD:79,FF:79,101:61,103:61,105:61,107:63,109:63,10B:63,10D:63,10F:64,111:64,1"
     ^ "13:65,115:65,117:65,119:65,11B:65,11D:67,11F:67,121:67,123:67,125:68,127:68,129:69,12B:69,12D:69,12F"
     ^ ":69,130:49,131:69,135:6A,137:6B,13A:6C,13C:6C,13E:6C,140:6C,142:6C,144:6E,146:6E,148:6E,14D:6F,14F:6"
     ^ "F,151:6F,155:72,157:72,159:72,15B:73,15D:73,15F:73,161:73,163:74,165:74,167:74,169:75,16B:75,16D:75,"
     ^ "16F:75,171:75,173:75,175:77,177:79,178:59,17A:7A,17C:7A,17E:7A,17F:73,180:62,181:42,183:62,186:4F,18"
     ^ "8:63,189:44,18A:44,18C:64,18E:45,190:45,192:66,193:47,197:49,199:6B,19A:6C,19C:4D,19D:4E,19E:6E,19F:"
     ^ "4F,1A1:6F,1A5:70,1AB:74,1AD:74,1AE:54,1B0:75,1B2:56,1B4:79,1B6:7A,1CE:61,1D0:69,1D2:6F,1D4:75,1DD:65"
     ^ ",1E5:67,1E7:67,1E9:6B,1EB:6F,1F0:6A,1F5:67,1F9:6E,201:61,203:61,205:65,207:65,209:69,20B:69,20D:6F,2"
     ^ "0F:6F,211:72,213:72,215:75,217:75,219:73,21B:74,21F:68,220:4E,221:64,225:7A,227:61,229:65,22F:6F,233"
     ^ ":79,234:6C,235:6E,236:74,237:6A,23A:41,23B:43,23C:63,23D:4C,23E:54,23F:73,240:7A,243:42,244:55,245:5"
     ^ "6,246:45,247:65,248:4A,249:6A,24A:51,24B:71,24C:52,24D:72,24E:59,24F:79,250:61,251:61,253:62,254:6F,"
     ^ "255:63,256:64,257:64,258:65,25B:65,25C:65,25D:65,25E:65,25F:6A,260:67,261:67,262:47,265:68,266:68,26"
     ^ "8:69,26A:49,26B:6C,26C:6C,26D:6C,26F:6D,270:6D,271:6D,272:6E,273:6E,274:4E,275:6F,279:72,27A:72,27B:"
     ^ "72,27C:72,27D:72,27E:72,27F:72,280:52,281:52,282:73,287:74,288:74,289:75,28B:76,28C:76,28D:77,28E:79"
     ^ ",28F:59,290:7A,291:7A,297:63,299:42,29A:65,29B:47,29C:48,29D:6A,29E:6B,29F:4C,2A0:71,2AE:68,363:61,3"
     ^ "64:65,365:69,366:6F,367:75,368:63,369:64,36A:68,36B:6D,36C:72,36D:74,36E:76,36F:78,1D00:41,1D03:41,1"
     ^ "D04:41,1D05:41,1D07:41,1D08:41,1D09:43,1D0A:45,1D0B:45,1D0C:45,1D0D:45,1D0E:49,1D0F:49,1D10:49,1D11:"
     ^ "49,1D12:4E,1D13:4F,1D16:4F,1D17:4F,1D18:4F,1D19:4F,1D1A:4F,1D1B:55,1D1C:55,1D1D:55,1D1E:55,1D1F:59,1"
     ^ "D20:73,1D21:61,1D22:61,1D62:61,1D63:61,1D64:61,1D65:61,1E01:63,1E03:65,1E05:65,1E07:65,1E0B:65,1E0D:"
     ^ "69,1E0F:69,1E11:69,1E13:69,1E19:6E,1E1B:6F,1E1F:6F,1E21:6F,1E23:6F,1E25:6F,1E27:6F,1E29:75,1E2B:75,1"
     ^ "E2D:75,1E31:75,1E33:79,1E35:79,1E37:61,1E3D:61,1E3F:61,1E41:63,1E43:63,1E45:63,1E47:63,1E49:64,1E4B:"
     ^ "64,1E55:65,1E57:65,1E5B:65,1E5F:65,1E61:65,1E63:67,1E6B:67,1E6D:67,1E6F:67,1E71:68,1E73:68,1E75:69,1"
     ^ "E7D:69,1E7F:69,1E81:69,1E83:49,1E85:69,1E89:6A,1E8B:6B,1E8D:6C,1E8F:6C,1E91:6C,1E95:6C,1E96:6C,1E97:"
     ^ "6E,1E98:6E,1E99:6E,1E9A:6F,1E9B:6F,1EA1:6F,1EA3:72,1EB9:72,1EBD:72,1EC9:73,1ECB:73,1ECD:73,1ECF:73,1"
     ^ "EE5:74,1EE7:74,2071:41,2095:41,2096:41,2097:41,2098:41,209A:41,209B:43,209C:45,2184:45")

let normalize cp =
  let lo = ref 0 and hi = ref (Array.length table - 1) in
  let found = ref cp in
  while !lo <= !hi do
    let mid = (!lo + !hi) / 2 in
    let k, v = table.(mid) in
    if cp = k then begin
      found := v;
      lo := !hi + 1
    end
    else if cp < k then hi := mid - 1
    else lo := mid + 1
  done;
  !found
