#include "diff.h"
#include "soc.h"
#include <cassert>
#include <cstdint>
#include <cstring>

struct cpu CPU;

uint32_t diff_mem[SOC_MEM_SIZE/sizeof(uint32_t)];

void cpu_init()
{
	CPU.PC = SOC_MEM_OFFSET;
	for (int i = 0; i < 32; i++) CPU.GPR[i] = 0;
	memcpy(diff_mem, mem, SOC_MEM_SIZE);
}

constexpr uint64_t decode_pattern(char const * const pattern, uint8_t const len)
{
	uint32_t mask  = 0;
	uint32_t value = 0;
	for(uint8_t i = 0; i < len; i++)
	{
		switch (pattern[i])
		{
			case '0':
				mask  = mask  << 1 | 1;
				value = value << 1 | 0;
				break;
			case '1':
				mask  = mask  << 1 | 1;
				value = value << 1 | 1;
				break;
			case '?':
				mask  = mask  << 1 | 0;
				value = value << 1 | 0;
				break;
			default:
				break;
		}
	}
	return (uint64_t)value | ((uint64_t)mask << 32);
}

#define  ui05 (     BITS(inst, 14, 10)                                      )
#define  si12 (SEXT(BITS(inst, 21, 10), 12)                                 )
#define  ui12 (     BITS(inst, 21, 10)                                      )
#define  hi20 (     BITS(inst, 24, 05)      << 12                           )
#define off16 (SEXT(BITS(inst, 25, 10), 16) <<  2                           )
#define off26 (SEXT(BITS(inst,  9,(0)), 10) << 18 | BITS(inst, 25, 10) << 2 )
#define SLDM(_addr, _len) \
	(SEXT(BITS(diff_mem[(_addr - SOC_MEM_OFFSET)/sizeof(uint32_t)], _len-1 + ((_addr&0x3)<<3), (_addr&0x3)<<3), _len))
#define ULDM(_addr, _len) \
	     (BITS(diff_mem[(_addr - SOC_MEM_OFFSET)/sizeof(uint32_t)], _len-1 + ((_addr&0x3)<<3), (_addr&0x3)<<3)       )
#define SLD(_addr, _len) \
	if(_addr < SOC_MEM_OFFSET || _addr >= SOC_MEM_OFFSET + SOC_MEM_SIZE){printf("SYC ADDR:%08x\n",_addr);goto decode_sync;}WDATA=SLDM(_addr,_len);
#define ULD(_addr, _len) \
	if(_addr < SOC_MEM_OFFSET || _addr >= SOC_MEM_OFFSET + SOC_MEM_SIZE){printf("SYC ADDR:%08x\n",_addr);goto decode_sync;}WDATA=ULDM(_addr,_len);
#define  ST(_addr, _data, _len) \
	if(_addr < SOC_MEM_OFFSET || _addr >= SOC_MEM_OFFSET + SOC_MEM_SIZE){printf("SYC ADDR:%08x\n",_addr);goto decode_sync;} \
	addr = _addr; data = _data; len = _len; \
	goto decode_wmem;

#define PATTERN_MATCH(_inst, _pattern, _name, _imm, _rd, _wdata, ...) \
	do { \
		constexpr uint64_t p = decode_pattern(_pattern, sizeof(_pattern)); \
		if ((_inst & (p >> 32)) == (p & 0xFFFFFFFF)) { \
			name  = #_name; \
			imm   = _imm; \
			WGPR  = _rd; \
			WDATA = _wdata; \
			__VA_ARGS__; \
			goto decode_end; \
		} \
	} while (0)

