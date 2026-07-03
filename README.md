# AES-128 Encryption Accelerator on FPGA

This project implements the **Advanced Encryption Standard (AES-128)** encryption algorithm in **Verilog HDL** and deploys it on the **ZedBoard (Xilinx Zynq-7000 FPGA)** using **AMD Vivado 2025.1**.

The design performs hardware-based AES-128 encryption on 128-bit plaintext using a 128-bit secret key, demonstrating the advantages of FPGA-based cryptographic acceleration such as high performance, parallel processing, and low latency.

## Features

* AES-128 encryption implemented in Verilog HDL
* FPGA implementation on ZedBoard (Zynq-7000 XC7Z020)
* Developed using AMD Vivado 2025.1
* Functional simulation and waveform verification
* RTL analysis, synthesis, implementation, and bitstream generation
* Modular hardware architecture for easy understanding and modification
* Includes testbench for functional verification

## Tools & Technologies

* Verilog HDL
* AMD Vivado 2025.1
* ZedBoard (Zynq-7000 XC7Z020CLG484-1)
* FPGA Design & Digital Logic

## Project Structure

* `aes128.v` – AES-128 encryption core
* `top_aes.v` – Top-level module
* `tb_aes128.v` – Testbench for simulation
* `top_aes.xdc` – ZedBoard pin constraints
* Simulation waveforms and implementation reports

## Applications

* Secure communication systems
* Embedded security
* IoT device encryption
* Hardware cryptography
* FPGA-based security research

This project was developed as part of an FPGA and Digital Hardware Design learning initiative to explore hardware implementation of modern cryptographic algorithms.
