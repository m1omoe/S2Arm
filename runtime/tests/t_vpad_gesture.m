// 隐形手势纯触控（内置方案 gesture，ios/vpad.m 手势状态机 + ios/vpad_layout.{h,m} 内置 id）。
// 跑：make native-test-vpad_gesture。只测宿主侧能算的部分（Foundation 单测编不到 UIKit，vpad.m 状态机靠 -fsyntax-only + 真机）：
//   ① 选 gesture：写盘 .selection.json、重开仍是 gesture、不走 touch 那条路（不建 .last_keys.json、不改选中为 touch）
//   ② gesture 是内置方案：isBuiltinIdentifier 真、selectedLayout 返回 nil 且不报错（没有对应文件）
//   ③ 从 gesture 切「仅触屏」再切回：.last_keys.json 记下 gesture，切回时按它恢复成 gesture（齿轮「隐藏按键」/「显示按键」同一条路）
//   ④ id 为 gesture 的布局文件不进列表（内置名保留）：layouts 跳过并报一条诊断；saveLayout 直接拒绝
// 期望手写，不跑被测实现推导。红判据：未改的 main 上没有 S2AVPadLayoutGestureIdentifier，编不过（红）。
#import <Foundation/Foundation.h>
#import "../../ios/vpad_layout.h"
static int bad;
#define CK(c, ...) do { if (c) printf("✓ " __VA_ARGS__); else { printf("✗ " __VA_ARGS__); bad++; } printf("\n"); } while (0)
static NSURL *tmpdir(void) { return [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString] isDirectory:YES]; }
static BOOL has(NSURL *d, NSString *name) { return [NSFileManager.defaultManager fileExistsAtPath:[d URLByAppendingPathComponent:name].path]; }
static NSString *readSel(NSURL *d) {
    NSData *data = [NSData dataWithContentsOfURL:[d URLByAppendingPathComponent:@".selection.json"]];
    id v = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    return [v isKindOfClass:NSDictionary.class] ? v[@"id"] : nil;
}
static NSString *readLastKeys(NSURL *d) {
    NSData *data = [NSData dataWithContentsOfURL:[d URLByAppendingPathComponent:@".last_keys.json"]];
    id v = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
    return [v isKindOfClass:NSDictionary.class] ? v[@"id"] : nil;
}
int main(void) { @autoreleasepool {
    NSError *e; NSString *g = S2AVPadLayoutGestureIdentifier;
    // ①
    NSURL *d1 = tmpdir(); S2AVPadLayoutStore *s = [[S2AVPadLayoutStore alloc] initWithDirectory:d1];
    BOOL ok = [s selectIdentifier:g error:&e];
    S2AVPadLayoutStore *s1r = [[S2AVPadLayoutStore alloc] initWithDirectory:d1];
    CK(ok && [s.selectedIdentifier isEqualToString:g] && [readSel(d1) isEqualToString:g] && [s1r.selectedIdentifier isEqualToString:g] && !has(d1, @".last_keys.json"),
       "① 选 gesture：写盘 .selection.json、重开仍是 gesture、不走 touch 路（实得 ok %d 选中 %s 盘上 %s 重开 %s last_keys %d）",
       ok, s.selectedIdentifier.UTF8String, readSel(d1).UTF8String, s1r.selectedIdentifier.UTF8String, has(d1, @".last_keys.json"));
    // ②
    NSError *e2; S2AVPadLayout *sel = [s selectedLayout:&e2];
    CK([S2AVPadLayout isBuiltinIdentifier:g] && sel == nil && e2 == nil,
       "② gesture 是内置方案：isBuiltin 真、selectedLayout nil 且不报错（实得 %d %s %s）",
       [S2AVPadLayout isBuiltinIdentifier:g], sel ? "非空" : "nil", e2 ? e2.localizedDescription.UTF8String : "无错");
    // ③
    int r1 = [s setTouchOnly:YES error:&e];
    int r2 = [s setTouchOnly:NO error:&e];
    CK(r1 == 1 && [s.selectedIdentifier isEqualToString:g] && r2 == 1 && [readLastKeys(d1) isEqualToString:g],
       "③ gesture→仅触屏→切回：各 1、.last_keys.json 记 gesture、切回 gesture（实得 %d %d last_keys %s 选中 %s）",
       r1, r2, readLastKeys(d1).UTF8String, s.selectedIdentifier.UTF8String);
    // ④
    NSURL *d4 = tmpdir(); S2AVPadLayoutStore *f = [[S2AVPadLayoutStore alloc] initWithDirectory:d4];
    S2AVPadLayout *def = [S2AVPadLayout defaultForSafeRect:CGRectMake(0, 0, 832, 419)];
    NSData *data = [def JSONData:&e];
    NSMutableDictionary *doc = [[NSJSONSerialization JSONObjectWithData:data options:0 error:nil] mutableCopy];
    doc[@"id"] = g;
    NSData *gdata = [NSJSONSerialization dataWithJSONObject:doc options:0 error:&e];
    S2AVPadLayout *gl = [S2AVPadLayout readData:gdata error:&e];
    BOOL saved = gl ? [f saveLayout:gl error:&e] : NO;
    [NSFileManager.defaultManager createDirectoryAtURL:d4 withIntermediateDirectories:YES attributes:nil error:nil];
    [gdata writeToURL:[d4 URLByAppendingPathComponent:@"gesture.json"] options:NSDataWritingAtomic error:nil];
    S2AVPadLayoutStore *f2 = [[S2AVPadLayoutStore alloc] initWithDirectory:d4];
    NSArray *layouts = [f2 layouts];
    BOOL listed = NO; for (S2AVPadLayout *l in layouts) if ([l.identifier isEqualToString:g]) listed = YES;
    CK(gl && [gl.identifier isEqualToString:g] && !saved && !listed && f2.diagnostics.count > 0,
       "④ gesture.json 不进列表、saveLayout 拒绝、记一条诊断（实得 读回 %d 保存 %d 在列 %d 诊断 %lu）",
       gl != nil, saved, listed, (unsigned long)f2.diagnostics.count);
    for (NSURL *d in @[d1, d4]) [NSFileManager.defaultManager removeItemAtURL:d error:nil];
    if (bad) printf("t_vpad_gesture：%d 项不过\n", bad); else printf("✓ t_vpad_gesture：4 项（选 gesture 持久化 / 内置无文件 / 切触屏往返记 gesture / 内置名保留）\n");
    return bad ? 1 : 0;
} }
