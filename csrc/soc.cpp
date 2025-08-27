#include "soc.h"
#include "diff.h"
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <string>
TOP_NAME*          top;
VerilatedFstC*     tfp;
VerilatedContext*  contextp;
unsigned long long cyclecnt;
bool               halt;
uint32_t mem[SOC_MEM_SIZE/sizeof(uint32_t)] = {0};

static bool rxd_start = false;
static bool cnt_start = false;
static bool cnt_end   = false;
static unsigned cnt   = 0    ;
//0x80003008 : stream
//0x80003030 : matrix
//0x800030b4 : cryptonight
constexpr unsigned int testaddr = 0x80100000;

void soc_txd(unsigned char txd_val)
{
	static unsigned char stage = 0;
	static unsigned char data  = 0;
	static std::string totaldata; 
	if(stage == 0 && !txd_val)
	{
		data = 0;
		stage = 15;
	}
	else if(stage >= 8)
	{
		data = data | (txd_val << (15 - stage));
		stage --;
	}
	else if(stage == 7)
	{
		stage = 0;
		printf("TXD output: %c %x\n", data, data);
		totaldata.push_back(data);
		printf("TXD total: %s\n",totaldata.c_str());
		if(data =='.') rxd_start = true;
		if(data == 0x06) cnt_start = true;
		if(data == 0x07)
		{
			cnt_end = true;
			printf("CNT: %10d\n",cnt);
			soc_data_checker();
			halt = true;
			getchar();
		}
		data  = 0;
	}
}

void soc_rxd()
{
	static unsigned char cntr = 0;
	static unsigned char intr = 0;
	static unsigned char ptr = 0;
	static unsigned char outdata[] = {'G', (testaddr>> 0)&0xFF, (testaddr>> 8)&0xFF, (testaddr>>16)&0xFF, (testaddr>>24)&0xFF};
	static unsigned char outcntr[] = {150, 250, 40, 40, 225};
	if(!rxd_start || ptr >= sizeof(outdata)/sizeof(unsigned char)) top->rxd = 1;
	else
	{
		if(cntr == 0)
		{
			if(intr == 0)
			{
				top->rxd = 0;
				intr= 15;
			}
			else if(intr >= 8)
			{
				top->rxd = (outdata[ptr]>>(15 - intr))&0x1;
				intr--;
			}
			else if(intr == 7)
			{
				top->rxd = 1;
				intr = 0;
				cntr = outcntr[ptr];
				ptr++;
			}
		}
		else
		{
			cntr--;
			top->rxd = 1;
		}
	}
}

void soc_uart()
{
	soc_rxd();
	if(cnt_start && !cnt_end) cnt++;
	soc_txd(top->txd);
}

void soc_init(int argc, char** argv)
{
	tfp      = new VerilatedFstC;
	contextp = new VerilatedContext;
	contextp->commandArgs(argc, argv);
	Verilated::commandArgs(argc, argv);
	Verilated::traceEverOn(true);
	top      = new TOP_NAME{contextp};
	top->trace(tfp, 99);
	tfp->open("sim.fst");
	soc_mem_init(argv[1], argv[2]);
	cpu_init();
	halt = false;

	top->rxd = 1;

	top->rst = 1;
	top->clk = 0;	
	top->eval();
		tfp->dump(contextp->time());
    	contextp->timeInc(1);
	soc_trace();

	top->rst = 1;
	top->clk = 1;
	top->eval();
		tfp->dump(contextp->time());
    	contextp->timeInc(1);
	soc_mem_update();

	top->rst = 0;
	top->clk = 0;	
	top->eval();
		tfp->dump(contextp->time());
    	contextp->timeInc(1);
	soc_trace();
}

static unsigned int ans = 0;

void soc_data_gen()
{
	srand(time(0));
	uint32_t cmper = rand();
	ans = 1;
	mem[0x400000/sizeof(uint32_t)] = cmper;
	for(int addr = 0x80400004; addr < 0x80700000; addr += 4)
	{
		uint32_t data = rand();
		uint32_t  res = data < cmper? data : cmper;
		mem[(addr - SOC_MEM_OFFSET)/sizeof(uint32_t)] = res;
		if(res == cmper) ans++;
	}
}

