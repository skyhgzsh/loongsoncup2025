#include "soc.h"
#define MAX_CYCLE 0x4000000
int main(int argc, char **argv)
{
    soc_init(argc, argv);
    for(cyclecnt=0; cyclecnt<MAX_CYCLE && !halt; cyclecnt++)
    {
        soc_cycle();
    }
	soc_finish();
    return 0;
}