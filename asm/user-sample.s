    .global _start
    .section text
_start:
.text
	li.w        $t0,0x80400000
	ld.w        $t5,$t0,0x0
	li.w        $t1,0x80700000
	li.w        $t3,0x00000000
	li.w        $t4,0x00000000
	addi.w      $t2,$t5,0x0
loop:
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	beq         $t0,$t1,final
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	addi.w      $t0,$t0,0x4
	mul.w       $t4,$t5,$t2
	ld.w        $t2,$t0,0x0
	add.w       $t3,$t3,$t4
	b           loop
final:
	st.w        $t3,$t1,0x0
    jirl        $zero,$ra,0x0