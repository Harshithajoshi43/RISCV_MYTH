`timescale 1ns / 1ps

`ifdef PRE_SYNTH_SIM
   `include "vsdbabysoc.v"
   `include "avsddac.v"
   `include "avsdpll.v"
   `include "rvmyth.v"
   `include "clk_gate.v"
`endif

module vsdbabysoc_tb_step;

   reg reset;
   reg VCO_IN;
   reg ENb_CP;
   reg ENb_VCO;
   reg REF;

   reg real VREFL;
   reg real VREFH;
   wire real OUT;

   vsdbabysoc uut (
      .OUT(OUT),
      .reset(reset),
      .VCO_IN(VCO_IN),
      .ENb_CP(ENb_CP),
      .ENb_VCO(ENb_VCO),
      .REF(REF),
      .VREFH(VREFH)
   );

   // Initial conditions and reset
   initial begin
      reset = 0;
      VREFL = 0.0;
      VREFH = 3.3;
      REF = 0;
      ENb_VCO = 0;
      ENb_CP = 0;
      VCO_IN = 0;

      #1 ENb_VCO = 1;
      #19 reset = 1;
      #100 reset = 0;
   end

   // REF frequency step at exactly 30 us
   initial begin
      while ($realtime < 30000.0) begin
         if (($realtime + 141.665) <= 30000.0)
            #141.665;
         else
            #(30000.0 - $realtime);

         REF = ~REF;
      end

      // After 30 us: 25% frequency increase
      forever begin
         #113.332;
         REF = ~REF;
      end
   end

   // VCO_IN is unused by the current PLL behavioural model
   initial begin
      forever begin
         #41.665;
         VCO_IN = ~VCO_IN;
      end
   end

   // Save waveform
   initial begin
      $dumpfile("step_sim.vcd");
      $dumpvars(0, vsdbabysoc_tb_step);
   end

   // End simulation at 85 us
   initial begin
      #85000;
      $finish;
   end

endmodule
