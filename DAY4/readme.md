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
