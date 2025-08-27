#ifndef   SOC_H
#define   SOC_H
#include <verilated.h>
#include <verilated_fst_c.h>
#include "VSOC.h"
#include "VSOC___024root.h"
#include "diff.h"
#define SOC_MEM_OFFSET 0x80000000
#define SOC_MEM_SIZE   0x800000
#define SOC_EXT_OFFSET 0x100000
extern TOP_NAME*          top;
extern VerilatedFstC*     tfp;
extern VerilatedContext*  contextp;
extern unsigned long long cyclecnt;
extern bool               halt;
extern uint32_t mem[];
char const * const regs[] = {
  "$0", "ra", "tp", "sp", "a0", "a1", "a2", "a3",
  "a4", "a5", "a6", "a7", "t0", "t1", "t2", "t3",
  "t4", "t5", "t6", "t7", "t8", "rs", "fp", "s0",
  "s1", "s2", "s3", "s4", "s5", "s6", "s7", "s8"
};
void soc_data_gen();
void soc_data_checker();
void soc_init(int argc, char** argv);
void soc_mem_init(char* kernel, char* user);
void soc_mem_update();
void soc_uart();
void soc_trace();
void soc_cycle();
void soc_finish();
#endif  /* SOC_H */