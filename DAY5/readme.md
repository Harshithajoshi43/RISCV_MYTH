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

<img width="620" height="823" alt="image" src="https://github.com/user-attachments/assets/660d19ab-0d8d-4410-9904-c81eb961b606" />

                                                      
