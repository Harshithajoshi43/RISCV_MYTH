### Implementation plan and next pc
```
\m4_TLV_version 1d: tl-x.org
\SV
   // This code can be found in: https://github.com
   m4_include_lib(['https://raw.githubusercontent.com/stevehoover/LF-Building-a-RISC-V-CPU-Core/main/lib/risc-v_shell_lib.tlv'])

\SV
   m4_makerchip_module   // (Expanded in Nav-TLV pane.)
   /* verilator lint_on WIDTH */
\TLV
   // Minimal dummy instruction so cpu_viz() has M4_NUM_INSTRS defined
   m4_asm(ADD, r0, r0, r0)
   m4_asm_end()

   |cpu
      @0
         $reset = *reset;
         
         // Step 1: Next PC
         $pc[31:0] = >>1$reset ? 32'd0 : >>1$inc_pc;

      @1
         $inc_pc[31:0] = $pc + 32'd4;

   // Assert these to end simulation (before Makerchip cycle limit).
   *passed = *cyc_cnt > 40;
   *failed = 1'b0;

   // Instantiated at top \TLV scope (outside |cpu)
   m4+cpu_viz()
\SV
   endmodule
```

<img width="1852" height="912" alt="image" src="https://github.com/user-attachments/assets/45b8b5b0-10c1-4e32-8ea3-a5edffa7135c" />

### Fetch part 1
<img width="1852" height="912" alt="image" src="https://github.com/user-attachments/assets/a4b79c81-e1e5-4492-bc7e-699e414c88a6" />
### Fetch Part 2
<img width="1852" height="912" alt="image" src="https://github.com/user-attachments/assets/2a328c2e-d2cc-40d1-bfcf-7ee6e1dd8e87" />
### Decode
<img width="1856" height="909" alt="image" src="https://github.com/user-attachments/assets/99c6d223-0fd5-4c3f-9259-179a26701807" />
### Instruction decode
<img width="1856" height="909" alt="image" src="https://github.com/user-attachments/assets/f51da23e-ad12-4817-9c44-11793c6b58f4" />
### RISCV Instruction field decode
<img width="1856" height="909" alt="image" src="https://github.com/user-attachments/assets/4c8e951e-4c6a-4435-8cd6-15ab483b42a6" />
<img width="1866" height="930" alt="image" src="https://github.com/user-attachments/assets/858315bf-e694-46da-a450-58ebe26b4f22" />

<img width="1195" height="843" alt="image" src="https://github.com/user-attachments/assets/ff14aa40-8e85-4a6c-bef3-66a263550a01" />
### register read file
<img width="1195" height="843" alt="image" src="https://github.com/user-attachments/assets/45da47f0-1fca-4310-9162-f893842ffb8a" />
<img width="1009" height="759" alt="image" src="https://github.com/user-attachments/assets/259d73dd-cd65-489c-aacc-c25cd2d8066a" />
<img width="1839" height="883" alt="image" src="https://github.com/user-attachments/assets/e3ce42fd-5c6e-4a75-9514-6e769911c5f7" />
### register file read part 2
<img width="1011" height="834" alt="image" src="https://github.com/user-attachments/assets/9968de38-d876-42a9-97aa-09d1d9bb3d00" />
<img width="1315" height="839" alt="image" src="https://github.com/user-attachments/assets/0595cdbc-3d1a-4395-9382-5650cdb1463d" />

### Branches
<img width="1482" height="831" alt="image" src="https://github.com/user-attachments/assets/f9647e60-7a1a-4e5f-83c2-2301656098ce" />
<img width="1482" height="831" alt="image" src="https://github.com/user-attachments/assets/6bfe5e5d-f00f-492f-9fd4-d4627fe86664" />
<img width="1795" height="935" alt="image" src="https://github.com/user-attachments/assets/e9743960-4073-4b93-a8b2-264d2c6d703d" />
### Branches2
<img width="1036" height="839" alt="image" src="https://github.com/user-attachments/assets/8a1fba20-35e4-4372-8389-2c891c35450d" />
<img width="1383" height="880" alt="image" src="https://github.com/user-attachments/assets/4a7417e6-d45a-4a1d-87b8-70ea6f554864" />
### Testbench
<img width="1002" height="840" alt="image" src="https://github.com/user-attachments/assets/81c87ae0-b30b-4507-922b-5cfb8f548715" />

