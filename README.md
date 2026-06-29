# Smart Elevator Controller — Verilog HDL

A synthesizable, FSM-based elevator controller for a 5-floor building, designed in Verilog-2001.
Built as a modular RTL project suitable for FPGA implementation and academic demonstration.

---

## Project Overview

This project implements a complete digital controller for a 5-floor elevator system.
The design uses a 7-state Finite State Machine (FSM) at its core, supported by dedicated
submodules for request management, motor control, and door sequencing.

The SCAN scheduling algorithm (the same algorithm used in real elevator systems) ensures
that all floor requests are served efficiently without starvation — the elevator serves
all requests in the current direction before reversing.

---

## Features

- 5-floor support: Ground (0), Floor 1, Floor 2, Floor 3, Floor 4
- Inside cabin floor request buttons (one per floor)
- Outside hall call buttons: Up (floors 0–3) and Down (floors 1–4)
- SCAN scheduling: serves requests in current direction before reversing
- Automatic door open / hold / close sequence with parameterized timing
- Door obstruction sensor: resets hold timer until obstruction clears
- Emergency stop: immediately halts motor, ignores all requests until reset
- Synthesizable Verilog-2001: compatible with Xilinx, Intel/Altera, and open-source flows
- 7-segment display encoder for FPGA board demonstration
- Modular design: 5 submodules + top-level + testbench

---

## State Diagram (ASCII)

```
                         rst
                          |
                          v
                       +------+
              +------->| IDLE |<--------------------------+
              |        +------+                           |
              |          |   |                            |
              | !req    req  req_at_current               |
              | _pend  >cur  (serve here)                 |
              |  (any)  |   |                             |
              |         |   v                             |
              |         |  +---------------+              |
              |         |  | DOOR OPENING  |              |
              |         |  +---------------+              |
              |         |         | (1 cycle)             |
              |         |         v                       |
              |         |  +---------------+              |
              |         |  |   DOOR OPEN   |              |
              |         |  +---------------+              |
              |         |         | timer==0              |
              |         |         | & !obstruct           |
              |         |         v                       |
              |         |  +---------------+  seq_done    |
              |         |  | DOOR CLOSING  |------------->+
              |         |  +---------------+
              |         |
       next < cur       v
              |    +------------+    floor_reached
              |    | MOVING UP  |-------------------> DOOR OPENING
              |    +------------+
              |
              |    +--------------+   floor_reached
              +--->| MOVING DOWN  |----------------> DOOR OPENING
                   +--------------+

  emergency (from ANY state)
              |
              v
         +----------+
         | EMERGENCY |  <-- motor off, door closed, LED on
         +----------+
              |
             rst
              |
              v
           IDLE
```

**State transition summary:**

| From State   | Condition                        | To State      |
|--------------|----------------------------------|---------------|
| IDLE         | req_at_current                   | DOOR_OPENING  |
| IDLE         | req_pending & next > current     | MOVING_UP     |
| IDLE         | req_pending & next < current     | MOVING_DOWN   |
| MOVING_UP    | floor_reached                    | DOOR_OPENING  |
| MOVING_UP    | !req_pending                     | IDLE          |
| MOVING_DOWN  | floor_reached                    | DOOR_OPENING  |
| MOVING_DOWN  | !req_pending                     | IDLE          |
| DOOR_OPENING | (always)                         | DOOR_OPEN     |
| DOOR_OPEN    | timer == 0 & !door_obstruct      | DOOR_CLOSING  |
| DOOR_CLOSING | door_seq_done                    | IDLE          |
| ANY          | emergency == 1                   | EMERGENCY     |
| EMERGENCY    | rst == 1                         | IDLE          |

---

## Working Principle

### Request Handling
All floor requests — whether from inside the cabin (`floor_req`) or from hall buttons
(`call_up`, `call_dn`) — are merged into a single 5-bit `req_active` register inside
`RequestManager`. Each bit corresponds to one floor. A bit is set when a button is
pressed and cleared when the elevator arrives at that floor.

