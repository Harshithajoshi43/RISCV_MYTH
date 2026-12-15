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
In the original PLL model, the output clock period is calculated directly using the measured REF period, without additional filtering. The smoothed implementation applies weighted averaging to reduce cycle-to-cycle variations in the output clock period.



`period = refpd / 8.0`

There is no additional filtering in the current implementation.

As a result, variations in the REF period are transferred to the calculated CLK period, scaled by a factor of 1/8.

However, the output CLK does not necessarily respond instantaneously to every REF edge variation.

The model uses delayed clock toggling. An already scheduled CLK transition continues using its previously scheduled delay, while subsequent transitions use the updated period.

This explains why the output clock response depends on both the REF timing and the Verilog scheduling behaviour.

---

## 3. Project Workflow and Experimental Approach

This project investigates the behaviour of the VSDBabySoC behavioural PLL under three operating conditions: normal clock operation, a sudden reference-frequency change, and reference-clock timing variations.

The complete experiment is divided into the following stages.

### 3.1 Baseline Operation

The original VSDBabySoC design is simulated before introducing any changes.

The baseline simulation establishes the normal relationship between the reference clock (REF) and the generated clock (CLK). Important SoC signals, including reset, RV_TO_DAC[9:0] and OUT, are also monitored to verify the design's operation.

### 3.2 Reference Frequency Step

A separate testbench modifies the reference clock stimulus at 30 µs by increasing its frequency by 25%.

The behavioural PLL measures the new REF period and recalculates the output CLK period.

This experiment helps examine how quickly the generated clock responds to a change in its reference frequency and how previously scheduled clock transitions affect the response.

### 3.3 Reference Clock Jitter

The jitter experiment introduces random timing variations of ±2% into each REF half-period.

This creates a reference clock whose consecutive periods are not perfectly uniform.

The behavioural PLL measures these variations and uses them to calculate the output clock period. The resulting CLK waveform is analysed to understand how reference-clock timing variations propagate through the model.

### 3.4 Smoothed PLL Model

In the original PLL model, the output clock period is updated directly using the measured reference clock period. This makes the generated clock sensitive to variations in the reference clock timing.

To reduce the effect of these variations, a weighted averaging technique is introduced in the smoothed model. Instead of immediately replacing the previous output period, the model updates it using 99% of the previous period and 1% of the newly calculated period.

This allows the output clock period to change gradually, reducing cycle-to-cycle variation. However, the smoothing process also makes the frequency response slower when the reference frequency changes.

The weighted period update is implemented as:

```verilog
period = (0.99 * period) + (0.01 * (refpd / 8.0));
```

**Handwritten Explanation:**

The handwritten notes below explain why smoothing is introduced, how the 0.99/0.01 weighted update works, and its effect on jitter and frequency response.

<img width="1080" height="1576" alt="image" src="https://github.com/user-attachments/assets/f73b2d8e-2196-42b5-b6ef-fcb705dbca20" />



### 3.5 Comparative Analysis

The original and smoothed models are evaluated using the same settled measurement window.

Their output clock periods are analysed using VCD-based Python measurements. Mean period, minimum period, maximum period, peak-to-peak variation and RMS period jitter are calculated.

The results are used to compare the effect of weighted averaging on clock-period variation and to understand the trade-off between reduced jitter and slower frequency response.
---

## 4. Verilog Implementation and Code Explanation

The behavioural PLL model is implemented in Verilog using two main `always` blocks.
The following code represents the original, unsmoothed PLL implementation in `avsdpll_baseline.v`.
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
### 4.3 Smoothed PLL Period Update

To reduce cycle-to-cycle variations in the generated clock period, a weighted averaging mechanism is implemented in the behavioural PLL model.

```verilog
period = (0.99 * period) + (0.01 * (refpd / 8.0));
```

The update combines 99% of the previous output period with 1% of the newly calculated target period.

- `period`: Previous output clock period.
- `refpd / 8.0`: Newly calculated target CLK period.
- `0.99`: Weight assigned to the previous period.
- `0.01`: Weight assigned to the new target period.

This first-order smoothing mechanism reduces sudden period variations. However, because only 1% of the difference is applied at each REF update, the output takes longer to settle after a frequency step.

### 4.4 Jitter Generation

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

#### Measured Frequency-Step Results

The CLK period was measured by extracting consecutive rising-edge timestamps from the generated VCD waveform.

| Measurement | Theoretical Value | Measured Value |
|---|---:|---:|
| Baseline CLK period | 35.41625 ns | 35.416 ns |
| Transition CLK period | 27.752125 ns | 27.752 ns |
| New steady-state CLK period | 28.333 ns | 28.334 ns |

