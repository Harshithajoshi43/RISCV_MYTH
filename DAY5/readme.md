### Cycle RISC-V
```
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
```
<img width="876" height="844" alt="image" src="https://github.com/user-attachments/assets/02a1303f-12da-44af-a43b-839516f7d0f5" />

### Register file bypass

<img width="1044" height="811" alt="image" src="https://github.com/user-attachments/assets/7211e112-13b4-4158-ba8b-53607869a0ff" />

<img width="620" height="823" alt="image" src="https://github.com/user-attachments/assets/660d19ab-0d8d-4410-9904-c81eb961b606" />

                                                      
### Redirect loads
```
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

   $reset = *reset;

   |cpu
      @0
         $reset = *reset;

         // Next PC Mux: Redirect on >>3$valid_taken_br or >>3$valid_load (Lab: Redirect Loads)
         $pc[31:0] = >>1$reset          ? 32'd0 :
                     >>3$valid_taken_br ? >>3$br_tgt_pc :
                     >>3$valid_load     ? >>3$inc_pc :
                                          >>1$inc_pc;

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
            $imm[31:0] = $is_i_instr ? { {21{$instr}}, $instr[30:20] } :
                         $is_s_instr ? { {21{$instr}}, $instr[30:25], $instr[11:7] } :
                         $is_b_instr ? { {20{$instr}}, $instr, $instr[30:25], $instr[11:8], 1'b0 } :
                         $is_u_instr ? { $instr[31:12], 12'b0 } :
                         $is_j_instr ? { {12{$instr}}, $instr[19:12], $instr, $instr[30:21], 1'b0 } :
                                       32'b0;

         $opcode[6:0] = $instr[6:0];

         // Complete Instruction Decode (RV32I Base Instruction Set)
         $dec_bits[10:0] = {$funct7, $funct3, $opcode};

         // Upper Immediates & Jumps
         $is_lui   = $opcode   ==  7'b0110111;
         $is_auipc = $opcode   ==  7'b0010111;
         $is_jal   = $opcode   ==  7'b1101111;
         $is_jalr  = $dec_bits ==? 11'bx_000_1100111;

         // Branches
         $is_beq   = $dec_bits ==? 11'bx_000_1100011;
         $is_bne   = $dec_bits ==? 11'bx_001_1100011;
         $is_blt   = $dec_bits ==? 11'bx_100_1100011;
         $is_bge   = $dec_bits ==? 11'bx_101_1100011;
         $is_bltu  = $dec_bits ==? 11'bx_110_1100011;
         $is_bgeu  = $dec_bits ==? 11'bx_111_1100011;

         // Loads & Stores
         $is_load  = $opcode   ==  7'b0000011;
         $is_sb    = $dec_bits ==? 11'bx_000_0100011;
         $is_sh    = $dec_bits ==? 11'bx_001_0100011;
         $is_sw    = $dec_bits ==? 11'bx_010_0100011;

         // Immediate ALU Operations
         $is_addi  = $dec_bits ==? 11'bx_000_0010011;
         $is_slti  = $dec_bits ==? 11'bx_010_0010011;
         $is_sltiu = $dec_bits ==? 11'bx_011_0010011;
         $is_xori  = $dec_bits ==? 11'bx_100_0010011;
         $is_ori   = $dec_bits ==? 11'bx_110_0010011;
         $is_andi  = $dec_bits ==? 11'bx_111_0010011;
         $is_slli  = $dec_bits ==  11'b0_001_0010011;
         $is_srli  = $dec_bits ==  11'b0_101_0010011;
         $is_srai  = $dec_bits ==  11'b1_101_0010011;

         // Register-Register ALU Operations
         $is_add   = $dec_bits ==  11'b0_000_0110011;
         $is_sub   = $dec_bits ==  11'b1_000_0110011;
         $is_sll   = $dec_bits ==  11'b0_001_0110011;
         $is_slt   = $dec_bits ==  11'b0_010_0110011;
         $is_sltu  = $dec_bits ==  11'b0_011_0110011;
         $is_xor   = $dec_bits ==  11'b0_100_0110011;
         $is_srl   = $dec_bits ==  11'b0_101_0110011;
         $is_sra   = $dec_bits ==  11'b1_101_0110011;
         $is_or    = $dec_bits ==  11'b0_110_0110011;
         $is_and   = $dec_bits ==  11'b0_111_0110011;

         // Quiet down unused warnings until Jump & Store labs
         `BOGUS_USE($is_jal $is_jalr $is_sb $is_sh $is_sw)

         // Branch Target PC
         $br_tgt_pc[31:0] = $pc + $imm;

      @2
         // Register File Read (RF Rd)
         $rf_rd_en1         = $rs1_valid;
         $rf_rd_index1[4:0] = $rs1;
         $rf_rd_en2         = $rs2_valid;
         $rf_rd_index2[4:0] = $rs2;

         // Register File Bypass (>>2 aligns @2 read with previous instruction's @4 write)
         $src1_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs1)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data1;
         $src2_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs2)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data2;

      @3
         // Intermediate Set-Less-Than Signals
         $sltu_rslt[31:0]  = $src1_value < $src2_value;
         $sltiu_rslt[31:0] = $src1_value < $imm;

         // Complete RV32I ALU Result Mux (includes Load/Store address: $src1_value + $imm)
         $result[31:0] = $is_andi  ? $src1_value & $imm :
                         $is_ori   ? $src1_value | $imm :
                         $is_xori  ? $src1_value ^ $imm :
                         ($is_addi || $is_load || $is_s_instr) ? $src1_value + $imm :
                         $is_slli  ? $src1_value << $imm[5:0] :
                         $is_srli  ? $src1_value >> $imm[5:0] :
                         $is_and   ? $src1_value & $src2_value :
                         $is_or    ? $src1_value | $src2_value :
                         $is_xor   ? $src1_value ^ $src2_value :
                         $is_add   ? $src1_value + $src2_value :
                         $is_sub   ? $src1_value - $src2_value :
                         $is_sll   ? $src1_value << $src2_value[4:0] :
                         $is_srl   ? $src1_value >> $src2_value[4:0] :
                         $is_sltu  ? $sltu_rslt :
                         $is_sltiu ? $sltiu_rslt :
                         $is_lui   ? {$imm[31:12], 12'b0} :
                         $is_auipc ? $pc + $imm :
                         $is_jal   ? $pc + 32'd4 :
                         $is_jalr  ? $pc + 32'd4 :
                         $is_srai  ? { {32{$src1_value}}, $src1_value } >> $imm[4:0] :
                         $is_slt   ? (($src1_value == $src2_value) ? $sltu_rslt  : {31'b0, $src1_value}) :
                         $is_slti  ? (($src1_value == $imm)        ? $sltiu_rslt : {31'b0, $src1_value}) :
                         $is_sra   ? { {32{$src1_value}}, $src1_value } >> $src2_value[4:0] :
                                     32'bx;

         // Branch Condition
         $taken_br = $is_beq  ? ($src1_value == $src2_value) :
                     $is_bne  ? ($src1_value != $src2_value) :
                     $is_blt  ? (($src1_value < $src2_value) ^ ($src1_value != $src2_value)) :
                     $is_bge  ? (($src1_value >= $src2_value) ^ ($src1_value != $src2_value)) :
                     $is_bltu ? ($src1_value < $src2_value) :
                     $is_bgeu ? ($src1_value >= $src2_value) :
                                1'b0;

         // Squash instructions in the 2 shadow slots of taken branches AND valid loads (Lab: Redirect Loads)
         $valid = !(>>1$valid_taken_br || >>2$valid_taken_br || >>1$valid_load || >>2$valid_load);
         $valid_taken_br = $valid && $taken_br;
         $valid_load     = $valid && $is_load;

      @4
         // Register File Write (RF Wr) — supports both ALU results and returning Load data
         $rf_wr_en          = ($valid && $rd_valid && ($rd != 5'b0)) || >>2$valid_load;
         $rf_wr_index[4:0]  = >>2$valid_load ? >>2$rd : $rd;
         $rf_wr_data[31:0]  = >>2$valid_load ? >>2$ld_data : $result;

      @5
         // Placeholder load data until DMem macro is instantiated in the next lab
         $ld_data[31:0] = 32'b0;
         
            // Instantiate Register File at top \TLV scope (read at @2, write at @4)
   m4+rf(32, 32, <>0$reset, |cpu>>4$rf_wr_en, |cpu>>4$rf_wr_index[4:0], |cpu>>4$rf_wr_data[31:0], |cpu>>2$rf_rd_en1, |cpu>>2$rf_rd_index1[4:0], $rf1_rd_data1, |cpu>>2$rf_rd_en2, |cpu>>2$rf_rd_index2[4:0], $rf1_rd_data2)

   // Self-Checking Pass Condition (r10 == 45)
   *passed = /xreg[10]>>5$value == (1+2+3+4+5+6+7+8+9);
   *failed = 1'b0;

   // CPU Visualization (must be outside |cpu)
   m4+cpu_viz()
\SV
   endmodule
```
### Load and store
```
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
   //  r15 (a5): Loaded final sum from DMem (addr 4)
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
   m4_asm(SW, r0, r10, 100)             // Store final result (r10) to address 4
   m4_asm(LW, r15, r0, 100)             // Load address 4 into r15 (x15)
   m4_asm(JAL, r0, 0)                   // Done. Jump to itself (infinite loop).
   m4_asm_end_tlv()

   $reset = *reset;

   |cpu
      @0
         $reset = *reset;

         // Next PC Mux: Redirect on >>3$valid_taken_br or >>3$valid_load
         $pc[31:0] = >>1$reset          ? 32'd0 :
                     >>3$valid_taken_br ? >>3$br_tgt_pc :
                     >>3$valid_load     ? >>3$inc_pc :
                                          >>1$inc_pc;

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

         // Complete Instruction Decode (RV32I Base Instruction Set)
         $dec_bits[10:0] = {$funct7[5], $funct3, $opcode};

         // Upper Immediates & Jumps
         $is_lui   = $opcode   ==  7'b0110111;
         $is_auipc = $opcode   ==  7'b0010111;
         $is_jal   = $opcode   ==  7'b1101111;
         $is_jalr  = $dec_bits ==? 11'bx_000_1100111;

         // Branches
         $is_beq   = $dec_bits ==? 11'bx_000_1100011;
         $is_bne   = $dec_bits ==? 11'bx_001_1100011;
         $is_blt   = $dec_bits ==? 11'bx_100_1100011;
         $is_bge   = $dec_bits ==? 11'bx_101_1100011;
         $is_bltu  = $dec_bits ==? 11'bx_110_1100011;
         $is_bgeu  = $dec_bits ==? 11'bx_111_1100011;

         // Loads & Stores
         $is_load  = $opcode   ==  7'b0000011;
         $is_sb    = $dec_bits ==? 11'bx_000_0100011;
         $is_sh    = $dec_bits ==? 11'bx_001_0100011;
         $is_sw    = $dec_bits ==? 11'bx_010_0100011;

         // Immediate ALU Operations
         $is_addi  = $dec_bits ==? 11'bx_000_0010011;
         $is_slti  = $dec_bits ==? 11'bx_010_0010011;
         $is_sltiu = $dec_bits ==? 11'bx_011_0010011;
         $is_xori  = $dec_bits ==? 11'bx_100_0010011;
         $is_ori   = $dec_bits ==? 11'bx_110_0010011;
         $is_andi  = $dec_bits ==? 11'bx_111_0010011;
         $is_slli  = $dec_bits ==  11'b0_001_0010011;
         $is_srli  = $dec_bits ==  11'b0_101_0010011;
         $is_srai  = $dec_bits ==  11'b1_101_0010011;

         // Register-Register ALU Operations
         $is_add   = $dec_bits ==  11'b0_000_0110011;
         $is_sub   = $dec_bits ==  11'b1_000_0110011;
         $is_sll   = $dec_bits ==  11'b0_001_0110011;
         $is_slt   = $dec_bits ==  11'b0_010_0110011;
         $is_sltu  = $dec_bits ==  11'b0_011_0110011;
         $is_xor   = $dec_bits ==  11'b0_100_0110011;
         $is_srl   = $dec_bits ==  11'b0_101_0110011;
         $is_sra   = $dec_bits ==  11'b1_101_0110011;
         $is_or    = $dec_bits ==  11'b0_110_0110011;
         $is_and   = $dec_bits ==  11'b0_111_0110011;

         // Quiet down unused warnings until Jump lab
         `BOGUS_USE($is_jal $is_jalr $is_sb $is_sh $is_sw)

         // Branch Target PC
         $br_tgt_pc[31:0] = $pc + $imm;

      @2
         // Register File Read (RF Rd)
         $rf_rd_en1         = $rs1_valid;
         $rf_rd_index1[4:0] = $rs1;
         $rf_rd_en2         = $rs2_valid;
         $rf_rd_index2[4:0] = $rs2;

         // Register File Bypass (>>2 aligns @2 read with previous instruction's @4 write)
         $src1_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs1)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data1;
         $src2_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs2)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data2;

      @3
         // Intermediate Set-Less-Than Signals
         $sltu_rslt[31:0]  = $src1_value < $src2_value;
         $sltiu_rslt[31:0] = $src1_value < $imm;

         // Complete RV32I ALU Result Mux (includes Load/Store address: $src1_value + $imm)
         $result[31:0] = $is_andi  ? $src1_value & $imm :
                         $is_ori   ? $src1_value | $imm :
                         $is_xori  ? $src1_value ^ $imm :
                         ($is_addi || $is_load || $is_s_instr) ? $src1_value + $imm :
                         $is_slli  ? $src1_value << $imm[5:0] :
                         $is_srli  ? $src1_value >> $imm[5:0] :
                         $is_and   ? $src1_value & $src2_value :
                         $is_or    ? $src1_value | $src2_value :
                         $is_xor   ? $src1_value ^ $src2_value :
                         $is_add   ? $src1_value + $src2_value :
                         $is_sub   ? $src1_value - $src2_value :
                         $is_sll   ? $src1_value << $src2_value[4:0] :
                         $is_srl   ? $src1_value >> $src2_value[4:0] :
                         $is_sltu  ? $sltu_rslt :
                         $is_sltiu ? $sltiu_rslt :
                         $is_lui   ? {$imm[31:12], 12'b0} :
                         $is_auipc ? $pc + $imm :
                         $is_jal   ? $pc + 32'd4 :
                         $is_jalr  ? $pc + 32'd4 :
                         $is_srai  ? { {32{$src1_value[31]}}, $src1_value } >> $imm[4:0] :
                         $is_slt   ? (($src1_value[31] == $src2_value[31]) ? $sltu_rslt  : {31'b0, $src1_value[31]}) :
                         $is_slti  ? (($src1_value[31] == $imm[31])        ? $sltiu_rslt : {31'b0, $src1_value[31]}) :
                         $is_sra   ? { {32{$src1_value[31]}}, $src1_value } >> $src2_value[4:0] :
                                     32'bx;

         // Branch Condition
         $taken_br = $is_beq  ? ($src1_value == $src2_value) :
                     $is_bne  ? ($src1_value != $src2_value) :
                     $is_blt  ? (($src1_value < $src2_value) ^ ($src1_value[31] != $src2_value[31])) :
                     $is_bge  ? (($src1_value >= $src2_value) ^ ($src1_value[31] != $src2_value[31])) :
                     $is_bltu ? ($src1_value < $src2_value) :
                     $is_bgeu ? ($src1_value >= $src2_value) :
                                1'b0;

         // Squash instructions in the 2 shadow slots of taken branches AND valid loads
         $valid = !(>>1$valid_taken_br || >>2$valid_taken_br || >>1$valid_load || >>2$valid_load);
         $valid_taken_br = $valid && $taken_br;
         $valid_load     = $valid && $is_load;

      @4
         // Register File Write (RF Wr) — supports both ALU results and returning Load data
         $rf_wr_en          = ($valid && $rd_valid && ($rd != 5'b0)) || >>2$valid_load;
         $rf_wr_index[4:0]  = >>2$valid_load ? >>2$rd : $rd;
         $rf_wr_data[31:0]  = >>2$valid_load ? >>2$ld_data : $result;
         // Data Memory (DMem) Connections
         $dmem_wr_en         = $valid && $is_s_instr;
         $dmem_addr[3:0]     = $result[5:2];
         $dmem_wr_data[31:0] = $src2_value;
         $dmem_rd_en         = $valid_load;

      @5
         // Capture loaded data from DMem in stage @5
         $ld_data[31:0] = /top<>0$dmem1_rd_data;

   // Instantiate Register File and Data Memory at top \TLV scope
   m4+rf(32, 32, <>0$reset, |cpu>>4$rf_wr_en, |cpu>>4$rf_wr_index[4:0], |cpu>>4$rf_wr_data[31:0], |cpu>>2$rf_rd_en1, |cpu>>2$rf_rd_index1[4:0], $rf1_rd_data1, |cpu>>2$rf_rd_en2, |cpu>>2$rf_rd_index2[4:0], $rf1_rd_data2)
   m4+dmem(16, 32, <>0$reset, |cpu>>4$dmem_addr[3:0], |cpu>>4$dmem_wr_en, |cpu>>4$dmem_wr_data[31:0], |cpu>>4$dmem_rd_en, $dmem1_rd_data)

   // Self-Checking Pass Condition (r15 == 45)
   *passed = /xreg[15]>>5$value == (1+2+3+4+5+6+7+8+9);
   *failed = 1'b0;

   // CPU Visualization (must be outside |cpu)
   m4+cpu_viz()
\SV
   endmodule

```
# risc-v_core.tlv
```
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
   //  r15 (a5): Loaded final sum from DMem (addr 4)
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
   m4_asm(SW, r0, r10, 100)             // Store final result (r10) to DMem address 4
   m4_asm(LW, r15, r0, 100)             // Load DMem address 4 into r15 (x15)
   m4_asm(JAL, r0, 0)                   // Done. Jump to itself (infinite loop).
   m4_asm_end_tlv()

   $reset = *reset;

   |cpu
      @0
         $reset = *reset;

         // Next PC Mux: Redirect on Taken Branch, JAL, JALR, or Load
         $pc[31:0] = >>1$reset                             ? 32'd0 :
                     (>>3$valid_taken_br || >>3$valid_jal) ? >>3$br_tgt_pc :
                     >>3$valid_jalr                        ? >>3$jalr_tgt_pc :
                     >>3$valid_load                        ? >>3$inc_pc :
                                                             >>1$inc_pc;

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
            $imm[31:0] = $is_i_instr ? { {21{$instr}}, $instr[30:20] } :
                         $is_s_instr ? { {21{$instr}}, $instr[30:25], $instr[11:7] } :
                         $is_b_instr ? { {20{$instr}}, $instr, $instr[30:25], $instr[11:8], 1'b0 } :
                         $is_u_instr ? { $instr[31:12], 12'b0 } :
                         $is_j_instr ? { {12{$instr}}, $instr[19:12], $instr, $instr[30:21], 1'b0 } :
                                       32'b0;

         $opcode[6:0] = $instr[6:0];

         // Complete RV32I Base Instruction Decode
         $dec_bits[10:0] = {$funct7, $funct3, $opcode};

         // Upper Immediates & Jumps
         $is_lui   = $opcode   ==  7'b0110111;
         $is_auipc = $opcode   ==  7'b0010111;
         $is_jal   = $opcode   ==  7'b1101111;
         $is_jalr  = $dec_bits ==? 11'bx_000_1100111;

         // Branches
         $is_beq   = $dec_bits ==? 11'bx_000_1100011;
         $is_bne   = $dec_bits ==? 11'bx_001_1100011;
         $is_blt   = $dec_bits ==? 11'bx_100_1100011;
         $is_bge   = $dec_bits ==? 11'bx_101_1100011;
         $is_bltu  = $dec_bits ==? 11'bx_110_1100011;
         $is_bgeu  = $dec_bits ==? 11'bx_111_1100011;

         // Loads & Stores
         $is_load  = $opcode   ==  7'b0000011;
         $is_sb    = $dec_bits ==? 11'bx_000_0100011;
         $is_sh    = $dec_bits ==? 11'bx_001_0100011;
         $is_sw    = $dec_bits ==? 11'bx_010_0100011;

         // Immediate ALU Operations
         $is_addi  = $dec_bits ==? 11'bx_000_0010011;
         $is_slti  = $dec_bits ==? 11'bx_010_0010011;
         $is_sltiu = $dec_bits ==? 11'bx_011_0010011;
         $is_xori  = $dec_bits ==? 11'bx_100_0010011;
         $is_ori   = $dec_bits ==? 11'bx_110_0010011;
         $is_andi  = $dec_bits ==? 11'bx_111_0010011;
         $is_slli  = $dec_bits ==  11'b0_001_0010011;
         $is_srli  = $dec_bits ==  11'b0_101_0010011;
         $is_srai  = $dec_bits ==  11'b1_101_0010011;

         // Register-Register ALU Operations
         $is_add   = $dec_bits ==  11'b0_000_0110011;
         $is_sub   = $dec_bits ==  11'b1_000_0110011;
         $is_sll   = $dec_bits ==  11'b0_001_0110011;
         $is_slt   = $dec_bits ==  11'b0_010_0110011;
         $is_sltu  = $dec_bits ==  11'b0_011_0110011;
         $is_xor   = $dec_bits ==  11'b0_100_0110011;
         $is_srl   = $dec_bits ==  11'b0_101_0110011;
         $is_sra   = $dec_bits ==  11'b1_101_0110011;
         $is_or    = $dec_bits ==  11'b0_110_0110011;
         $is_and   = $dec_bits ==  11'b0_111_0110011;

         // Silence unused byte/halfword store decode flags
         `BOGUS_USE($is_sb $is_sh $is_sw)

         // Branch & JAL Target PC
         $br_tgt_pc[31:0] = $pc + $imm;

      @2
         // Register File Read (RF Rd)
         $rf_rd_en1         = $rs1_valid;
         $rf_rd_index1[4:0] = $rs1;
         $rf_rd_en2         = $rs2_valid;
         $rf_rd_index2[4:0] = $rs2;

         // Register File Bypass (>>2 aligns @2 read with previous instruction's @4 write)
         $src1_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs1)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data1;
         $src2_value[31:0] = (>>2$rf_wr_en && (>>2$rf_wr_index == $rs2)) ? >>2$rf_wr_data :
                                                                           /top<>0$rf1_rd_data2;

      @3
         // Shared Intermediate Signals (Reduces Adder & Comparator Duplication)
         $sltu_rslt[31:0]   = $src1_value < $src2_value;
         $sltiu_rslt[31:0]  = $src1_value < $imm;
         $jalr_tgt_pc[31:0] = $src1_value + $imm;

         // Complete RV32I ALU Result Mux
         $result[31:0] = $is_andi  ? $src1_value & $imm :
                         $is_ori   ? $src1_value | $imm :
                         $is_xori  ? $src1_value ^ $imm :
                         ($is_addi || $is_load || $is_s_instr) ? $jalr_tgt_pc :
                         $is_slli  ? $src1_value << $imm[5:0] :
                         $is_srli  ? $src1_value >> $imm[5:0] :
                         $is_and   ? $src1_value & $src2_value :
                         $is_or    ? $src1_value | $src2_value :
                         $is_xor   ? $src1_value ^ $src2_value :
                         $is_add   ? $src1_value + $src2_value :
                         $is_sub   ? $src1_value - $src2_value :
                         $is_sll   ? $src1_value << $src2_value[4:0] :
                         $is_srl   ? $src1_value >> $src2_value[4:0] :
                         $is_sltu  ? $sltu_rslt :
                         $is_sltiu ? $sltiu_rslt :
                         $is_lui   ? {$imm[31:12], 12'b0} :
                         $is_auipc ? $br_tgt_pc :
                         ($is_jal || $is_jalr) ? $inc_pc :
                         $is_srai  ? { {32{$src1_value}}, $src1_value } >> $imm[4:0] :
                         $is_slt   ? (($src1_value == $src2_value) ? $sltu_rslt  : {31'b0, $src1_value}) :
                         $is_slti  ? (($src1_value == $imm)        ? $sltiu_rslt : {31'b0, $src1_value}) :
                         $is_sra   ? { {32{$src1_value}}, $src1_value } >> $src2_value[4:0] :
                                     32'bx;

         // Branch Condition
         $taken_br = $is_beq  ? ($src1_value == $src2_value) :
                     $is_bne  ? ($src1_value != $src2_value) :
                     $is_blt  ? (($src1_value < $src2_value) ^ ($src1_value != $src2_value)) :
                     $is_bge  ? (($src1_value >= $src2_value) ^ ($src1_value != $src2_value)) :
                     $is_bltu ? ($src1_value < $src2_value) :
                     $is_bgeu ? ($src1_value >= $src2_value) :
                                1'b0;

         // Squash instructions in the 2 shadow slots of taken branches, loads, and jumps
         $is_jump        = $is_jal || $is_jalr;
         $valid          = !(>>1$valid_taken_br || >>2$valid_taken_br ||
                             >>1$valid_load     || >>2$valid_load     ||
                             >>1$valid_jump     || >>2$valid_jump);
         $valid_taken_br = $valid && $taken_br;
         $valid_load     = $valid && $is_load;
         $valid_jump     = $valid && $is_jump;
         $valid_jal      = $valid && $is_jal;
         $valid_jalr     = $valid && $is_jalr;

      @4
         // Register File Write (RF Wr)
         $rf_wr_en          = ($valid && $rd_valid && ($rd != 5'b0)) || >>2$valid_load;
         $rf_wr_index[4:0]  = >>2$valid_load ? >>2$rd : $rd;
         $rf_wr_data[31:0]  = >>2$valid_load ? >>2$ld_data : $result;

         // Data Memory (DMem) Connections
         $dmem_wr_en         = $valid && $is_s_instr;
         $dmem_addr[3:0]     = $result[5:2];
         $dmem_wr_data[31:0] = $src2_value;
         $dmem_rd_en         = $valid_load;

      @5
         // Capture loaded data from DMem in stage @5
         $ld_data[31:0] = /top<>0$dmem1_rd_data;

   // Instantiate Register File and Data Memory at top \TLV scope
   m4+rf(32, 32, <>0$reset, |cpu>>4$rf_wr_en, |cpu>>4$rf_wr_index[4:0], |cpu>>4$rf_wr_data[31:0], |cpu>>2$rf_rd_en1, |cpu>>2$rf_rd_index1[4:0], $rf1_rd_data1, |cpu>>2$rf_rd_en2, |cpu>>2$rf_rd_index2[4:0], $rf1_rd_data2)
   m4+dmem(16, 32, <>0$reset, |cpu>>4$dmem_addr[3:0], |cpu>>4$dmem_wr_en, |cpu>>4$dmem_wr_data[31:0], |cpu>>4$dmem_rd_en, $dmem1_rd_data)

   // Self-Checking Pass Condition (r15 == 45)
   *passed = /xreg[15]>>5$value == (1+2+3+4+5+6+7+8+9);
   *failed = 1'b0;

   // CPU Visualization (must be outside |cpu)
   m4+cpu_viz()
\SV
   endmodule
```
<img width="391" height="823" alt="image" src="https://github.com/user-attachments/assets/1b6083fb-7041-4968-80c9-b30dbef66cad" />
