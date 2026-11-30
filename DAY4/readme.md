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
