## 1. Introduction

This project investigates the behavioural response of a Phase-Locked Loop (PLL) model to changes in reference clock frequency and variations in reference clock timing.

The experiment is performed using the VSDBabySoC design and Verilog-based pre-synthesis simulation.

The main objective is to understand how a change in the reference clock (REF) affects the generated clock (CLK), how timing variations propagate through the behavioural PLL model, and how a smoothing mechanism can influence the output clock response.

### Block Diagram

<img width="1280" height="489" alt="image" src="https://github.com/user-attachments/assets/9b2d8b5e-0c1b-4da1-808e-ea7afe3247ec" />


Two major experiments are performed:

1. **Frequency Step Analysis:** The REF frequency is increased by 25% after 30 µs of simulation.
2. **Jitter Analysis:** Random ±2% timing variations are introduced into the REF half-periods to observe their effect on the generated CLK.

---
<img width="1539" height="1600" alt="image" src="https://github.com/user-attachments/assets/2c16ea66-5fdb-41cc-9b7a-6d6edd779c21" />

## 2. Theory and Technical Background

### 2.1 What is a PLL?

A Phase-Locked Loop (PLL) is a feedback-based clock generation system used to generate an output clock with a desired frequency and phase relationship to a reference clock.

In practical digital systems, PLLs are commonly used for:

- Clock generation and frequency multiplication.
- Clock synchronization.
- Clock distribution.
- Reducing unwanted timing variations.
- Generating different clock frequencies from a common reference.


A conventional PLL consists of a phase detector, loop filter and voltage-controlled oscillator (VCO), arranged in a feedback system.
In this project, a simplified behavioural PLL model is used.Unlike a complete physical PLL, this model does not explicitly
implement a phase detector, charge pump or loop filter.


<img width="1600" height="883" alt="image" src="https://github.com/user-attachments/assets/0c0b025f-3e7e-48e1-bea6-9fd26b2c689e" />

Instead, it measures the time between consecutive rising edges of the reference clock and uses this measurement to update the
generated clock period.

### 2.2 Reference Clock and Output Clock Relationship

The reference clock provides the timing information used by the behavioural PLL.

The model measures the time between two consecutive rising edges of REF.

This measured time represents the REF clock period:

`refpd = current_reference_edge - previous_reference_edge`

The output clock period is calculated by dividing the measured reference period by 8:

`period = refpd / 8.0`

Therefore:

`T_CLK = T_REF / 8`

This relationship makes the generated CLK frequency eight times the REF frequency.

When the REF frequency increases, its period decreases. Consequently, the generated CLK period also decreases, resulting in a higher output clock frequency.

### 2.3 What is a Frequency Step?

A frequency step is a sudden change in the frequency of an input clock.

In this experiment, the REF frequency is increased by 25% at 30 µs.

Before the frequency step, the behavioural PLL operates using the original REF period.

After the frequency step, the REF period becomes shorter. The PLL detects this change at the next rising edge of REF and calculates a new output clock period.

The generated CLK gradually reflects this new period because a clock transition that was already scheduled using the previous period is not cancelled.

This experiment helps demonstrate the timing response of the behavioural PLL when the reference frequency changes.


<img width="1280" height="418" alt="image" src="https://github.com/user-attachments/assets/299c0d84-a979-4f19-8e06-65afbd496b4e" />

### 2.4 What is Clock Jitter?

Clock jitter refers to the variation in the timing of clock edges from their ideal or expected positions.

Ideally, consecutive clock edges occur at uniform time intervals. However, timing variations can cause some clock periods to become slightly longer or shorter than others.

In this experiment, random jitter of ±2% is introduced into every REF half-period.

The half-period is varied independently for each clock transition.

The behavioural PLL measures the time between consecutive REF rising edges. Since each full REF period is made up of two independently varied half-periods, the measured period can change from cycle to cycle.

The output CLK period therefore also varies because it is calculated directly from the measured REF period.

<img width="1280" height="480" alt="image" src="https://github.com/user-attachments/assets/7fabe934-301f-4ecf-b6cf-b4d201f04a64" />


### 2.5 How Does REF Jitter Affect CLK?

The behavioural model directly calculates the output clock period using:

`period = refpd / 8.0`

There is no additional filtering in the current implementation.

