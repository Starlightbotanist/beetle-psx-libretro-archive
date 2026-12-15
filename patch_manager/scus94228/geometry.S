/* The call at 0x8001edd8 follows selection of the draw environment and
 * initialisation of its native packet and sprite cursors. Keep the two
 * alternating lifetimes and change only the storage the new frame uses.
 * The sprite records grow down from the top of the same arena. The old
 * packet addresses and the game's ordering tables stay live for DMA.
 * The original camera setup takes k1 from the hook's delay slot. */
	.set noreorder
	.set noat
	.equ	spyro_winding_max, 4096
	.equ	spyro_arena_first, 0x80820000
	.equ	spyro_arena_second, 0x80890000
	.equ	spyro_arena_size, 0x60000
	.text
	.globl spyro_frame
spyro_frame:
	lui	$t0, 0x8007
	addiu	$t1, $t0, 0x6ee0
	subu	$t1, $a2, $t1
	beqz	$t1, select_arena
	 addiu	$t3, $zero, 0x84
	bne	$t1, $t3, camera
	 nop
select_arena:
	beqz	$t1, set_frame
	 lui	$t2, %hi(spyro_arena_first)
	lui	$t2, %hi(spyro_arena_second)
set_frame:
	lui	$t4, %hi(spyro_arena_size)
	addu	$t4, $t4, $t2
	sw	$t2, 0x57b0($t0)
	sw	$t4, 0x5780($t0)
	sw	$t4, 0x56fc($t0)
	sw	$t4, 0x5710($t0)
	/* Start a new frame's budget. The core also checks the gap between
	 * the game's packet cursor and its descending sprite records. */
	ori	$t2, $zero, spyro_winding_max
	lui	$t3, %hi(spyro_winding_budget)
	sw	$t2, %lo(spyro_winding_budget)($t3)
camera:
	j	0x80033c50
	 nop

/* Spyro splits nearby terrain to reduce affine texture distortion.
 * With perspective the new edge can meet a whole edge on the next
 * face, leaving a crack. Only the optional paths come here. The game
 * has already sent faces reaching the near plane to its closer pass.
 * Repeat the face flag test and leave t3 as the old delay slot did.
 * The setting's bit 30 is PATCH_MANAGER_PARAM_PERSPECTIVE. */
	.macro	terrain name, split, whole
	.globl	\name
\name:
	andi	$t3, $t5, 0x40
	bgtz	$t3, \name\()_whole
	 lui	$t3, %hi(spyro_geometry_param)
	lw	$t3, %lo(spyro_geometry_param)($t3)
	nop
	sll	$t3, $t3, 1
	bltz	$t3, \name\()_size
	 lui	$t4, 0xfe00
\name\()_split:
	j	\split
	 andi	$t3, $t9, 1
\name\()_whole:
	j	\whole
	 andi	$t3, $t9, 1
	.endm

	terrain spyro_quad,     0x80026d3c, 0x80026db8
	terrain spyro_triangle, 0x8002728c, 0x80027310
/* Spyro moves the centres of subdivided faces towards the screen
 * average of two neighbours. With perspective this both moves a
 * correctly projected corner and discards its depth. Leave the
 * projection alone. The game's branch delay slot has already run.
 * a1 is dead on both paths. */
	.macro	centre name, blend, keep
	.globl	\name
\name:
	blez	$at, 1f
	 lui	$a1, %hi(spyro_geometry_param)
	lw	$a1, %lo(spyro_geometry_param)($a1)
	nop
	sll	$a1, $a1, 1
	bltz	$a1, 1f
	 nop
	j	\blend
	 nop
1:
	j	\keep
	 nop
	.endm

	centre spyro_centre, 0x80027b44, 0x80027bd0
	centre spyro_centres, 0x80028d3c, 0x80028e48
/* The main pass adds signed X to Y << 16. Negative X borrows one
 * from Y. Scaling before that addition makes the borrow 1/16 as
 * large, opening a crack. Match the main pass's reprojection at
 * 0x80026a74 by clearing both low nibbles. The game's jump delay
 * slot still sets a2. a0 is dead after the addition. */
	.macro	pack name, resume
	.globl	\name
\name:
	lui	$a0, 0xfff0
	ori	$a0, $a0, 0xfff0
	j	\resume
	 and	$v0, $v0, $a0
	.endm

	pack spyro_pack_0, 0x80027a4c
	pack spyro_pack_1, 0x80027acc
	pack spyro_pack_2, 0x80028168
	pack spyro_pack_3, 0x800281e8
	pack spyro_pack_4, 0x80028c3c
	pack spyro_pack_5, 0x80028cbc
	pack spyro_pack_6, 0x80029998
	pack spyro_pack_7, 0x80029a18

/* The GPU rejects a triangle if an edge spans 1024 pixels in X or
 * 512 in Y, even when only a sliver is on screen. Keep the game's
 * subdivision in that case. Subtract X in the low half and extract
 * Y separately so a borrow from X cannot change the result. */
	.macro	edge a, b, split
	subu	$t3, \a, \b
	sll	$t3, $t3, 16
	sra	$t3, $t3, 16
	addiu	$t3, $t3, 1023
	sltiu	$t3, $t3, 2047
	beqz	$t3, \split
	 sra	$t4, \a, 16
	sra	$t3, \b, 16
	subu	$t3, $t4, $t3
	addiu	$t3, $t3, 511
	sltiu	$t3, $t3, 1023
	beqz	$t3, \split
	 nop
	.endm

/* Keep the existing hook addresses for saved frames. t4 is dead on
 * both exits. If every component is in [0,511], all edges fit.
 * The quad packet is a1,a2,t0,a3. Its two triangles share a2-t0. */
	.macro	face_size name, quad
\name\()_size:
	or	$t3, $a1, $a2
	or	$t3, $t3, $a3
	.if \quad
	or	$t3, $t3, $t0
	.endif
	ori	$t4, $t4, 0xfe00
	and	$t3, $t3, $t4
	beqz	$t3, \name\()_whole
	 nop
	edge	$a1, $a2, \name\()_split
	edge	$a2, $a3, \name\()_split
	.if \quad
	edge	$a1, $t0, \name\()_split
	edge	$a2, $t0, \name\()_split
	edge	$t0, $a3, \name\()_split
	.else
	edge	$a1, $a3, \name\()_split
	.endif
	b	\name\()_whole
	 nop
	.endm

	face_size spyro_quad, 1
	face_size spyro_triangle, 0
spyro_frame_end:
