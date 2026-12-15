# Factorial Calculator (8086 Assembly)

COAL Semester Project, Fall 2026

- **Course:** Computer Organization and Assembly Language (COAL)
- **Instructor:** Ameena Saeed
- **Group number:** 10

## About

An interactive factorial calculator for n = 0 to 8, written in 8086 assembly for emu8086. It writes directly to video memory (segment B800h), shows every multiplication step on screen, and keeps a bubble-sorted table of the five largest results.

The limit is 8 because a 16-bit register holds at most 65535. 8! = 40320 fits, but 9! = 362880 does not, so larger numbers show an "Out of bound" message. Negative numbers are rejected too.

## Group members

| Name | Enrollment number | GitHub |
| --- | --- | --- |
| M. Muneeb Anwar | 01-135241-037 | [@Muneeb-09](https://github.com/Muneeb-09) |
| M. Ali Rizwan | 01-135241-008 | @username2 |
| Mark Nasir | 01-135241-027 | @username3 |

## How to run

1. Open `FactorialCalculator_small.asm` in emu8086.
2. Click **emulate**, then **run**.
3. Click the emulator screen window, type a number from 0 to 8 and press **Enter**.
4. Press any key to calculate another number, or **Q** / **Esc** to quit.

## Features

- Direct video memory output with colours (R1)
- Variables, input buffer and result table in the data segment, using direct, register-indirect and indexed addressing (R2)
- Signed jumps to reject negative input, unsigned jumps for digits and results (R3)
- Main loop, nested delay loops and state jumps (R4)
- Bubble sort of the top five results (R5)
- Procedures with stack parameters and local variables: `PutChar`, `PrintNumber`, `PrintString`, `ClearCells`, `Factorial` (R6)
- ASCII input and output conversion (R7)
- Documented memory map with a worked physical address (R8)
- Multiplication, division and shifts (R9)

## Controls

| Key | Action |
| --- | --- |
| 0 to 9 | Type the number |
| Backspace | Delete the last character |
| Enter | Calculate |
| Any key | Next round, after a result |
| Q or Esc | Quit |

## Files

| File | Description |
| --- | --- |
| `FactorialCalculator_small.asm` | Commented source code |
| `README.md` | This file |