As a result, variations in the REF period are transferred to the calculated CLK period, scaled by a factor of 1/8.

However, the output CLK does not necessarily respond instantaneously to every REF edge variation.

The model uses delayed clock toggling. An already scheduled CLK transition continues using its previously scheduled delay, while subsequent transitions use the updated period.

This explains why the output clock response depends on both the REF timing and the Verilog scheduling behaviour.

---

## 3. Analysis and Answers

<img width="1200" height="1600" alt="image" src="https://github.com/user-attachments/assets/d3d6b476-8c44-4b30-8515-71d53b2cabfa" />


### Q1. What happens when the REF frequency is increased by 25%?

When the REF frequency increases by 25%, its period decreases.

The behavioural PLL detects the new REF period at the next rising edge and updates the output CLK period using:

`period = refpd / 8.0`

As a result, the output CLK period decreases and its frequency increases.

The simulation demonstrates this change through the reduction in the time interval between consecutive CLK rising edges.

### Q2. Does the output CLK change immediately at the 30 µs frequency step?

No. The new output period is calculated when the next rising edge of REF occurs.

However, the behavioural model uses a delay statement to schedule CLK transitions.

If a CLK transition is already scheduled, changing the value of `period` does not interrupt that pending delay.

The updated period is used for subsequent clock transitions.

Therefore, the output CLK responds to the frequency step with a small timing delay rather than changing instantaneously at the exact moment of the REF frequency change.

### Q3. Does the REF jitter pass through the behavioural PLL?

Yes.

The model directly measures the REF period and divides it by 8 to calculate the CLK period.

Since the REF period changes due to the independently generated random timing variations, the calculated CLK period also changes.

The output period variation is scaled by the division factor of 8.

Therefore, the behavioural model does not completely eliminate the input timing variations.

### Q4. Does the PLL amplify or filter the input jitter?

In the current implementation, the behavioural PLL does not contain an active smoothing mechanism.

It directly updates the period using:

`period = refpd / 8.0`

Consequently, the measured REF period variations are transferred to the generated CLK period with a scaling factor of 1/8.

This is different from a practical PLL, where the loop bandwidth and filtering characteristics determine how much input jitter is transferred to the output.

The current model is useful for studying direct period tracking, but it does not represent the complete noise-filtering behaviour of a physical PLL.

### Q5. What is the purpose of the 0.99/0.01 smoothing equation?

The original behavioural PLL model contains the following alternative period update equation:

`period = (0.99 * period) + (0.01 * (refpd / 8.0));`

This equation is a weighted average of the previous output period and the newly measured period.

- 0.99 represents the contribution from the previous period.
- 0.01 represents the contribution from the newly calculated period.

The equation acts as a first-order smoothing mechanism.

Since most of the weight is assigned to the previous period, sudden changes in the measured REF period have a smaller immediate effect on the output period.

**Advantages:**

- Reduces the effect of sudden cycle-to-cycle period variations.
- Produces a smoother output period.
- Prevents the output period from following every small input variation immediately.

**Disadvantage:**

- The response to a sudden frequency change becomes slower.
- The output takes multiple reference clock cycles to approach the new target period.

In the current experiment, this smoothing equation is commented out. Therefore, the simulation uses direct period updating instead of weighted averaging.

---
## 4. Verilog Implementation and Code Explanation

The behavioural PLL model is implemented in Verilog using two main `always` blocks.

### 4.1 Reference Clock Period Measurement

```verilog
always @(posedge REF) begin
   if (lastedge > 0.0) begin
      refpd = $realtime - lastedge;
      period = refpd / 8.0;
   end
   lastedge = $realtime;
end
```

- `posedge REF`: Triggers the block whenever the reference clock has a rising edge.
- `$realtime`: Returns the current simulation time.
- `lastedge`: Stores the time of the previous rising edge.
- `refpd`: Calculates the time interval between consecutive REF rising edges.
- `period = refpd / 8.0`: Sets the generated CLK period to one-eighth of the measured REF period.

### 4.2 Generated Clock

The generated clock is toggled using a delay based on the calculated period.