### SCAN Scheduling
The `RequestManager` implements the SCAN algorithm:
1. Compute which floors have requests **ahead** in the current direction.
2. If any exist, pick the nearest one as `next_floor`.
3. If none exist in the current direction, scan the opposite direction.
4. The `StateMachine` latches the last movement direction in `dir_up`.

### Door Sequencing
When the elevator arrives at a requested floor, the FSM enters `DOOR_OPENING`.
`DoorController` runs a three-phase sequence:
- **Opening** (1 cycle): door transitions from closed to open.
- **Open** (DOOR_OPEN_CYCLES): door holds open; timer resets on obstruction.
- **Closing** (1 cycle): door closes; `door_seq_done` pulses to FSM.

### Safety Interlocks
- `motor_inhibit` is high by default; only de-asserted in MOVING_UP / MOVING_DOWN states.
- Emergency is checked **before** the FSM case statement — it overrides all states instantly.
- Motor signals `motor_up` and `motor_dn` are mutually exclusive by design.

---

## Input Signals

| Signal         | Width | Description                                      |
|----------------|-------|--------------------------------------------------|
| `clk`          | 1     | System clock (active rising edge)                |
| `rst`          | 1     | Active-high synchronous reset                    |
| `emergency`    | 1     | Emergency stop (active high)                     |
| `door_obstruct`| 1     | Door obstruction sensor (active high)            |
| `floor_req`    | 5     | Cabin buttons: bit i = request for floor i       |
| `call_up`      | 4     | Hall up buttons: bit i = up call from floor i    |
| `call_dn`      | 4     | Hall down buttons: bit i = down call from floor i+1 |

---

## Output Signals

| Signal         | Width | Description                                      |
|----------------|-------|--------------------------------------------------|
| `motor_up`     | 1     | Motor drive: move upward                         |
| `motor_dn`     | 1     | Motor drive: move downward                       |
| `door_open`    | 1     | Door is open or opening                          |
| `door_opening` | 1     | Door is actively opening                         |
| `door_closing` | 1     | Door is actively closing                         |
| `emergency_led`| 1     | Emergency state indicator LED                    |
| `current_floor`| 3     | Current floor number (binary, 0–4)               |
| `seg_floor`    | 7     | 7-segment display encoding of current floor      |

---

## Folder Structure

```
smart-elevator-controller/
├── src/
│   ├── RequestManager.v       # Floor request queue + SCAN scheduling
│   ├── DoorController.v       # Timer-based door open/hold/close FSM
│   ├── MotorController.v      # Floor tracking + motor drive signals
│   ├── StateMachine.v         # 7-state top-level FSM
│   ├── ElevatorController.v   # Structural integration of all submodules
│   └── TopModule.v            # FPGA top-level + 7-segment encoder
├── testbench/
│   └── tb_Elevator.v          # Comprehensive simulation testbench
├── docs/
│   └── README.md              # This file
└── sim/
    └── elevator_sim.vcd       # Generated waveform (after simulation)
```

---

## How to Compile

### Using Icarus Verilog (free, recommended for students)

```bash
# Install Icarus Verilog (Ubuntu/Debian)
sudo apt install iverilog gtkwave

# Compile all source files and testbench
iverilog -o sim/elevator_sim \
    src/RequestManager.v \
    src/DoorController.v \
    src/MotorController.v \
    src/StateMachine.v \
    src/ElevatorController.v \
    src/TopModule.v \
    testbench/tb_Elevator.v

echo "Compilation successful"
```

### Using ModelSim / QuestaSim

```tcl
# In ModelSim console:
vlib work
vlog src/RequestManager.v
vlog src/DoorController.v
vlog src/MotorController.v
vlog src/StateMachine.v
vlog src/ElevatorController.v
vlog src/TopModule.v
vlog testbench/tb_Elevator.v
```

---

## How to Simulate

### Icarus Verilog + GTKWave

```bash
# Run simulation (generates elevator_sim.vcd)
cd sim
vvp elevator_sim

# View waveforms in GTKWave
gtkwave elevator_sim.vcd
```

