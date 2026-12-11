# Design and Verification of a Small SRAM Controller with BIST

## 1. Project Overview

This project implements and verifies a small SRAM controller integrated with a Built-In Self-Test (BIST) engine using Verilog/SystemVerilog.

The design includes a behavioural SRAM model, SRAM controller, March C− BIST engine, CPU/BIST request multiplexer and an integrated top-level module.

## 2. Project Structure

```text
SOC_EL/
│
├── P23_SoC_EL_Code/
│   ├── RTL/
│   │   ├── sram_model.sv
│   │   ├── sram_controller.sv
│   │   ├── sram_system.sv
│   │   ├── bist_controller.sv
│   │   ├── cpu_bist_mux.sv
│   │   └── design.sv
│   │
│   ├── Testbench/
│   │   └── testbench.sv
│   │
│   └── README.md
│
├── P23_SoC_EL_Data/
│   ├── Simulation_Logs/
│   │   ├── EXP_00_FAULT_FREE.log
│   │   └── EXP_01_to_EXP_08/
│   │
│   ├── Coverage_Reports/
│   │   └── EXP_00_Functional_Coverage.txt
│   │   └── EXP_01_to_EXP_08/
│   │
│   ├── Waveforms/
│   │   ├── VCD_Files/
│   │   └── EPWave_Screenshots/
│   │
│   └── Test_Vectors/
│       └── March_C_Minus_Sequence.txt
│
├───P23_SoC_EL_Presentation.pptx
│
├── P23_SoC_EL_Paper.pdf
│
└── README.md
```

## 3. Design Modules

| File | Description |
|---|---|
| `sram_model.sv` | Behavioural SRAM model |
| `sram_controller.sv` | SRAM access controller |
| `sram_system.sv` | Integration of SRAM controller and memory model |
| `bist_controller.sv` | March C− FSM, address generator, data generator and comparator |
| `cpu_bist_mux.sv` | Selects between CPU and BIST requests |
| `design.sv` | Top-level integrated design |
| `testbench.sv` | Integrated simulation testbench |

## 4. Simulation Environment

The project was developed and simulated using:

- EDA Playground
- Icarus Verilog
- EPWave for waveform inspection

**Simulation configuration:**
- Address width: 8 bits
- Data width: 8 bits
- SRAM depth: 4 locations in the integrated testbench

## 5. Running the Simulation

### Using EDA Playground

1. Open EDA Playground.
2. Select SystemVerilog as the design language.
3. Add all six RTL source files in separate design tabs.
4. Add `testbench.sv` in the testbench editor.
5. Select Icarus Verilog as the simulator.
6. Enable waveform dumping and run the simulation.

### Using a Local Icarus Verilog Installation

From the project directory, run:

```bash
iverilog -g2012 -Wall -o sim.out \
RTL/sram_model.sv \
RTL/sram_controller.sv \
RTL/sram_system.sv \
RTL/bist_controller.sv \
RTL/cpu_bist_mux.sv \
RTL/design.sv \
Testbench/testbench.sv

vvp sim.out
```

## 6. Waveform Inspection

The testbench generates a VCD waveform file named `dump.vcd`.

The waveform can be opened using a compatible waveform viewer such as EPWave or GTKWave.

## 7. Verification

The integrated testbench checks:

- Completion of the expected March C− operations.
- Detection status of the BIST engine.
- Successful completion of the BIST sequence.

Fault-injection experiments were conducted for the implemented SRAM fault models. Refer to the accompanying project data and simulation logs for the corresponding results.

## 8. Important Note

The SRAM is represented using a behavioural model. The reported results are simulation-based; they should not be interpreted as results from physical SRAM silicon or FPGA hardware implementation.
