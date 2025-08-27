    .org 0x0
    .text
    .global _start
_start:
    addi.w      $t0,$zero,0x1   # t0 = 1          //0x80000000
    addi.w      $t1,$zero,0x1   # t1 = 1          //0x80000004
    lu12i.w     $a0,-0x7fc00    # a0 = 0x80400000 //0x80000008
    addi.w      $a1,$a0,0x100   # a1 = 0x80400100 //0x8000000c
loop:                                       
    add.w       $t2,$t0,$t1     # t2 = t0+t1      //0x80000010
    addi.w      $t0,$t1,0x0     # t0 = t1         //0x80000014
    addi.w      $t1,$t2,0x0     # t1 = t2         //0x80000018
    st.w        $t2,$a0,0x0     # *(a0) = t2      //0x8000001c
    ld.w        $t3,$a0,0x0     # t3 = *(a0)      //0x80000020
    bne         $t2,$t3,end     #                 //0x80000024
    addi.w      $a0,$a0,0x4     # a0 += 4         //0x80000028
    bne         $a0,$a1,loop    #                 //0x8000002c
end:
    bne         $a0,$zero,end   #                 //0x80000030