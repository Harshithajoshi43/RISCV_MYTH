
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/e9b7852b-bf31-448c-a78a-0f1f46f15b91" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/8b12b462-d70d-42a2-8c88-c6bff8f59f14" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/eed2aba3-136e-4843-8958-e040692fc8e1" />
<img width="1914" height="1071" alt="image" src="https://github.com/user-attachments/assets/b1be106f-624d-4edc-b996-4be1021f30eb" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/556ca674-2763-4e08-8d75-aadebe1734d8" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/155a5bc9-1244-408e-b231-2cbcdefb70ca" />
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/ad7c8060-52c0-4518-a12d-50d467e703d6" />

```
\m5_TLV_version 1d: tl-x.org
\m5
   // =================================================
   // Welcome!  New to Makerchip? Try the "Learn" menu.
   // =================================================
   
   //use(m5-1.0)   /// uncomment to use M5 macro library
\SV
   // Macro providing required top-level module definition, random
   // stimulus support, and Verilator config.
   m5_makerchip_module   // (Expanded in Nav-TLV pane.)
\TLV
   |calc
      @1
         $reset = *reset;
         
         // Free-running counter
         $cnt[31:0] = $reset ? 32'b0 : (>>1$cnt + 32'b1);
         
         // Calculator inputs ($val1 fed back from previous $out)
         $val1[31:0] = >>1$out[31:0];
         $val2[31:0] = $rand2[3:0];
         $op[1:0]    = $rand3[1:0];
         
         // Arithmetic operations
         $sum[31:0]  = $val1 + $val2;
         $diff[31:0] = $val1 - $val2;
         $prod[31:0] = $val1 * $val2;
         $quot[31:0] = ($val2 != 0) ? ($val1 / $val2) : 32'hDEAD_BEEF;
         
         // Output multiplexer with reset
         $out[31:0] = $reset          ? 32'b0 :
                      ($op == 2'b00)  ? $sum  :
                      ($op == 2'b01)  ? $diff :
                      ($op == 2'b10)  ? $prod :
                                        $quot;

   // Assert these to end simulation before the cycle limit.
   *passed = *cyc_cnt > 40;
   *failed = 1'b0;
\SV
   endmodule
```

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/72471478-f70f-4115-8994-9329a369521d" />

```
   m5_makerchip_module   // (Expanded in Nav-TLV pane.)
\TLV
   |calc
      @1
         $reset = *reset;
         
         // Step 2: Single-bit toggling counter ($valid)
         $valid = $reset ? 1'b0 : (! >>1$valid);
         
         // Step 1: Read $out from 2 cycles earlier (>>2)
         $val1[31:0] = >>2$out[31:0];
         $val2[31:0] = $rand2[3:0];
         $op[1:0]    = $rand3[1:0];
         
         // Arithmetic operations in @1
         $sum[31:0]  = $val1 + $val2;
         $diff[31:0] = $val1 - $val2;
         $prod[31:0] = $val1 * $val2;
         $quot[31:0] = ($val2 != 0) ? ($val1 / $val2) : 32'hDEAD_BEEF;

      @2
         // Steps 3 & 4: Retime output mux to @2 and clear when !$valid
         $out[31:0] = ($reset || ! $valid) ? 32'b0 :
                      ($op == 2'b00)       ? $sum  :
                      ($op == 2'b01)       ? $diff :
                      ($op == 2'b10)       ? $prod :
                                             $quot;

   // Assert these to end simulation before the cycle limit.
   *passed = *cyc_cnt > 40;
   *failed = 1'b0;
\SV
   endmodule
```

<img width="1920" height="985" alt="image" src="https://github.com/user-attachments/assets/eda6f2dd-dd23-4951-b85d-636a4eb975d0" />

<img width="1855" height="995" alt="image" src="https://github.com/user-attachments/assets/2e2566d9-a9af-4f97-aaa3-6a2387764128" />

### Calculator with single valued memory

<img width="1858" height="973" alt="image" src="https://github.com/user-attachments/assets/1fe5cc33-bba5-49ee-9af7-9c4126f77dab" />

### Hierarchical Pythagorean 3D Distance calculation
<img width="1858" height="973" alt="image" src="https://github.com/user-attachments/assets/47d70f69-3e32-426e-84a6-cdb3fce4f179" />
