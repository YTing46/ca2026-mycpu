// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    # 1197 = 9 * 133 = (8 + 1) * (128 + 4 + 1).
    slli    t0, a0, 3
    add     t0, t0, a0
    slli    t1, t0, 7
    slli    t2, t0, 2
    add     t1, t1, t2
    add     t0, t0, t1
    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7
    slli    a0, a0, 1
    add     a0, a0, t0
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    add     a0, a0, t0
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    beq     a0, a1, 2f
    mv      t2, ra
    jal     ra, quiz_slot
    mv      t1, a0
    mv      a0, a1
    jal     ra, quiz_slot
    mv      ra, t2
    .set copy_offset, 0
    .rept 32
    lw      t0, copy_offset(a0)
    sw      t0, copy_offset(t1)
    .set copy_offset, copy_offset + 4
    .endr
    lhu     t0, 128(a0)
    sh      t0, 128(t1)
2:
    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    # Fold the multiplier sign into the multiplicand.
    bgez    a1, 1f
    neg     a0, a0
    neg     a1, a1
1:  mv      t0, a0
    li      a0, 0
    beqz    a1, 3f
2:  andi    t1, a1, 1
    beqz    t1, 4f
    add     a0, a0, t0
4:  slli    t0, t0, 1
    srli    a1, a1, 1
    bnez    a1, 2b
3:
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    mv      t6, ra
    mv      t2, a0
    mv      t3, a1
    addi    t4, a1, 16
    lh      t5, 48(a1)
    slli    t5, t5, 12
1:  lh      a0, 0(t3)
    mv      a1, t2
    jal     ra, quiz_mul16
    srai    a0, a0, 12
    lh      t0, 16(t3)
    add     a0, a0, t0
    li      t0, 16384
    add     a0, a0, t0
    bgez    a0, 2f
    li      a0, 0
2:  li      t0, 32767
    ble     a0, t0, 3f
    mv      a0, t0
3:  srli    t0, a0, 10
    slli    t0, t0, 1
    add     t0, t0, t4
    andi    a1, a0, 1023
    lh      a2, 34(t0)
    lh      a0, 36(t0)
    sub     a0, a0, a2
    jal     ra, quiz_mul16
    srai    a0, a0, 10
    add     a1, a0, a2
    lh      a0, 32(t3)
    jal     ra, quiz_mul16
    add     t5, t5, a0
    addi    t3, t3, 2
    bne     t3, t4, 1b
    srai    a0, t5, 12
    mv      ra, t6
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    beqz    a0, 1f
    addi    sp, sp, -16
    sw      ra, 12(sp)
    xor     t0, a0, a1
    sw      t0, 8(sp)
    addi    a0, a0, -1
    jal     ra, quiz_dfs
    lw      t0, 8(sp)
    lw      ra, 12(sp)
    add     a0, a0, t0
    addi    sp, sp, 16
    ret
1:  mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
