# Ferry Pier Turnstile System (Two DMC8 Processors)

Microprocessors and Microcontrollers – Final Project
DEEDS Digital Circuit Simulator · DMC8 Assembly

| Name | Student ID |
|---|---|
| Abdullah Esad Demirci | 23040102046 |
| Beren Güzen | 24040102019 |
| Doğukan Yüşa Boz | 23040102033 |
| İrem Sevim | 23040102076 |
| Betül Varol | 23040102064 |

## What the project does

A turnstile at a ferry pier lets passengers board until the ferry is full.

- **CPU1_Turnike** polls the turnstile buttons and opens (green LED) or locks (red LED) the turnstile.
- **CPU2_Iskele** keeps the number of free seats (capacity 9), shows it on a 7-segment display and tells CPU1 when the ferry is full.
- The two processors exchange data with a **four-phase bidirectional handshake (STB / ACK)**. All inputs are read by **polling**.

| Control | Effect |
|---|---|
| `YOLCU` button | Passenger: uses 1 seat |
| `BISIKLET` button | Passenger with a bicycle: uses 2 seats |
| `KALKIS` button | Ferry departs: free seats go back to 9 |
| `YESIL_ACIK` LED | Turnstile open (request accepted) |
| `KIRMIZI_KILIT` LED | Turnstile locked (not enough seats) |
| `BOS_KOLTUK` display | Number of free seats |

## Folder contents

```
hardware/
  vapur_iskelesi.pbs      DEEDS-DcS circuit (two DMC8 boards + buttons, LEDs, display)
assembly/
  turnike_cpu1.mc8        Deeds-McE project for CPU1 (turnstile)
  iskele_cpu2.mc8         Deeds-McE project for CPU2 (pier / ferry)
  turnike_cpu1.asm        CPU1 source code (plain text copy)
  iskele_cpu2.asm         CPU2 source code (plain text copy)
report/
  Final_Project_Report.pdf
  Final_Project_Report.docx
images/
  circuit.png             Screenshot of the running circuit
README.md
```

## How to run

Requirements: Deeds suite (Deeds-DcS and Deeds-McE) on Windows, from https://www.digitalelectronicsdeeds.com

1. Keep `hardware/` and `assembly/` in the same parent folder as in this repository.
2. Open `hardware/vapur_iskelesi.pbs` in **Deeds-DcS**.
3. Load the programs into the two microcomputers (needed if the folder was moved):
   - Double-click the **CPU1_Turnike** board → **Load Project...** → select `assembly/turnike_cpu1.mc8` → confirm.
   - Double-click the **CPU2_Iskele** board → **Load Project...** → select `assembly/iskele_cpu2.mc8` → confirm.
4. Start the simulation: **Simulation → Start Animation** (F9).
5. **Important:** turn on the clock animation and set the speed, otherwise the processors stay in the start-up sequence or run too slowly to see the buttons:
   - Click the clock-animation button in the bottom bar (or **Simulation → Enable Clock Animation**, Ctrl+K).
   - Select **× 5** and drag the speed slider fully to the right, so the box shows **120000 Hz**.
6. The display should show **9**. Press and hold a button for about half a second, then release it:
   - `YOLCU` → green LED while pressed, display goes down by 1.
   - `BISIKLET` → display goes down by 2.
   - When there is not enough space → red LED, display does not change.
   - `KALKIS` → display returns to 9.
7. Stop the simulation with **Esc** or **Simulation → Stop Animation**.

### Editing the code

Open a `.mc8` file in **Deeds-McE**, edit it in the *Code Editor* tab, assemble with **Project → Assemble** (Ctrl+F9), save, and load it again into the board in Deeds-DcS (step 3).

## Port map (DMC8 Basic System)

| CPU | Port | Bits | Signal |
|---|---|---|---|
| CPU1 | IA (00h) | 2 / 3 / 4 | ACK / DOLU (full) / BISIKLET_YOK (no room for bicycle) from CPU2 |
| CPU1 | IB (01h) | 0 / 4 | YOLCU button / BISIKLET button |
| CPU1 | OA (00h) | 0–1 | Seat request (1 or 2) → CPU2 |
| CPU1 | OB (01h) | 0 / 1 / 2 | STB → CPU2 / green LED / red LED |
| CPU2 | IA (00h) | 0–1 | Seat request from CPU1 |
| CPU2 | IB (01h) | 0 | STB from CPU1 |
| CPU2 | ID (03h) | 0 | KALKIS button |
| CPU2 | OB (01h) | 0 / 1 / 2 | ACK / DOLU / BISIKLET_YOK → CPU1 |
| CPU2 | OC (02h) | 0–3 | 7-segment display |

Notes:
- Reset and Int of both boards are tied to logic '1' (active-low inputs).
- DEEDS stops the simulation when a port being read has an undefined input line, so unused input lines of IA, IB and ID are tied to a neighbouring used line. The code ignores them with AND masks.

## Handshake (CPU1 → CPU2)

| Phase | CPU1 (sender) | CPU2 (receiver) |
|---|---|---|
| 0 | waits for ACK = 0, writes data to OA | polling |
| 1 | STB = 1 | sees STB = 1, reads data, updates seat count |
| 2 | waits for ACK = 1 | updates display and status lines, ACK = 1 |
| 3 | STB = 0 | sees STB = 0, ACK = 0 |
