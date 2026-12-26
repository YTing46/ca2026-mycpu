// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    mv      t0, a0
    li      a0, 0
    beqz    a1, 2f
1:  andi    t1, a1, 1
    beqz    t1, 3f
    add     a0, a0, t0
3:  slli    t0, t0, 1
    srli    a1, a1, 1
    bnez    a1, 1b
2:
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    xor     t4, a0, a1
    srai    t2, a0, 31
    srai    t3, a1, 31
    xor     a0, a0, t2
    xor     a1, a1, t3
    sub     a0, a0, t2
    sub     a1, a1, t3
    mv      t5, ra
    jal     ra, quiz_mulu
    lui     t0, 4
    add     a0, a0, t0
    srli    a0, a0, 15
    bgez    t4, 1f
    neg     a0, a0
1:  mv      ra, t5
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    # Align the divisor without shifting past the remainder or overflowing.
    mv      t0, a1
    srli    t1, a0, 1
    li      t2, 1
    li      t3, 0
1:  bgtu    t0, t1, 2f
    slli    t0, t0, 1
    slli    t2, t2, 1
    j       1b
2:  bltu    a0, t0, 3f
    sub     a0, a0, t0
    or      t3, t3, t2
3:  srli    t0, t0, 1
    srli    t2, t2, 1
    bnez    t2, 2b
    mv      a1, a0
    mv      a0, t3
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    mv      a1, a0
    li      a0, 0
    li      t0, 0x40000000
    # Each iteration consumes one pair of input bits.
1:  add     t1, a0, t0
    srli    a0, a0, 1
    bltu    a1, t1, 2f
    sub     a1, a1, t1
    add     a0, a0, t0
2:  srli    t0, t0, 2
    bnez    t0, 1b
    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    slt     t0, a1, a0
    neg     t0, t0
    xor     a1, a1, a0
    and     a1, a1, t0
    xor     a0, a0, a1
    ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    .macro clz_step bits
    srli    t1, t0, (32 - \bits)
    bnez    t1, 1f
    slli    t0, t0, \bits
    addi    a0, a0, \bits
1:
    .endm
    mv      t0, a0
    li      a0, 0
    clz_step 16
    clz_step 8
    clz_step 4
    clz_step 2
    srli    t0, t0, 31
    xori    t0, t0, 1
    add     a0, a0, t0
    ret
    .size quiz_clz5, .-quiz_clz5