**Observation:**

Before the frequency step, the generated CLK period was approximately 35.416 ns.

After the 25% increase in REF frequency, the generated CLK period settled at approximately 28.334 ns.

An intermediate CLK period of 27.752 ns was also observed during the transition. This occurred because the REF toggle forced at 30 µs created a shortened half-cycle. The PLL measured the interval between the surrounding REF rising edges and temporarily calculated a CLK period of approximately 27.752 ns.

Once the next complete REF period was measured, the CLK period settled to approximately 28.334 ns.

**Measured waveform evidence:**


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

### 5.4 Smoothed PLL Simulation

The smoothed PLL model was simulated using the modified `avsdpll.v` behavioural model and `testbench_jitter.v` testbench.

The same reference frequency step and ±2% reference clock jitter stimulus were applied to evaluate the effect of weighted averaging on the generated clock.

The simulation duration was extended to 150 µs to allow the smoothed output clock period to approach its new steady-state value after the frequency step.

The generated CLK waveform was then analysed using GTKWave, and VCD-based Python measurements were performed over the settled interval of 140–145 µs.

These measurements were used to evaluate the mean period, minimum period, maximum period, peak-to-peak variation and RMS period jitter.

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


### Prediction and Calculations
<img width="1200" height="1600" alt="image" src="https://github.com/user-attachments/assets/d3d6b476-8c44-4b30-8515-71d53b2cabfa" />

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

The simulation outputs were verified using GTKWave and Python-based analysis of the generated VCD files.

**1. Baseline Simulation**

The baseline waveform confirms that the CLK period settles at approximately 35.416 ns.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/951caa77-1c44-49dd-b6f9-36cfa67db6de" />


**2. Frequency-Step Simulation**

The frequency-step waveform shows the CLK response before and after the REF frequency transition at 30 µs.
<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/88507c8d-8d8e-4b99-a407-2dae735e0b6a" />


**3. CLK Period Measurement Using Python**

A Python script was used to extract consecutive CLK rising-edge timestamps from the VCD file and calculate the corresponding CLK periods.
<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/68409e7e-86ec-4345-bca9-8d7571b5fdad" />


The measured results are:

| Measurement | CLK Period |
|---|---:|
| Baseline | 35.416 ns |
| Transition | 27.752 ns |
| New steady state | 28.334 ns |

**4. CLK Jitter Measurement Using Python**

The CLK period variation was analysed using Python by extracting consecutive rising-edge timestamps from `jitter_sim.vcd`.

The following parameters were measured before and after the REF frequency step:

| Parameter | Before REF Step | After REF Step |
|---|---:|---:|
| Mean CLK period | 35432.35 ps | 28348.01 ps |
| Minimum period | 34784 ps | 27784 ps |
| Maximum period | 36058 ps | 28876 ps |
| Peak-to-peak variation | 1274 ps | 1092 ps |
| RMS period jitter | 275.93 ps | 232.43 ps |

The RMS period jitter was calculated as the root-mean-square deviation of the measured CLK periods from their respective mean values.

These measurements represent the original, unsmoothed PLL model.

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/1621b3e3-2f94-4172-a3d0-fc3935da86ba" />

### 6.4 Smoothed PLL Model – Simulation Results

The smoothed PLL model was evaluated using the weighted averaging mechanism implemented in `avsdpll.v`. The same 25% reference frequency step and ±2% random reference clock jitter stimulus were applied.

The simulation was extended to 150 µs to observe the output clock after it approached its new steady-state condition.

The generated CLK waveform was inspected using GTKWave. Since the original and smoothed models operate at nearly the same frequency, their differences may not be easily distinguishable at a broad waveform scale. Therefore, detailed period measurements were also performed using Python scripts on the generated VCD files.

**Original Model Waveform** and *Smoothed Model Waveform**

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/5c08b96f-2799-4021-9ba5-bc8a9a598331" />

### 6.5 Original vs Smoothed Jitter Comparison

To evaluate the effectiveness of weighted averaging, the original and smoothed PLL models were compared over the same settled measurement interval of 140–145 µs.

Python-based VCD analysis was used to calculate the mean, minimum, maximum, peak-to-peak variation and RMS period jitter.

| Measurement | Original Model | Smoothed Model |
|---|---:|---:|
| Mean period | 28269.34 ps | 28382.28 ps |
| Minimum period | 27858 ps | 28370 ps |
| Maximum period | 28620 ps | 28394 ps |
| Peak-to-peak variation | 762 ps | 24 ps |
| RMS period jitter | 243.71 ps | 5.18 ps |