```verilog
always @(CLK or ENb_VCO) begin
   if (ENb_VCO == 1'b1) begin
      #(period / 2.0);
      CLK <= (CLK === 1'b0);
   end
   else if (ENb_VCO == 1'b0) begin
      CLK <= 1'b0;
   end
   else begin
      CLK <= 1'bx;
   end
end
```

The generated clock toggles after half of the calculated period. Therefore, the complete clock period is determined by the measured REF period.

### 4.3 Jitter Generation

In the jitter testbench, random variations are introduced into the REF clock timing.

```verilog
rand_value = $urandom_range(0, 4000);
jitter = (rand_value - 2000) / 100000.0;
half_period = 141.665 * (1.0 + jitter);
```

- `$urandom_range`: Generates a random integer between 0 and 4000.
- `jitter`: Produces a random timing variation between approximately -2% and +2%.
- `half_period`: Applies this variation to the nominal REF half-period.

After the frequency step at 30 µs, the nominal half-period changes to 113.332 ns, while the random jitter continues to be applied.

## 5 Simulation Methodology

The experiment uses Icarus Verilog for simulation and GTKWave for waveform analysis.

The simulations are divided into three stages.

### 5.1 Baseline Simulation

The original testbench is used to observe the initial operation of the VSDBabySoC.

The following signals are monitored:

- REF – Reference clock.
- CLK – Output clock generated by the behavioural PLL.
- reset – Processor reset signal.
- RV_TO_DAC[9:0] – Digital output from the RISC-V processor.
- OUT – Analogue-equivalent DAC output represented as a real-valued signal.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/951caa77-1c44-49dd-b6f9-36cfa67db6de" />


### 5.2 Frequency Step Simulation

A separate testbench is used to increase the REF frequency by 25% after 30 µs.

The simulation is performed to observe:

- Initial REF and CLK periods.
- The change in REF period after 30 µs.
- The response of CLK to the new REF frequency.
- The time taken for the output clock to reflect the updated period.

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/88507c8d-8d8e-4b99-a407-2dae735e0b6a" />


### 5.3 Jitter Simulation

Another testbench introduces random ±2% variation into every REF half-period.

The random variation is generated using `$urandom_range`.

The experiment observes:

- Unequal spacing between consecutive REF edges.
- Variation in the generated CLK period.
- The relationship between REF timing variations and CLK timing variations.

The jitter experiment also retains the 30 µs frequency step so that the output clock can be examined after the frequency transition under jitter conditions.

---

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/6a4c008b-16db-4dfe-ad6c-0380509fa62f" />

## 6. Input Stimulus and Simulation Commands

### Tools Used

| Tool | Purpose |
|---|---|
| Icarus Verilog | Verilog compilation and simulation |
| GTKWave | Waveform visualization |
| SandPiper-SaaS | TL-Verilog compilation |
| Ubuntu Linux | Development environment |

### Compilation

The baseline, frequency-step and jitter testbenches are compiled separately.

Example compilation command for the frequency-step simulation:

```bash
iverilog -s vsdbabysoc_tb_step \
-o output/step_sim/step_sim.out \
-DPRE_SYNTH_SIM \
src/module/testbench_step.v \
-I src/include \
-I src/module \
-I output/compiled_tlv
```

Example compilation command for the jitter simulation:

```bash
iverilog -s vsdbabysoc_tb_jitter \
-o output/jitter_sim/jitter_sim.out \
-DPRE_SYNTH_SIM \
src/module/testbench_jitter.v \
-I src/include \
-I src/module \
-I output/compiled_tlv
```

### Running the Simulations

Frequency-step simulation:

```bash
cd output/step_sim
./step_sim.out
```

Jitter simulation:

```bash
cd output/jitter_sim
./jitter_sim.out
```

### Viewing Waveforms

Baseline waveform:

```bash
iverilog -s vsdbabysoc_tb -o baseline_sim.out -DPRE_SYNTH_SIM testbench_baseline.v
vvp baseline_sim.out
gtkwave pre_synth_sim.vcd
```

Frequency-step waveform:

```bash
iverilog -s vsdbabysoc_tb_step -o step_sim.out -DPRE_SYNTH_SIM testbench_step.v
vvp step_sim.out
gtkwave step_sim.vcd
```

Jitter waveform:

