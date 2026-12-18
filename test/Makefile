# Cocotb test Makefile
SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR := $(abspath $(CURDIR)/../src)
PROJECT_SOURCES := project.v instruction_decoder.v register_file.v alu.v processor.v

VERILOG_SOURCES := $(addprefix $(SRC_DIR)/,$(PROJECT_SOURCES))
VERILOG_SOURCES += $(CURDIR)/tb.v

TOPLEVEL := tb
COCOTB_TEST_MODULES := test
SIM_BUILD := sim_build/rtl

include $(shell cocotb-config --makefiles)/Makefile.sim