### Cycle RISC-V
\m4_TLV_version 1d: tl-x.org
\SV
   m4_include_lib(['https://']['raw.githubusercontent.com']['/stevehoover/LF-Building-a-RISC-V-CPU-Core/main/lib/risc-v_shell_lib.tlv'])

\SV
   m4_makerchip_module   // (Expanded in Nav-TLV pane.)
   /* verilator lint_on WIDTH */
\TLV
   // Load RISC-V assembler macros (m4_asm, m4_asm_end_tlv)
   m4+riscv_gen()

   // /====================\
   // | Sum 1 to 9 Program |
   // \====================/
   //
   // Program for MYTH Workshop to test RV32I
   // Add 1,2,3,...,9 (in that order).
   //
   // Regs:
   //  r10 (a0): In: 0, Out: final sum
   //  r12 (a2): 10
   //  r13 (a3): 1..10
   //  r14 (a4): Sum
   // 
   // External to function:
   m4_asm(ADD, r10, r0, r0)             // Initialize r10 (a0) to 0.
   // Function:
   m4_asm(ADD, r14, r10, r0)            // Initialize sum register a4 with 0x0
   m4_asm(ADDI, r12, r10, 1010)         // Store count of 10 in register a2.
   m4_asm(ADD, r13, r10, r0)            // Initialize intermediate sum register a3 with 0
   // Loop:
   m4_asm(ADD, r14, r13, r14)           // Incremental addition
   m4_asm(ADDI, r13, r13, 1)            // Increment intermediate register by 1
   m4_asm(BLT, r13, r12, 1111111111000) // If a3 is less than a2, branch to label named <loop>
   m4_asm(ADD, r10, r14, r0)            // Store final result to register a0 so that it can be read by main program
   m4_asm(JAL, r0, 0)                   // Done. Jump to itself (infinite loop).
   m4_asm_end_tlv()

   |cpu
      @0
         $reset = *reset;
         
         // 3-Cycle Valid Signal ($valid pulses once every 3 cycles)
         $start = >>1$reset && !$reset;
         $valid = $reset ? 1'b0 : ($start || >>3$valid);

         // Next PC Mux aligned to 3-cycle latency (>>3)
         $pc[31:0] = >>1$reset          ? 32'd0 :
                     >>3$valid_taken_br ? >>3$br_tgt_pc :
                                          >>3$inc_pc;

         // Instruction Fetch (IMem Rd)
         \SV_plus
            `READONLY_MEM($pc, $$instr[31:0])

      @1
         $inc_pc[31:0] = $pc + 32'd4;

         // Instruction Types Decode
         $is_u_instr = $instr[6:2] ==? 5'b0x101;
         $is_i_instr = $instr[6:2] ==? 5'b0000x ||
                       $instr[6:2] ==? 5'b001x0 ||
                       $instr[6:2] ==  5'b11001;
         $is_r_instr = $instr[6:2] ==  5'b01011 ||
                       $instr[6:2] ==? 5'b011x0 ||
                       $instr[6:2] ==  5'b10100;
         $is_s_instr = $instr[6:2] ==? 5'b0100x;
         $is_b_instr = $instr[6:2] ==  5'b11000;
         $is_j_instr = $instr[6:2] ==  5'b11011;

         // Instruction Fields Decode with When Conditions
         $funct7_valid = $is_r_instr;
         ?$funct7_valid
            $funct7[6:0] = $instr[31:25];

         $rs2_valid = $is_r_instr || $is_s_instr || $is_b_instr;
         ?$rs2_valid
            $rs2[4:0] = $instr[24:20];

         $rs1_valid = $is_r_instr || $is_i_instr || $is_s_instr || $is_b_instr;
         ?$rs1_valid
            $rs1[4:0] = $instr[19:15];

         $funct3_valid = $is_r_instr || $is_i_instr || $is_s_instr || $is_b_instr;
         ?$funct3_valid
            $funct3[2:0] = $instr[14:12];

         $rd_valid = $is_r_instr || $is_i_instr || $is_u_instr || $is_j_instr;
         ?$rd_valid
            $rd[4:0] = $instr[11:7];

         $imm_valid = !$is_r_instr;
         ?$imm_valid
            $imm[31:0] = $is_i_instr ? { {21{$instr[31]}}, $instr[30:20] } :
                         $is_s_instr ? { {21{$instr[31]}}, $instr[30:25], $instr[11:7] } :
                         $is_b_instr ? { {20{$instr[31]}}, $instr[7], $instr[30:25], $instr[11:8], 1'b0 } :
                         $is_u_instr ? { $instr[31:12], 12'b0 } :
                         $is_j_instr ? { {12{$instr[31]}}, $instr[19:12], $instr[20], $instr[30:21], 1'b0 } :
                                       32'b0;

         $opcode[6:0] = $instr[6:0];

         // Specific Instruction Decode
         $dec_bits[10:0] = {$funct7[5], $funct3, $opcode};
         $is_beq  = $dec_bits ==? 11'bx_000_1100011;
         $is_bne  = $dec_bits ==? 11'bx_001_1100011;
         $is_blt  = $dec_bits ==? 11'bx_100_1100011;
         $is_bge  = $dec_bits ==? 11'bx_101_1100011;
         $is_bltu = $dec_bits ==? 11'bx_110_1100011;
         $is_bgeu = $dec_bits ==? 11'bx_111_1100011;
         $is_addi = $dec_bits ==? 11'bx_000_0010011;
         $is_add  = $dec_bits ==  11'b0_000_0110011;

         // Register File Read (RF Rd)
         $rf_rd_en1         = $rs1_valid;
         $rf_rd_index1[4:0] = $rs1;
         $rf_rd_en2         = $rs2_valid;
         $rf_rd_index2[4:0] = $rs2;

         // ALU
         $result[31:0] = $is_addi ? $src1_value + $imm :
                         $is_add  ? $src1_value + $src2_value :
                                    32'bx;

         // Register File Write (RF Wr) — Gated by $valid!
         $rf_wr_en          = $valid && $rd_valid && ($rd != 5'b0);
         $rf_wr_index[4:0]  = $rd;
         $rf_wr_data[31:0]  = $result;

         // Instantiate Register File inside |cpu @1
         m4+rf(32, 32, $reset, $rf_wr_en, $rf_wr_index[4:0], $rf_wr_data[31:0], $rf_rd_en1, $rf_rd_index1[4:0], $rf_rd_data1, $rf_rd_en2, $rf_rd_index2[4:0], $rf_rd_data2)

         $src1_value[31:0]  = $rf_rd_data1;
         $src2_value[31:0]  = $rf_rd_data2;

         // Branch Condition & Valid Branch Redirect
         $taken_br = $is_beq  ? ($src1_value == $src2_value) :
                     $is_bne  ? ($src1_value != $src2_value) :
                     $is_blt  ? (($src1_value < $src2_value) ^ ($src1_value[31] != $src2_value[31])) :
                     $is_bge  ? (($src1_value >= $src2_value) ^ ($src1_value[31] != $src2_value[31])) :
                     $is_bltu ? ($src1_value < $src2_value) :
                     $is_bgeu ? ($src1_value >= $src2_value) :
                                1'b0;

         $valid_taken_br = $valid && $taken_br;

         // Branch Target PC
         $br_tgt_pc[31:0] = $pc + $imm;

         // Self-Checking Pass Condition (r10 == 45)
         *passed = |cpu/xreg[10]>>5$value == (1+2+3+4+5+6+7+8+9);
         *failed = 1'b0;

   // CPU Visualization (must be outside |cpu)
   m4+cpu_viz()
\SV
   endmodule
<img width="876" height="844" alt="image" src="https://github.com/user-attachments/assets/02a1303f-12da-44af-a43b-839516f7d0f5" />
### Register file bypass
<img width="1044" height="811" alt="image" src="https://github.com/user-attachments/assets/7211e112-13b4-4158-ba8b-53607869a0ff" />
