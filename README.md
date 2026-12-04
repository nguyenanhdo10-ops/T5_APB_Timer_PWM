# T5 - APB Timer, PWM and Interrupt Controller

## 1. Project Overview

This project implements an APB-based Timer, PWM, and Interrupt Controller using Verilog HDL on the Terasic DE2-115 FPGA development board.

The system is designed as part of the Digital System Design (DSD) course.

## 2. Hardware Platform

| Item | Specification |
|---|---|
| FPGA Board | Terasic DE2-115 |
| FPGA Family | Cyclone IV E |
| FPGA Device | EP4CE115F29C7 |
| Clock Frequency | 50 MHz |
| HDL | Verilog-2001 |

## 3. Main Features

- APB interface for memory-mapped register access
- Two programmable timer modules
- Timer prescaler and periodic/one-shot operation
- Four-channel PWM generator
- Programmable PWM period and duty cycle
- Interrupt controller
- FPGA LED and GPIO output demonstration

## 4. Project Architecture

The system consists of the following modules:

- APB Slave Interface
- Register Interface
- Timer 0
- Timer 1
- PWM Generator
- Interrupt Controller
- Top-Level Integration Module

## 5. Project Structure

```text
T5_APB_Timer_PWM/
├── rtl/
├── testbench/
├── constraints/
├── docs/
├── images/
└── README.md
```

## 6. Development Tools

- Intel Quartus II
- ModelSim / Icarus Verilog
- EDA Playground

## 7. Verification

Simulation waveforms, testbench results, and FPGA implementation results will be added after verification.

## 8. Authors

- Nguyen Anh Do
- Lu Dang Quang Tien

## 9. Project Status

Digital System Design Academic Project.
