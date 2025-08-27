#include <stdio.h>

void crn(int pad[],unsigned int a,unsigned int b,unsigned int n)
{
	unsigned int k;
	for (k=0; k!=0x80000; k++)
		pad[k] = k;
	for (k=0; k!=n; k++)
	{
		unsigned int t, addr1, addr2;
		addr1 = a & 0x7FFFF;
		t = (a >> 1) ^ (pad[addr1] << 1); // Replace the AES step
		pad[addr1] = t ^ b;
		addr2 = t & 0x7FFFF;
		b = t;
		t = pad[addr2];
		a += b * t;
		pad[addr2] = a;
		a ^= t;
	} 
}
/*
    // a0 -> pad
    // a1 -> a
    // a2 -> b
    // a3 -> n
    li.w        a0, 0x80400000
    li.w        a1, 0xdeadbeef
    li.w        a2, 0xfaceb00c
    li.w        a3, 0x100000
*/
int main()
{
	int pad[0x80000];
	unsigned int a = 0xdeadbeef, b = 0xfaceb00c, n = 0x100000;
	unsigned int k;
	for (k=0; k!=0x80000; k++)
		pad[k] = k;
	for (k=0; k!=n; k++)
	{
		unsigned int t, addr1, addr2;
		addr1 = a & 0x7FFFF;
		t = (a >> 1) ^ (pad[addr1] << 1); // Replace the AES step
		pad[addr1] = t ^ b;
		addr2 = t & 0x7FFFF;
		b = t;
		t = pad[addr2];
		a += b * t;
		printf("%08x, %08x\n", b, t);
		pad[addr2] = a;
		a ^= t;
	}
}