**Recommended GTKWave signals to add:**
```
tb_Elevator/clk
tb_Elevator/rst
tb_Elevator/emergency
tb_Elevator/u_dut/current_floor
tb_Elevator/u_dut/motor_up
tb_Elevator/u_dut/motor_dn
tb_Elevator/u_dut/door_open
tb_Elevator/u_dut/emergency_led
tb_Elevator/u_dut/u_elevator/u_fsm/state
tb_Elevator/u_dut/u_elevator/u_req_mgr/req_active
```

### ModelSim

```tcl
# In ModelSim console (after compiling):
vsim work.tb_Elevator
add wave -radix unsigned /tb_Elevator/u_dut/current_floor
add wave /tb_Elevator/u_dut/motor_up
add wave /tb_Elevator/u_dut/motor_dn
add wave /tb_Elevator/u_dut/door_open
add wave /tb_Elevator/u_dut/emergency_led
add wave -radix binary /tb_Elevator/u_dut/u_elevator/u_fsm/state
run -all
```

### Expected Console Output

```
=== TEST 1: Reset and Idle ===
PASS: System idle at floor 0 after reset

=== TEST 2: Single Request — Floor 3 ===
PASS: Elevator reached floor 3

=== TEST 3: Moving Up — Floor 1 then Floor 4 ===
PASS: Reached floor 4 via SCAN (served floor 1 first)

=== TEST 4: Moving Down — Floor 4 to Floor 0 ===
PASS: Elevator moved down to floor 0

=== TEST 5: Multiple Requests — SCAN Scheduling ===
PASS: All floors served in SCAN order

=== TEST 6: Hall Call Buttons ===
PASS: Responded to hall up call at floor 2

=== TEST 7: Door Open and Auto-Close ===
PASS: Door open/close sequence completed

=== TEST 8: Door Obstruction ===
PASS: Door closed after obstruction cleared

=== TEST 9: Emergency Stop ===
PASS: Motor stopped, emergency LED on
PASS: Requests correctly ignored during emergency

=== TEST 10: Reset Clears Emergency ===
PASS: System recovered from emergency via reset

=== TEST 11: Return to Idle ===
PASS: Elevator returned to Idle after serving all requests

=== ALL TESTS COMPLETE ===
```

---

## FPGA Implementation Notes

Tested target boards:

| Board        | Device              | Clock    | Notes                        |
|--------------|---------------------|----------|------------------------------|
| Basys3       | Artix-7 XC7A35T     | 100 MHz  | Uses onboard 7-seg display   |
| DE10-Lite    | MAX 10 10M50DAF484  | 50 MHz   | Use PLL for clock generation |
| Nexys A7     | Artix-7 XC7A100T    | 100 MHz  | Full pin-compatible          |

For real-world timing, set `DOOR_OPEN_CYCLES` based on your clock frequency:

```verilog
// Example: 3-second door hold at 50 MHz
localparam DOOR_OPEN_CYCLES = 50_000_000 * 3; // 150,000,000 cycles
```

Use a clock divider or adjust `FLOORS_PER_CYCLE` similarly for realistic motor travel time.

---

## Future Improvements

The following features can be added to extend this project:

1. **Weight sensor input** — prevent movement if cabin is overloaded; keep door open.
2. **Priority override** — ground floor call always gets served within N cycles maximum.
3. **Display floor direction arrows** — add up/down LEDs outside each floor.
4. **Dual elevator coordination** — two cabins sharing one request pool, dispatched by proximity.
5. **Power-saving idle return** — return to ground floor after configurable idle timeout.
6. **UART status output** — stream current floor and state over serial for PC monitoring.
7. **Clock divider integration** — add a proper frequency divider so `DOOR_OPEN_CYCLES` maps to real seconds on any board clock.
8. **Formal verification** — write SystemVerilog assertions (SVA) to formally prove safety properties such as `motor_up` and `motor_dn` never both high simultaneously.

---

## Author

B.Tech Electrical Engineering Project
Designed using Verilog-2001 | Simulated with Icarus Verilog | Synthesizable on Xilinx / Intel FPGAs