void soc_data_checker()
{
	if(ans !=mem[0x700000/sizeof(uint32_t)])
	{
		printf("Data check failed: %08x %08x\n", ans, mem[0x700000/sizeof(uint32_t)]);
	}
	else
	{
		printf("Data check passed: %08x %08x\n", ans, mem[0x700000/sizeof(uint32_t)]);
	}
}

void soc_mem_init(char* kernel, char* user)
{
	fread((uint8_t*)mem, sizeof(uint8_t), 0x100000, fopen(kernel, "rb"));
	fread((uint8_t*)(mem) + 0x100000, sizeof(uint8_t), 0x300000, fopen(  user, "rb"));
	soc_data_gen();
}

void soc_mem_update()
{
	if(!top->base_ram_ce_n)
	{
		if(!top->base_ram_we_n)
		{
			//printf("write to %08x: %08x\n", top->base_ram_addr, top->base_ram_wdat);
			uint32_t mask = (top->base_ram_be_n & 0x8) ? 0xff000000 : 0x00000000
						  | (top->base_ram_be_n & 0x4) ? 0x00ff0000 : 0x00000000
						  | (top->base_ram_be_n & 0x2) ? 0x0000ff00 : 0x00000000
						  | (top->base_ram_be_n & 0x1) ? 0x000000ff : 0x00000000;
			mem[top->base_ram_addr] = top->base_ram_wdat  & ~mask |
			mem[top->base_ram_addr] & mask;
		}
		if(!top->base_ram_oe_n)
		{
			//printf("read from %08x: %08x\n", top->base_ram_addr, mem[top->base_ram_addr]);
			top->base_ram_rdat = mem[top->base_ram_addr];
		}
	}

	if(!top->ext_ram_ce_n)
	{
		if(!top->ext_ram_we_n)
		{
			//printf("write to %08x: %08x\n", top->ext_ram_addr + SOC_EXT_OFFSET, top->ext_ram_wdat);
			uint32_t mask = (top->ext_ram_be_n & 0x8) ? 0xff000000 : 0x00000000
						  | (top->ext_ram_be_n & 0x4) ? 0x00ff0000 : 0x00000000
						  | (top->ext_ram_be_n & 0x2) ? 0x0000ff00 : 0x00000000
						  | (top->ext_ram_be_n & 0x1) ? 0x000000ff : 0x00000000;
			mem[top->ext_ram_addr + SOC_EXT_OFFSET] = top->ext_ram_wdat  & ~mask |
			mem[top->ext_ram_addr + SOC_EXT_OFFSET] & mask;
		}
		if(!top->ext_ram_oe_n)
		{
			//printf("read from %08x: %08x\n", top->ext_ram_addr + SOC_EXT_OFFSET, mem[top->ext_ram_addr + SOC_EXT_OFFSET]);
			top->ext_ram_rdat = mem[top->ext_ram_addr + SOC_EXT_OFFSET];
		}
	}

	soc_uart();
}

void soc_trace()
{/*
	if(!top->WBU_wen) return;
	diff rtl_diff;
	rtl_diff.PC    = top->WBU_wPC;
	rtl_diff.WDATA = top->WBU_wdata;
	rtl_diff.WGPR  = top->WBU_waddr;
	rtl_diff.MEMWADDR = top->WBU_memwaddr;
	rtl_diff.MEMWDATA = top->WBU_memwdata;
	rtl_diff.MEMWSTRB = top->WBU_memwstrb;
	rtl_diff.MEMWEN = top->WBU_memwen;
	if(!cpu_update(rtl_diff)) halt = true;
	*/
}

void soc_cycle()
{
	top->clk = 1;
	top->eval();
		tfp->dump(contextp->time());
    	contextp->timeInc(1);
	soc_mem_update();

	top->clk = 0;	
	top->eval();
		tfp->dump(contextp->time());
    	contextp->timeInc(1);
	soc_trace();
}

void soc_finish()
{
	tfp->close();
    delete top;
	delete tfp;
    delete contextp;
}