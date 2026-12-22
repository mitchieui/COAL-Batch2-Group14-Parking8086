# 8086 Parking Lot Ticketing & Fee Calculator

An Intel 8086 assembly program for **emu8086** that manages a 10-slot parking lot. It issues tickets, tracks occupied slots, calculates fees at checkout, and reports revenue for the current session.

## BSCS 3-2 · Batch 2 · Group 14

| Member | Contribution |
| --- | --- |
| Antolin, Anicah Kim | Ticket search, checkout, and fee calculation |
| Bon, Armon Andrei | Ticket validation, receipt, and program loop |
| Montales, Mitch | Vehicle entry and slot map subroutines |

## How to run

1. Open [Parking8086.asm](Parking8086.asm) in **emu8086**. [Parking8086.txt](Parking8086.txt) is an identical plain-text copy for reading or submission.
2. Select **Emulate** (`F5`), then **Run**.
3. Enter a menu number and press **Enter**. After viewing a result, press any key to return to the menu.

Each run starts with an empty lot and zero totals. All records stay in memory until the program exits. The daily summary covers one run, even if a checkout crosses midnight.

## Main menu

| Choice | Action | What happens |
| --- | --- | --- |
| `1` | Log vehicle entry | Assigns the first vacant slot and issues a ticket. A full lot rejects new entries. |
| `2` | Check out a vehicle | Looks up the ticket, asks for the exit hour, prints a receipt with the slot number, records the fee, and frees the slot. |
| `3` | View the slot map | Shows slots `01`–`10`, their status, the details of each parked vehicle, and current occupancy. |
| `4` | Search by ticket ID | Shows the active ticket and its slot without checking out the vehicle. |
| `5` | View the daily summary | Shows current occupancy, total entries, entries by vehicle type, and revenue collected at checkout. |
| `6` | Exit | Ends the session and returns to DOS. |

### Input and controls

- **Ticket ID** must be four digits from `1001` to `9999`. An active ID cannot be issued twice. Checkout makes it available again.
- **Plate or owner** accepts 1–12 printable ASCII characters, including at least one non-space character.
- **Entry and exit hours** accept whole hours from `0` to `23`. Both `9` and `09` mean 9 AM.
- **Backspace** erases one character. **Esc** clears the current field.
- At any **ticket ID** prompt, enter a single `0` and press **Enter** to return directly to the menu. This cancels entry, checkout, or search without changing any records.

## Parking fees

| Code | Vehicle type | Hourly rate |
| --- | --- | ---: |
| `1` | Motorcycle | 30 |
| `2` | Sedan / Car | 50 |
| `3` | SUV / Van | 80 |

**Total fee = billable hours × hourly rate + surcharge**

For a same-day stay, subtract the entry hour from the exit hour. Matching hours incur a one-hour minimum. An earlier exit hour means the vehicle stayed overnight, so the duration is `24 − entry hour + exit hour`.

The program adds **150 once** for an overnight stay or a stay longer than eight hours, even when both conditions apply.

| Stay | Billable hours | Surcharge | Total |
| --- | ---: | ---: | ---: |
| Motorcycle, 09:00 to 09:00 | 1 | 0 | 30 |
| Sedan, 09:00 to 17:00 | 8 | 0 | 400 |
| Sedan, 09:00 to 18:00 | 9 | 150 | 600 |
| SUV, 22:00 to 04:00 | 6 | 150 | 630 |

## Sample session

Start with an empty lot and choose `1` to issue a ticket.

```text
Enter Choice: 1

Enter Ticket ID (1001-9999, 0 for menu): 4002
Enter Plate / Owner (1-12 chars): XYZ-9876
Select Vehicle Type [1-Moto, 2-Sedan, 3-SUV]: 3
Enter Entry Hour (0-23): 22
[OK] Ticket 4002 issued. Assigned to Slot 1.
```

Choose `3` to view the slot map. The first two rows show the occupied slot and the next available slot.

```text
SLOT  STATUS      TICKET  PLATE/OWNER   TYPE        ENTRY
-----------------------------------------------------------
 01   [OCCUPIED]  4002    XYZ-9876      SUV/Van     22:00
 02   [VACANT]    ----    ------------  ----------  --:--
```

Choose `2`, enter ticket `4002`, and enter `4` as the exit hour.

```text
Enter Exit Hour (0-23): 4
---------------- PARKING RECEIPT | SLOT 01 ----------------
Ticket ID         : 4002
Plate / Owner     : XYZ-9876
Vehicle Type      : SUV/Van     (80/hr)
Entry to Exit     : 22:00 to 04:00
Billable Hours    : 6
Base Parking Fee  : 6 x 80 = 480
Surcharge         : 150  (overnight)
-----------------------------------------------------------
TOTAL FEE DUE     : 630
===========================================================
[OK] Checkout complete. Slot 1 is now VACANT.
```

Choose `5` to confirm that occupancy is now **0/10**, the session has served **1 SUV**, and revenue is **630**.

## Data structures

The program stores slot records in parallel arrays in the `.DATA` segment. Array indexes `0`–`9` correspond to slots `01`–`10`.

| Variable | Declaration | Purpose |
| --- | --- | --- |
| `TICKET_IDS` | `DW 10 DUP(0)` | Active ticket IDs. A zero marks a vacant slot. |
| `PLATE_STRS` | `DB 120 DUP(' ')` | Ten 12-byte fields padded with spaces. Each starts at `index × 12`. |
| `VEH_TYPE` | `DB 10 DUP(0)` | Vehicle code for each slot. |
| `ENTRY_HOUR` | `DB 10 DUP(0)` | Entry hour for each slot. |
| `HOURLY_RATES` | `DW 30, 50, 80` | Hourly rates in vehicle code order. |
| `OCCUPIED_SLOTS` | `DW 0` | Current number of parked vehicles. |
| `VEHICLES_SERVED` | `DW 0` | All successful entries, including vehicles still parked. |
| `TYPE_COUNT` | `DW 0, 0, 0` | Entry counts for motorcycles, sedans, and SUVs. |
| `TOTAL_REVENUE` | `DW 0` | Low 16 bits of the 32-bit revenue total. |
| `REVENUE_HI` | `DW 0` | High 16 bits of the same total, updated on carry. |
