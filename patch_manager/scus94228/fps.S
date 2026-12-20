/* Spyro the Dragon (USA). Redraw before the ordinary draw starts.
 * At the dispatcher's call site only the saved registers are live.
 * Use patch memory for the stack across each restore of main RAM. */
	.set noreorder
	.set noat
	.section .entry,"ax",@progbits
	.globl spyro_fps
spyro_fps:
	lui	$t0, 0x8007
	lw	$t0, 0x57d8($t0)
	lui	$t1, %hi(spyro_saved_sp)
	beqz	$t0, enter
	 nop
	lw	$t0, %lo(spyro_valid)($t1)
	 nop
	beqz	$t0, other
	 nop
enter:
	lui	$t2, 0x1f80
	addiu	$t3, $zero, 2
	sw	$t3, 0x2068($t2)
	sw	$sp, %lo(spyro_saved_sp)($t1)
	lui	$sp, %hi(spyro_stack)
	jal	spyro_between
	 addiu	$sp, $sp, %lo(spyro_stack)
	lui	$t1, %hi(spyro_saved_sp)
	lw	$sp, %lo(spyro_saved_sp)($t1)
	lui	$t2, 0x1f80
	sw	$zero, 0x2068($t2)
	lui	$ra, 0x8001
	j	0x8001ed5c
	 ori	$ra, $ra, 0x2284
other:
	j	0x8001ed5c
	 nop

/* DrawSync is followed by a VSync wait. Return with the game's
 * ordering table still open on the extra pass only. */
	.globl spyro_sync
spyro_sync:
	lui	$t0, %hi(spyro_extra)
	lw	$t0, %lo(spyro_extra)($t0)
	nop
	bnez	$t0, drawn
	 nop
	j	0x8005f764
	 nop
drawn:
	j	0x8001f144
	 nop

/* PutDispEnv takes just a0. The scheduler returns it unchanged. */
	.globl spyro_flip
spyro_flip:
	lui	$t0, %hi(spyro_saved_sp)
	sw	$sp, %lo(spyro_saved_sp)($t0)
	lui	$sp, %hi(spyro_stack)
	jal	spyro_schedule
	 addiu	$sp, $sp, %lo(spyro_stack)
	lui	$t0, %hi(spyro_saved_sp)
	lw	$sp, %lo(spyro_saved_sp)($t0)
	lui	$ra, 0x8001
	ori	$ra, $ra, 0xf124
	j	0x80060030
	 move	$a0, $v0