```bash
iverilog -s vsdbabysoc_tb_jitter -o jitter_sim.out -DPRE_SYNTH_SIM testbench_jitter.v
vvp jitter_sim.out
gtkwave jitter_sim.vcd
```

---

## 6.1 Simulation Evidence

The following evidence should be included to demonstrate the simulation process and results.
<img width="1200" height="1600" alt="image" src="https://github.com/user-attachments/assets/00640e16-deee-4ef7-8a09-bff62d557978" />

### 6.2 Input Evidence

Include screenshots showing:

1. Baseline testbench stimulus.
2. Frequency-step testbench showing the 30 µs transition.
3. Jitter testbench showing the random ±2% variation.
4. Compilation and simulation commands in the terminal.

### 6.3 Output Evidence

Include GTKWave screenshots showing:

1. Baseline REF and CLK waveforms.
2. Frequency-step waveform before and after 30 µs.
3. Jitter waveform showing variations in REF and CLK.
4. The selected CLK rising-edge measurements used for the jitter analysis.

These screenshots provide visual evidence of the input stimulus and the resulting output behaviour.

---

## 7. Project Files

The following files are included in this project:

| File Name | Description |
|---|---|
| `readme.md` | Project documentation |
| `avsdpll.v` | Behavioural PLL model |
| `avsdpll_baseline.v` | Baseline PLL model copy |
| `avsddac.v` | DAC behavioural model |
| `clk_gate.v` | Clock-gating module |
| `rvmyth.v` | Generated RISC-V processor RTL |
| `vsdbabysoc.v` | VSDBabySoC top-level module |
| `testbench_baseline.v` | Baseline simulation testbench |
| `testbench_step.v` | Frequency-step simulation testbench |
| `testbench_jitter.v` | Jitter simulation testbench |

## 8. References and Observations

The experiment demonstrates the relationship between reference clock frequency, output clock period and timing variations.

The key observations are:

- Increasing REF frequency reduces the REF period.
- The behavioural PLL updates the CLK period based on the newly measured REF period.
- Random REF timing variations produce variations in the generated CLK period.
- Direct period updating allows the output to track input variations.
- Weighted averaging can reduce the effect of sudden period changes, but slows down the response to a frequency step.

The experiment highlights the importance of clock stability and timing behaviour in digital systems.

---
## 9. Key Observations

### 9.1 Baseline Simulation

- The REF clock maintains a constant frequency.
- The generated CLK period settles at approximately 35.416 ns.
- The CLK frequency is approximately eight times the REF frequency.

### 9.2 Frequency-Step Simulation

- A 25% increase in REF frequency is applied at 30 µs.
- The REF period decreases from approximately 283.33 ns to 226.664 ns.
- The generated CLK period changes from approximately 35.416 ns to 28.333 ns.
- The generated CLK responds to the updated REF period.

### 9.3 Jitter Simulation

- Random timing variations of approximately ±2% are introduced into the REF clock half-periods.
- These variations affect the measured REF period and consequently the generated CLK period.
- Four selected post-step CLK periods ranged from 28,405 ps to 28,486 ps, giving an observed range of 81 ps.
- This 81 ps value represents the range of the four measured samples, not the maximum possible jitter.

### 9.4 Overall Observation

The simulations demonstrate that the behavioural PLL model tracks changes in the reference clock period. Random variations in REF timing are also reflected in the generated CLK period because the current implementation directly updates the period without applying the optional smoothing equation.

## 10. Conclusion

The behavioural PLL simulation demonstrated the response to a 25% REF frequency increase and ±2% random REF jitter. The generated CLK period changed from approximately 35.416 ns to 28.333 ns, closely matching the theoretical prediction. The jitter simulation showed an observed peak-to-peak CLK period variation of 81 ps across four measured periods. The small differences between theoretical and simulated results arise from random REF edge variations and the timing behaviour of the Verilog model. The 0.99/0.01 smoothing equation would reduce cycle-to-cycle variations while slowing the frequency response.

<img width="1216" height="1600" alt="image" src="https://github.com/user-attachments/assets/bd629401-5e62-4ad1-9f36-8d08efe8219e" />

---

**Project:** VSDBabySoC – PLL Frequency Step and Jitter Analysis  
**Simulation:** Icarus Verilog  
**Waveform Viewer:** GTKWave  
**Platform:** Ubuntu Linux
