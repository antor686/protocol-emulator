SIM ?= icarus
TOPLEVEL_LANG ?= verilog
SRC_DIR := $(abspath $(CURDIR)/../src)
PROJECT_SOURCES := reset_controller.sv instruction_decoder.sv execution_alu.sv register_bank.sv sram_bb.v sram_model.v instruction_memory.sv fifo_sync.sv timing_unit.sv gpio_controller.sv event_controller.sv interrupt_controller.sv trace_controller.sv register_file.sv execution_engine.sv host_spi_interface.sv formal_properties.sv protocol_emulator_top.sv
VERILOG_SOURCES := $(addprefix $(SRC_DIR)/,$(PROJECT_SOURCES))
VERILOG_SOURCES += $(CURDIR)/tb.v
COMPILE_ARGS += -DSIM
TOPLEVEL := tb
COCOTB_TEST_MODULES := test_system
SIM_BUILD := sim_build/rtl
include $(shell cocotb-config --makefiles)/Makefile.sim
