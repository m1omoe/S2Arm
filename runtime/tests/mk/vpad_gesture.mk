# 隐形手势纯触控（内置方案 gesture）：手势判定在 vpad.m 状态机、内置 id 与选择持久化在 vpad_layout.{h,m}（ios/vpad_layout.h 的注释写了手势总表与取舍）
#   Mac 上编 Foundation 单测直接跑；vpad.m / vpad_settings.m 再做语法与类型检查（手势状态机在 vpad.m，Foundation 单测编不到）
NATIVE_TEST_OWN += vpad_gesture
.PHONY: native-test-vpad_gesture
native-test-vpad_gesture:
	@mkdir -p $(BUILD)/tests
	$(CC) $(CFLAGS) -std=gnu11 -fobjc-arc -framework Foundation -framework CoreGraphics -o $(BUILD)/tests/t_vpad_gesture runtime/tests/t_vpad_gesture.m ios/vpad_layout.m
	$(BUILD)/tests/t_vpad_gesture
ifeq ($(S2A_UNAME),Darwin)
	@$(IOS_CC) -fsyntax-only -fobjc-arc $(NATIVE_INC) -Iruntime/src -Iruntime/ns2pro/include ios/vpad.m ios/vpad_settings.m
endif
TEST_TARGETS += native-test-vpad_gesture
