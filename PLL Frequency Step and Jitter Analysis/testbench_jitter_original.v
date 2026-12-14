
`timescale 1ns / 1ps

`ifdef PRE_SYNTH_SIM
   `include "vsdbabysoc.v"
   `include "avsddac.v"
   `include "avsdpll_baseline.v"
   `include "rvmyth.v"
   `include "clk_gate.v"
`endif

module vsdbabysoc_tb_jitter;

   reg reset;
   reg VCO_IN;
   reg ENb_CP;
   reg ENb_VCO;
   reg REF;

   reg real VREFL;
   reg real VREFH;
   wire real OUT;

   integer rand_value;
   real jitter;
   real half_period;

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

   // REF frequency step at 30 us with +/-2% jitter
   initial begin

      // Before 30 us: nominal half-period = 141.665 ns
      while ($realtime < 30000.0) begin

         rand_value = $urandom_range(0, 4000);
         jitter = (rand_value - 2000) / 100000.0;
         half_period = 141.665 * (1.0 + jitter);

         if (($realtime + half_period) <= 30000.0)
            #(half_period);
         else
            #(30000.0 - $realtime);

         REF = ~REF;
      end

      // After 30 us: nominal half-period = 113.332 ns
      forever begin
         rand_value = $urandom_range(0, 4000);
         jitter = (rand_value - 2000) / 100000.0;
         half_period = 113.332 * (1.0 + jitter);

         #(half_period);
         REF = ~REF;
      end
   end

   // VCO_IN is unused by current behavioural PLL model
   initial begin
      forever begin
         #41.665;
         VCO_IN = ~VCO_IN;
      end
   end

   // Save waveform
   initial begin
      $dumpfile("jitter_sim.vcd");
      $dumpvars(0, vsdbabysoc_tb_jitter);
   end

   // End simulation at 85 us
   initial begin
      #150000;;
      $finish;
   end

endmodule

