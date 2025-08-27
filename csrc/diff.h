#ifndef DIFF_H
#define DIFF_H

#include <climits>
#include <cstdint>
#include <stdint.h>
#include "soc.h"
#define RESET_PC 0x80000000

#define BITMASK(bits) ((1ull << (bits)) - 1)
#define BITS(x, hi, lo) (((x) >> (lo)) & BITMASK((hi) - (lo) + 1)) // similar to x[hi:lo] in verilog
#define SEXT(x, len) ({ struct { int64_t n : len; } __x = { .n = (int64_t)x }; (uint64_t)__x.n; })

extern struct cpu
{
	uint32_t PC;
	uint32_t GPR[32];
} CPU;

extern uint32_t diff_mem[];

struct diff
{
	uint32_t PC;
	uint32_t WDATA;
	uint32_t MEMWADDR;
	uint32_t MEMWDATA;
	uint8_t  MEMWSTRB;
	uint8_t  WGPR;
	bool     MEMWEN;
};

void cpu_init();
bool cpu_update(diff rtl_diff);

#endif /* DIFF_H */