bool cpu_update(diff rtl_diff)
{
	uint32_t inst  = mem[(CPU.PC - SOC_MEM_OFFSET) / sizeof(uint32_t)];
	uint32_t  PC   = CPU.PC;
	uint32_t NPC   = PC + 4;
	uint32_t*GPR   = CPU.GPR;
	uint32_t WDATA = 0;
	uint8_t  WGPR  = 0;
	uint8_t  rk    = BITS(inst, 14, 10); 
	uint8_t  rj    = BITS(inst,  9,  5);
	uint8_t  ri    = BITS(inst,  4,  0);
	uint32_t imm   = 0;
	uint32_t addr  = 0;
	uint32_t data  = 0;
	uint8_t  len   = 0;
	const char*    name = "";
	PATTERN_MATCH(inst, "000000 0000 0100000 ????? ????? ?????",      ADDW,   (0), ri,            GPR[rj] +          GPR[rk]         );
	PATTERN_MATCH(inst, "000000 0000 0100010 ????? ????? ?????",      SUBW,   (0), ri,            GPR[rj] -          GPR[rk]         );
	PATTERN_MATCH(inst, "000000 0000 0100100 ????? ????? ?????",       SLT,   (0), ri,  (         GPR[rj] <          GPR[rk]) ? 1 : 0);
	PATTERN_MATCH(inst, "000000 0000 0100101 ????? ????? ?????",      SLTU,   (0), ri,  ((int32_t)GPR[rj] < (int32_t)GPR[rk]) ? 1 : 0);
	PATTERN_MATCH(inst, "000000 0000 0101000 ????? ????? ?????",       NOR,   (0), ri, ~(         GPR[rj] |          GPR[rk])        );
	PATTERN_MATCH(inst, "000000 0000 0101001 ????? ????? ?????",       AND,   (0), ri,            GPR[rj] &          GPR[rk]         );
	PATTERN_MATCH(inst, "000000 0000 0101010 ????? ????? ?????",        OR,   (0), ri,            GPR[rj] |          GPR[rk]         );
	PATTERN_MATCH(inst, "000000 0000 0101011 ????? ????? ?????",       XOR,   (0), ri,            GPR[rj] ^          GPR[rk]         );
	PATTERN_MATCH(inst, "000000 0000 0101110 ????? ????? ?????",       SLL,   (0), ri,            GPR[rj] <<    BITS(GPR[rk],  4, 0) );
	PATTERN_MATCH(inst, "000000 0000 0101111 ????? ????? ?????",       SRL,   (0), ri,            GPR[rj] >>    BITS(GPR[rk],  4, 0) );
	PATTERN_MATCH(inst, "000000 0000 0110000 ????? ????? ?????",       SRA,   (0), ri,  ((int32_t)GPR[rj] >>    BITS(GPR[rk],  4, 0)));
	PATTERN_MATCH(inst, "000000 0000 0111000 ????? ????? ?????",       MUL,   (0), ri,       BITS(GPR[rj] *          GPR[rk], 31, 0) );
	PATTERN_MATCH(inst, "000000 0001 0000001 ????? ????? ?????",      SLLI,  ui05, ri,            GPR[rj] <<    BITS(imm    ,  4, 0) );
	PATTERN_MATCH(inst, "000000 0001 0001001 ????? ????? ?????",      SRLI,  ui05, ri,            GPR[rj] >>    BITS(imm    ,  4, 0) );
	PATTERN_MATCH(inst, "000000 0001 0010001 ????? ????? ?????",      SRAI,  ui05, ri,  ((int32_t)GPR[rj] >>    BITS(imm    ,  4, 0)));
	PATTERN_MATCH(inst, "000000 1000 ??????? ????? ????? ?????",      SLTI,  si12, ri,  (         GPR[rj] <          imm    ) ? 1 : 0);
	PATTERN_MATCH(inst, "000000 1001 ??????? ????? ????? ?????",     SLTIU,  si12, ri,  ((int32_t)GPR[rj] < (int32_t)imm    ) ? 1 : 0);
	PATTERN_MATCH(inst, "000000 1010 ??????? ????? ????? ?????",      ADDI,  si12, ri,            GPR[rj] +          imm             );
	PATTERN_MATCH(inst, "000000 1101 ??????? ????? ????? ?????",      ANDI,  ui12, ri,            GPR[rj] &          imm             );
	PATTERN_MATCH(inst, "000000 1110 ??????? ????? ????? ?????",       ORI,  ui12, ri,            GPR[rj] |          imm             );
	PATTERN_MATCH(inst, "000000 1111 ??????? ????? ????? ?????",      XORI,  ui12, ri,            GPR[rj] ^          imm             );
	PATTERN_MATCH(inst, "000101 0??? ??????? ????? ????? ?????",       LUI,  hi20, ri,                               imm             );
	PATTERN_MATCH(inst, "000111 0??? ??????? ????? ????? ?????", PCADDU12I,  hi20, ri,            PC      +          imm             );
	PATTERN_MATCH(inst, "001010 0000 ??????? ????? ????? ?????",       LDB,  si12, ri, 0,     SLD(GPR[rj] +          imm    ,  8)    );
	PATTERN_MATCH(inst, "001010 0001 ??????? ????? ????? ?????",       LDH,  si12, ri, 0,     SLD(GPR[rj] +          imm    , 16)    );
	PATTERN_MATCH(inst, "001010 0010 ??????? ????? ????? ?????",       LDW,  si12, ri, 0,     SLD(GPR[rj] +          imm    , 32)    );
	PATTERN_MATCH(inst, "001010 0100 ??????? ????? ????? ?????",       STB,  si12,  0, 0,      ST(GPR[rj] +      imm,GPR[ri],  8)    );
	PATTERN_MATCH(inst, "001010 0101 ??????? ????? ????? ?????",       STH,  si12,  0, 0,      ST(GPR[rj] +      imm,GPR[ri], 16)    );
	PATTERN_MATCH(inst, "001010 0110 ??????? ????? ????? ?????",       STW,  si12,  0, 0,      ST(GPR[rj] +      imm,GPR[ri], 32)    );
	PATTERN_MATCH(inst, "001010 1000 ??????? ????? ????? ?????",      LDBU,  si12, ri, 0,     ULD(GPR[rj] +          imm    ,  8)    );
	PATTERN_MATCH(inst, "001010 1001 ??????? ????? ????? ?????",      LDHU,  si12, ri, 0,     ULD(GPR[rj] +          imm    , 16)    );
	PATTERN_MATCH(inst, "010011 ???? ??????? ????? ????? ?????",      JIRL, off16, ri,PC+4, NPC = GPR[rj] +          imm             );
	PATTERN_MATCH(inst, "010100 ???? ??????? ????? ????? ?????",         B, off26,  0,   0, NPC = PC      +          imm             );
	PATTERN_MATCH(inst, "010101 ???? ??????? ????? ????? ?????",        BL, off26,  1,PC+4, NPC = PC      +          imm             );
	PATTERN_MATCH(inst, "010110 ???? ??????? ????? ????? ?????",       BEQ, off16,  0,   0, if(GPR[rj] == GPR[ri]) NPC = PC     + imm);
	PATTERN_MATCH(inst, "010111 ???? ??????? ????? ????? ?????",       BNE, off16,  0,   0, if(GPR[rj] != GPR[ri]) NPC = PC     + imm);
	PATTERN_MATCH(inst, "011000 ???? ??????? ????? ????? ?????",       BLT, off16,  0,   0, if((int32_t)GPR[rj] <  (int32_t)GPR[ri]) NPC = PC      + imm);
	PATTERN_MATCH(inst, "011001 ???? ??????? ????? ????? ?????",       BGE, off16,  0,   0, if((int32_t)GPR[rj] >= (int32_t)GPR[ri]) NPC = PC      + imm);
	PATTERN_MATCH(inst, "011010 ???? ??????? ????? ????? ?????",      BLTU, off16,  0,   0, if(GPR[rj] <  GPR[ri]) NPC = PC     + imm);
	PATTERN_MATCH(inst, "011011 ???? ??????? ????? ????? ?????",      BGEU, off16,  0,   0, if(GPR[rj] >= GPR[ri]) NPC = PC     + imm);
	printf("Unknown instruction: %08x\n", inst);
	return false;
decode_end:
	if(PC != rtl_diff.PC || WGPR != rtl_diff.WGPR || (WGPR != 0) && WDATA != rtl_diff.WDATA)
	{
		printf("DIF PC: %08x, DIF WGPR: %02x, DIF WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
		printf("RTL PC: %08x, RTL WGPR: %02x, RTL WDATA: %08x; INST:%08x,%10s\n", rtl_diff.PC, rtl_diff.WGPR, rtl_diff.WDATA, inst, name);
		return false;
	}
	//printf("    PC: %08x,     WGPR: %02x,     WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
	CPU.PC = NPC;
	if(WGPR != 0) GPR[WGPR] = WDATA;
	return true;
decode_sync:
		//printf("SYC PC: %08x,     WGPR: %02x,     WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
	CPU.PC = NPC;
	if(rtl_diff.WGPR != 0) GPR[rtl_diff.WGPR] = rtl_diff.WDATA;
	return true;
decode_wmem:
	if(PC != rtl_diff.PC || WGPR != rtl_diff.WGPR || (WGPR != 0) && WDATA != rtl_diff.WDATA)
	{
		printf("DIF PC: %08x, DIF WGPR: %02x, DIF WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
		printf("RTL PC: %08x, RTL WGPR: %02x, RTL WDATA: %08x; INST:%08x,%10s\n", rtl_diff.PC, rtl_diff.WGPR, rtl_diff.WDATA, inst, name);
		return false;
	}
	uint32_t wmask  = ((rtl_diff.MEMWSTRB & 0x8) ? 0xff000000 : 0)
				    | ((rtl_diff.MEMWSTRB & 0x4) ? 0x00ff0000 : 0)
					| ((rtl_diff.MEMWSTRB & 0x2) ? 0x0000ff00 : 0)
					| ((rtl_diff.MEMWSTRB & 0x1) ? 0x000000ff : 0);
	uint32_t diff_wstrb   = ((1<<(len>>3)) - 1)<<(addr%4);
	if(!rtl_diff.MEMWEN || rtl_diff.MEMWSTRB != diff_wstrb || rtl_diff.MEMWADDR != addr || (rtl_diff.MEMWDATA & wmask) != (data & wmask))
	{
		printf("    PC: %08x,     WGPR: %02x,     WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
		printf("DIF ADDR: %08x, DIF STRB: %01x, DIF DATA: %08x\n", rtl_diff.MEMWADDR, rtl_diff.MEMWSTRB, rtl_diff.MEMWDATA);
		printf("RTL ADDR: %08x, RTL STRB: %01x, RTL DATA: %08x\n",              addr,        diff_wstrb,              data);
		//printf("RTL WEN: %01x, RTL STRB: %01x, DIF STRB: %01x, RTL ADDR: %08x, DIF ADDR: %08x, RTL DATA: %08x, DIF DATA: %08x\n", rtl_diff.MEMWEN, rtl_diff.MEMWSTRB, diff_wstrb, rtl_diff.MEMWADDR, addr, (rtl_diff.MEMWDATA & wmask), (data & wmask));
		return false;
	}
	diff_mem[(addr - SOC_MEM_OFFSET)/sizeof(uint32_t)] = diff_mem[(addr - SOC_MEM_OFFSET)/sizeof(uint32_t)] & ~wmask
		                                           |                                                   data &  wmask;
	//printf("    PC: %08x,     WGPR: %02x,     WDATA: %08x; INST:%08x,%10s\n",          PC,          WGPR,          WDATA, inst, name);
	//printf("    ADDR: %08x,     STRB: %01x,     DATA: %08x\n",              addr,        diff_wstrb,              data);
	CPU.PC = NPC;
	if(rtl_diff.WGPR != 0) GPR[rtl_diff.WGPR] = rtl_diff.WDATA;
	return true;
}