// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.

    .text

    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    srli    t0, a0, 16
    andi    t0, t0, 1
    li      t1, 32767
    add     a0, a0, t1
    add     a0, a0, t0
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    srli    a1, a0, 11
    andi    a1, a1, 1
    andi    a0, a0, 2047
    li      t0, 1024
    bleu    a0, t0, 1f
    li      t0, 2048
    sub     a0, t0, a0
1:
    ret
    .size quiz_fold, .-quiz_fold

    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    mv      t0, a0
    li      a0, 0
    beqz    a1, 2f
1:  andi    t1, a1, 1
    beqz    t1, 3f
    add     a0, a0, t0
3:  slli    t0, t0, 1
    srli    a1, a1, 1
    bnez    a1, 1b
2:  srli    a0, a0, 15
    ret
    .size quiz_mulq15, .-quiz_mulq15

    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    # Horner evaluation of u * (A - u^2 * (B - C * u^2)).
    mv      t5, ra
    slli    t2, a0, 5
    mv      a0, t2
    mv      a1, t2
    jal     ra, quiz_mulq15
    mv      t3, a0
    li      a1, 2269
    jal     ra, quiz_mulq15
    li      t4, 20922
    sub     a0, t4, a0
    mv      a1, t3
    jal     ra, quiz_mulq15
    li      t4, 51421
    sub     a0, t4, a0
    mv      a1, t2
    jal     ra, quiz_mulq15
    mv      ra, t5
    ret
    .size quiz_sinq, .-quiz_sinq
