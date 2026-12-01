# Single-Cycle RISC-V (RV32I) Processor on Basys 3 FPGA

## Repository Structure
- `RTL/`: Single-cycle RV32I processor Verilog modules (1 MHz clock, memory-mapped I/O, extended with `LUI`, `BLT`, and `ANDI`) and `.mem` program files.
- `TB/`: Behavioral simulation testbenches for Task 1 (Lab 10 Countdown FSM) and Task 2 (Insertion Sort).
- `Constraints/`: Basys 3 pin and 1 MHz clock constraint file (`Basys3.xdc`).
- `Assembly/`: RISC-V assembly programs for Venus simulation and FPGA execution.
