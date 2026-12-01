.DEFAULT_GOAL := all

TOP := $(abspath ..)
include $(TOP)/mk/common.mk

PROJECT := cmsis-dsp
OUT     := $(BUILD_ROOT)/$(PROJECT)
TARGET  := $(OUT)/$(PROJECT).a

SRCS := \
	src/Source/BasicMathFunctions/BasicMathFunctions.c \
	src/Source/BayesFunctions/BayesFunctions.c \
	src/Source/cmsis-dsp-test.c \
	src/Source/CommonTables/CommonTables.c \
	src/Source/ComplexMathFunctions/ComplexMathFunctions.c \
	src/Source/ControllerFunctions/ControllerFunctions.c \
	src/Source/DistanceFunctions/DistanceFunctions.c \
	src/Source/FastMathFunctions/FastMathFunctions.c \
	src/Source/FilteringFunctions/FilteringFunctions.c \
	src/Source/InterpolationFunctions/InterpolationFunctions.c \
	src/Source/MatrixFunctions/MatrixFunctions.c \
	src/Source/QuaternionMathFunctions/QuaternionMathFunctions.c \
	src/Source/StatisticsFunctions/StatisticsFunctions.c \
	src/Source/SupportFunctions/SupportFunctions.c \
	src/Source/SVMFunctions/SVMFunctions.c \
	src/Source/TransformFunctions/TransformFunctions.c \
	src/Source/WindowFunctions/WindowFunctions.c

OBJS := $(addprefix $(OUT)/,$(notdir $(SRCS:.c=.o)))
DEPS := $(OBJS:.o=.d)

USER_INCLUDES := \
	-I$(CMSIS5_INC) \
	-I$(TOP)/cmsis-dsp/src/Include \
	-I$(TOP)/cmsis-dsp/src/PrivateInclude \
	-I$(TOP)/inc \
	-I$(TOP)/sys/src \
	-I$(TOP)/freertos/src/inc

WARNINGS := \
	-Wall \
	-Wextra \
	-Wsign-compare \
	-Wdouble-promotion

OPT_FLAGS := -O3
EXTRA_C_FLAGS := -ffast-math
CC1_FLAGS := $(CW_CC1_PRE_FLAGS) $(USER_INCLUDES) $(CW_COMMON_DEFS)
CC1_POST_FLAGS := $(CW_CC1_BASE_FLAGS) $(WARNINGS) $(EXTRA_C_FLAGS) $(OPT_FLAGS) $(CW_CODEGEN_FLAGS)
AS_FLAGS := --traditional-format $(USER_INCLUDES) $(CPU_AS_FLAGS)

.PHONY: all clean
all: check-toolchain $(TARGET)

$(TARGET): $(OBJS)
	@echo "  AR      $@"
	@rm -f "$@"
	$(AR) -rcs "$@" $(OBJS)

define COMPILE_C
$(OUT)/$(notdir $(1:.c=.o)): $(1) | $(OUT)
	@echo "  CC      $$<"
	$(CC1) $(CC1_FLAGS) -MD "$(OUT)/$(notdir $(1:.c=.d))" -MQ "$$@" $(CC1_POST_FLAGS) "$$<" -o "$(OUT)/$(notdir $(1:.c=.asm))"
	$(AS) $(AS_FLAGS) "$(OUT)/$(notdir $(1:.c=.asm))" -o "$$@"
	@rm -f "$(OUT)/$(notdir $(1:.c=.asm))"
endef
$(foreach src,$(SRCS),$(eval $(call COMPILE_C,$(src))))

$(OUT):
	@mkdir -p "$@"

clean:
	@rm -rf "$(OUT)"

-include $(DEPS)