**1. Original Model – Python Jitter Measurement**

The original PLL model was analysed over the settled interval of 140–145 µs.

<img width="1600" height="900" alt="image" src="https://github.com/user-attachments/assets/ff7d8069-c37a-4c7b-8b84-3d6c647f16ab" />

**2. Smoothed Model – Python Jitter Measurement**

The smoothed PLL model was analysed over the same 140–145 µs settled interval to ensure a fair comparison.

The measured results were:

- Mean period: 28382.28 ps
- Minimum period: 28370 ps
- Maximum period: 28394 ps
- Peak-to-peak variation: 24 ps
- RMS period jitter: 5.18 ps

These measurements show that weighted averaging significantly reduces cycle-to-cycle CLK period variation.

**3. Handwritten RMS Jitter Reduction Calculation**

The percentage reduction in RMS period jitter was calculated using:

\[
\text{RMS Jitter Reduction (\%)} =
\frac{\text{Original RMS Jitter}-\text{Smoothed RMS Jitter}}
{\text{Original RMS Jitter}}\times100
\]

\[
=\frac{243.71-5.18}{243.71}\times100
\]

\[
=97.87\%
\]

<img width="1080" height="1296" alt="image" src="https://github.com/user-attachments/assets/8d140a6e-0718-47b4-80d0-4ddb4b76fb41" />

## 7. Project Files

The following files are included in this project:

| File Name | Description |
|---|---|
| `readme.md` | Project documentation |
| `avsdpll.v` | Behavioural PLL model with weighted period averaging |
| `avsdpll_baseline.v` | Original baseline PLL model |
| `avsddac.v` | DAC behavioural model |
| `clk_gate.v` | Clock-gating module |
| `rvmyth.v` | Generated RISC-V processor RTL |
| `vsdbabysoc.v` | VSDBabySoC top-level module |
| `testbench_baseline.v` | Baseline simulation testbench |
| `testbench_step.v` | Frequency-step simulation testbench |
| `testbench_jitter.v` | Smoothed PLL jitter simulation testbench |
| `testbench_jitter_original.v` | Original PLL jitter comparison testbench |

## 8. References and Observations

The experiment demonstrates the relationship between reference clock frequency, output clock period and timing variations.

The key observations are:

- Increasing REF frequency reduces the REF clock period.
- The behavioural PLL updates its output CLK period based on the measured REF period.
- Random REF timing variations produce variations in the generated CLK period.
- The original model directly updates its output period, allowing it to track REF variations.
- Weighted averaging reduces cycle-to-cycle period variations by filtering sudden changes in the measured REF period.
- The smoothing mechanism also introduces a slower response to frequency changes.

The experiment highlights the importance of clock stability, jitter analysis and timing behaviour in digital systems.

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

The simulations demonstrate that the behavioural PLL model tracks changes in the reference clock period. Random variations in REF timing are also reflected in the generated CLK period because the original model directly updates the output period using each measured REF period. In contrast, the smoothed model uses weighted averaging to reduce the effect of REF timing variations. This reduces cycle-to-cycle jitter but introduces a slower response to frequency changes.

### 9.5 Think and answer
<img width="793" height="698" alt="image" src="https://github.com/user-attachments/assets/c20500bd-41ae-4a56-b2ae-311a89dd5906" />


## 10. Conclusion

The behavioural PLL simulation demonstrated the response to a 25% REF frequency increase and ±2% random REF jitter.

The generated CLK period changed from approximately 35.416 ns to 28.333 ns following the reference frequency step, closely matching the theoretical prediction.

The original PLL model showed measurable output period variations due to random reference clock timing changes. To study jitter reduction, a weighted averaging mechanism using the 0.99/0.01 equation was implemented.

Over the same settled measurement interval of 140–145 µs, the original model showed an RMS period jitter of 243.71 ps, while the smoothed model showed 5.18 ps. This corresponds to an approximately 97.87% reduction.

The experiment demonstrates that weighted averaging can significantly reduce output clock period variations, although it introduces a slower response to changes in the reference frequency.

Overall, the project provided practical insight into PLL frequency tracking, clock jitter measurement and the trade-off between clock stability and response time.

---

<img width="1216" height="1600" alt="image" src="https://github.com/user-attachments/assets/bd629401-5e62-4ad1-9f36-8d08efe8219e" />

---

**Project:** VSDBabySoC – PLL Frequency Step and Jitter Analysis  
**Simulation:** Icarus Verilog  
**Waveform Viewer:** GTKWave  
**Platform:** Ubuntu Linux
