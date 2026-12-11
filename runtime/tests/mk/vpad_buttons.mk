# 按钮版（内置方案 buttons，星布谷地抄法）：几何与选择持久化在 vpad_layout.{h,m}、菜单切换在 vpad.m（ios/vpad_layout.h 的注释写了按钮总表与菜单切换）
#   Mac 上编 Foundation 单测直接跑；vpad.m / vpad_settings.m 再做语法与类型检查（菜单切换在 vpad.m，Foundation 单测编不到）
NATIVE_TEST_OWN += vpad_buttons
.PHONY: native-test-vpad_buttons
native-test-vpad_buttons:
	@mkdir -p $(BUILD)/tests
	$(CC) $(CFLAGS) -std=gnu11 -fobjc-arc -framework Foundation -framework CoreGraphics -o $(BUILD)/tests/t_vpad_buttons runtime/tests/t_vpad_buttons.m ios/vpad_layout.m
	$(BUILD)/tests/t_vpad_buttons
ifeq ($(S2A_UNAME),Darwin)
	@$(IOS_CC) -fsyntax-only -fobjc-arc $(NATIVE_INC) -Iruntime/src -Iruntime/ns2pro/include ios/vpad.m ios/vpad_settings.m
endif
TEST_TARGETS += native-test-vpad_buttons
