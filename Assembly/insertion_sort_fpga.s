# ==============================================================================
# Course Project Task 2b: Insertion Sort on 1 MHz Single-Cycle RISC-V Processor
# New Instructions Used: LUI (U-type), BLT (B-type), ANDI (I-type ALU)
# Memory Map (Lab 8 AddressDecoder):
#   0x000 - 0x1FF (0   - 511): Data Memory (Array at 0..19, Stack grows down from 512)
#   0x200 - 0x2FF (512 - 767): LEDs (Write Only)
#   0x300         (768)      : Switches[15:0] (Read Only)
#   0x304         (772)      : btnC Soft Reset Button (Read Only)
# ==============================================================================
.text
.globl main

main:
    addi x2, x0, 512            # sp = 512 (top of 512-byte Data Memory)
    addi x28, x0, 512           # x28 = LED address (0x200)
    addi x29, x0, 768           # x29 = Switch base (0x300); btnC at 4(x29) = 0x304

init_array:
    addi x19, x0, 0             # s3 = array base address (0x000)
    addi x5, x0, 9
    sw   x5, 0(x19)             # arr[0] = 9
    addi x5, x0, 3
    sw   x5, 4(x19)             # arr[1] = 3
    addi x5, x0, 7
    sw   x5, 8(x19)             # arr[2] = 7
    addi x5, x0, 1
    sw   x5, 12(x19)            # arr[3] = 1
    addi x5, x0, 5
    sw   x5, 16(x19)            # arr[4] = 5
    addi x20, x0, 20            # s4 = array byte length (5 * 4 = 20)

# --- PHASE 1: Display unsorted [9, 3, 7, 1, 5] on LED[3:0] until SW[0] == 1 ---
unsorted_cycle:
    addi x21, x0, 0             # byte offset = 0
unsorted_loop:
    add  x5, x19, x21           # &arr[i]
    lw   x6, 0(x5)              # arr[i]
    sw   x6, 0(x28)             # Display on LEDs (LED[15] = 0 -> Unsorted)
    jal  x1, delay              # ~0.52s delay at 1 MHz

    lw   x5, 0(x29)             # Read switches via MMIO
    andi x5, x5, 1              # [NEW INST 3: ANDI] mask SW[0]
    bne  x5, x0, run_sort       # If SW[0] == 1, run Insertion Sort

    addi x21, x21, 4            # offset += 4
    blt  x21, x20, unsorted_loop # [NEW INST 2: BLT] loop while offset < 20
    beq  x0, x0, unsorted_cycle

# --- PHASE 2: Execute Insertion Sort (Nested Procedures + Stack Frames) ---
run_sort:
    add  x10, x19, x0           # a0 = array base address
    add  x11, x20, x0           # a1 = byte length (20)
    jal  x1, insertion_sort

# --- PHASE 3: Display sorted [1, 3, 5, 7, 9] with LED[15] ON ---
    lui  x27, 8                 # [NEW INST 1: LUI] x27 = 0x00008000 (LED[15] = 1)
sorted_cycle:
    addi x21, x0, 0             # byte offset = 0
sorted_loop:
    add  x5, x19, x21           # &arr[i]
    lw   x6, 0(x5)              # sorted arr[i]
    or   x6, x6, x27            # Set LED[15] = 1 (Sorted indicator)
    sw   x6, 0(x28)             # Write to LEDs via MMIO
    jal  x1, delay              # ~0.52s delay at 1 MHz

    lw   x5, 4(x29)             # Poll btnC (0x304)
    bne  x5, x0, init_array     # If btnC pressed, reload unsorted array to re-demo

    addi x21, x21, 4            # offset += 4
    blt  x21, x20, sorted_loop  # [NEW INST 2: BLT] loop while offset < 20
    beq  x0, x0, sorted_cycle

# ==============================================================================
# insertion_sort(a0 = base, a1 = byte_len) - Non-leaf procedure using Stack
# ==============================================================================
insertion_sort:
    addi x2, x2, -16            # Allocate 16-byte stack frame
    sw   x1, 12(x2)             # Save ra
    sw   x8, 8(x2)              # Save s0 (base)
    sw   x9, 4(x2)              # Save s1 (byte_len)
    sw   x18, 0(x2)             # Save s2 (i_off)

    add  x8, x10, x0            # s0 = base
    add  x9, x11, x0            # s1 = byte_len
    addi x18, x0, 4             # s2 = i_off = 4 (index 1)

outer_loop:
    blt  x18, x9, do_insert     # [NEW INST 2: BLT] if i_off < byte_len, insert
    beq  x0, x0, sort_done

do_insert:
    add  x10, x8, x0            # a0 = base
    add  x11, x18, x0           # a1 = i_off
    jal  x1, insert_element     # Nested call: insert_element(base, i_off)
    addi x18, x18, 4            # i_off += 4
    beq  x0, x0, outer_loop

sort_done:
    lw   x18, 0(x2)             # Restore s2
    lw   x9, 4(x2)              # Restore s1
    lw   x8, 8(x2)              # Restore s0
    lw   x1, 12(x2)             # Restore ra
    addi x2, x2, 16             # Deallocate stack frame
    jalr x0, 0(x1)              # Return to caller

# ==============================================================================
# insert_element(a0 = base, a1 = i_off) - Leaf procedure using Stack
# ==============================================================================
insert_element:
    addi x2, x2, -16            # Allocate 16-byte stack frame
    sw   x8, 4(x2)              # Save s0 (key)
    sw   x9, 0(x2)              # Save s1 (j_off)

    add  x5, x10, x11           # t0 = base + i_off
    lw   x8, 0(x5)              # s0 = key = arr[i_off]
    addi x9, x11, -4            # s1 = j_off = i_off - 4

shift_loop:
    blt  x9, x0, place_key      # [NEW INST 2: BLT] signed check: if j_off < 0, stop
    add  x5, x10, x9            # t0 = base + j_off
    lw   x6, 0(x5)              # t1 = arr[j_off]
    blt  x8, x6, do_shift       # [NEW INST 2: BLT] if key < arr[j_off], shift right
    beq  x0, x0, place_key

do_shift:
    sw   x6, 4(x5)              # arr[j_off + 4] = arr[j_off]
    addi x9, x9, -4             # j_off -= 4 (reaches -4 -> proves signed BLT!)
    beq  x0, x0, shift_loop

place_key:
    addi x5, x9, 4              # t0 = j_off + 4
    add  x5, x10, x5            # t0 = base + j_off + 4
    sw   x8, 0(x5)              # arr[j_off + 4] = key

    lw   x9, 0(x2)              # Restore s1
    lw   x8, 4(x2)              # Restore s0
    addi x2, x2, 16             # Deallocate stack frame
    jalr x0, 0(x1)              # Return to insertion_sort

# ==============================================================================
# delay() - Software delay at 1 MHz using LUI
#   Hardware: lui x5, 64 -> 262,144 iterations * 2 cycles = 524,288 cycles (~0.52s)
# ==============================================================================
delay:
    lui  x5, 64
delay_loop:
    addi x5, x5, -1
    bne  x5, x0, delay_loop
    jalr x0, 0(x1)
