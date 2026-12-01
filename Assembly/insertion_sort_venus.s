# ==============================================================================
# Task 2a: Insertion Sort with Nested Procedures, Stack Frames, LUI, BLT, ANDI
# Venus Simulator Version (run directly in VS Code Venus to verify Task 2a)
# ==============================================================================
.data
array:
    .word 9, 3, 7, 1, 5         # Unsorted 5-element array

.text
.globl main

main:
    # Demonstrate LUI and ANDI in Venus before sorting
    lui  x27, 8                 # [NEW INST 1: LUI] x27 = 0x00008000 (LED[15] flag)
    addi x5, x0, 255            # Simulated switch register = 0x00FF
    andi x5, x5, 1              # [NEW INST 3: ANDI] mask bit 0 -> x5 = 1
    beq  x5, x0, done           # If trigger bit is 0, skip sort

    # Call insertion_sort(base = &array, byte_len = 20)
    la   x10, array             # a0 = base address of array
    addi x11, x0, 20            # a1 = 5 words * 4 bytes = 20
    jal  x1, insertion_sort

done:
    # Load sorted elements into x20..x24 for quick inspection in Venus Registers view
    la   x19, array
    lw   x20, 0(x19)            # Expected: 1
    lw   x21, 4(x19)            # Expected: 3
    lw   x22, 8(x19)            # Expected: 5
    lw   x23, 12(x19)           # Expected: 7
    lw   x24, 16(x19)           # Expected: 9
end:
    beq  x0, x0, end            # Halt

# ==============================================================================
# insertion_sort(a0 = base, a1 = byte_len) - Non-leaf procedure using Stack
# ==============================================================================
insertion_sort:
    addi x2, x2, -16            # Allocate 16-byte aligned stack frame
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
    addi x2, x2, -16            # Allocate 16-byte aligned stack frame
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
    addi x9, x9, -4             # j_off -= 4 (can become -4 -> tests signed BLT)
    beq  x0, x0, shift_loop

place_key:
    addi x5, x9, 4              # t0 = j_off + 4
    add  x5, x10, x5            # t0 = base + j_off + 4
    sw   x8, 0(x5)              # arr[j_off + 4] = key

    lw   x9, 0(x2)              # Restore s1
    lw   x8, 4(x2)              # Restore s0
    addi x2, x2, 16             # Deallocate stack frame
    jalr x0, 0(x1)              # Return to insertion_sort
