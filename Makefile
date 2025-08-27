TOP_NAME   = SOC
TIMESTAMP := $(shell date +%Y%m%d%H%M%S%N)
LOG_DIR    = ./log
LOG       ?= $(LOG_DIR)/$(TIMESTAMP)-log.log
VERILATOR  = verilator
VFLAGS    += --autoflush -MMD --build -cc -DSIMU\
				-O3 --trace-fst --x-assign fast --x-initial fast --noassert \
				--timescale "1ns/1ns" --no-timing -Wno-WIDTHEXPAND
BUILD_DIR  = ./build_diff
OBJ_DIR    = $(BUILD_DIR)
CPP_DIR    = ./csrc
SVS_DIR    = ./src/mycpu/
IMG       ?= ./svla/kernel/kernel.bin
USB       ?= ./asm/user-sample.bin

CFLAGS = -g -DTOP_NAME="\"V$(TOP_NAME)\""

BIN        = $(BUILD_DIR)/$(TOP_NAME)

$(shell mkdir -p $(BUILD_DIR))

CPP_SRCS 	= $(shell find $(CPP_DIR) -name "*.c" -or -name "*.cc" -or -name "*.cpp")
#VRL_SRCS 	= $(shell find $(VRL_DIR) -name "*.v" -or -name "*.sv")
VRL_SRCS    = $(shell find $(SVS_DIR) -name "*.v" -or -name "*.sv")

default: $(BIN)
.PHONY: header clean run gdb

clean:
	@rm -rf $(OBJ_DIR)

header: $(VRL_SRCS)
	$(VERILATOR) $(VFLAGS) --top-module $(TOP_NAME) $^ --Mdir $(OBJ_DIR) --build

$(USB):
	make -C asm

$(IMG):
	make -C svla/kernel all

$(BIN): $(VRL_SRCS) $(CPP_SRCS)
	$(VERILATOR) $(VFLAGS) --top-module $(TOP_NAME) $^ $(addprefix -CFLAGS , $(CFLAGS)) --Mdir $(OBJ_DIR) --exe -o $(abspath $(BIN))

run: $(BIN) $(IMG) $(USB)
	@$(BIN) $(IMG) $(USB)

gdb: $(BIN) $(IMG) $(USB)
	@gdb --args $(BIN) $(IMG) $(USB)

