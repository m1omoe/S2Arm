// 按钮版（内置方案 buttons，星布谷地抄法，ios/vpad_layout.{h,m} 内置 id + 几何；菜单切换在 ios/vpad.m）。
// 跑：make native-test-vpad_buttons。只测宿主侧能算的部分（Foundation 单测编不到 UIKit，vpad.m 菜单切换靠 -fsyntax-only + 真机）：
//   ① 选 buttons：写盘 .selection.json、重开仍是 buttons、不走 touch 那条路（不建 .last_keys.json、不改选中为 touch）
//   ② buttons 是内置方案：isBuiltinIdentifier 真、selectedLayout 返回 nil 且不报错（没有对应文件）；
//      buttonsForSafeRect 几何（832×419 安全区，效果图 21 定稿）：14 键齐全、A 树钮 92pt (724,342)、Y (649,293) / B (626,358) 各 46pt、
//      转盘↑ 100pt (734,237)、X 背包 (792,40) / ZL 手机 (754,108) 各 56pt、ZR 笑脸药丸 58×24 (442,37)、
//      PLUS (130,43) / L (260,37) / MINUS (310,37) / DOWN (555,37) / R (605,37) 顶行、LEFT (60,130) / RIGHT (60,190) 左缘、
//      左右摇杆激活区各半屏且半径 56pt；任意两键圆心距不小于半径和（-1pt 容差，最紧的是 A–UP（转盘）约 9.5pt）
//   ③ 从 buttons 切「仅触屏」再切回：.last_keys.json 记下 buttons，切回时按它恢复成 buttons（齿轮「隐藏按键」/「显示按键」同一条路）
//   ④ id 为 buttons 的布局文件不进列表（内置名保留）：layouts 跳过并报一条诊断；saveLayout 直接拒绝
//   ⑤ 旧 id gesture 是 buttons 的别名：selectIdentifier:@"gesture" 选中 buttons 且盘上写 buttons；
//      .last_keys.json 记 gesture 时切回 buttons（lastKeysIdentifier 映射）
//   ⑥ id 为 gesture 的布局文件同样不进列表、saveLayout 拒绝（gesture 仍是保留的内置 id，只是不再是可选方案）
// 期望手写，不跑被测实现推导。红判据：未改的 main 上没有 S2AVPadLayoutButtonsIdentifier，编不过（红）。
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
static NSDictionary *btn(S2AVPadLayout *l, NSString *ident) {
    for (NSDictionary *b in l.buttons) if ([b[@"id"] isEqualToString:ident]) return b;
    return nil;
}
int main(void) { @autoreleasepool {
    NSError *e; NSString *b = S2AVPadLayoutButtonsIdentifier; NSString *g = S2AVPadLayoutGestureIdentifier;
    // ①
    NSURL *d1 = tmpdir(); S2AVPadLayoutStore *s = [[S2AVPadLayoutStore alloc] initWithDirectory:d1];
    BOOL ok = [s selectIdentifier:b error:&e];
    S2AVPadLayoutStore *s1r = [[S2AVPadLayoutStore alloc] initWithDirectory:d1];
    CK(ok && [s.selectedIdentifier isEqualToString:b] && [readSel(d1) isEqualToString:b] && [s1r.selectedIdentifier isEqualToString:b] && !has(d1, @".last_keys.json"),
       "① 选 buttons：写盘 .selection.json、重开仍是 buttons、不走 touch 路（实得 ok %d 选中 %s 盘上 %s 重开 %s last_keys %d）",
       ok, s.selectedIdentifier.UTF8String, readSel(d1).UTF8String, s1r.selectedIdentifier.UTF8String, has(d1, @".last_keys.json"));
    // ②
    NSError *e2; S2AVPadLayout *sel = [s selectedLayout:&e2];
    S2AVPadLayout *bl = [S2AVPadLayout buttonsForSafeRect:CGRectMake(0, 0, 832, 419)];
    double w = 832, h = 419, unit = 419;
    NSSet *want = [NSSet setWithObjects:@"A", @"B", @"X", @"Y", @"UP", @"LEFT", @"RIGHT", @"ZL", @"ZR", @"PLUS", @"MINUS", @"L", @"R", @"DOWN", nil];
    NSMutableSet *got = [NSMutableSet set];
    double minMargin = 1e9;
    for (NSDictionary *bb in bl.buttons) [got addObject:bb[@"id"]];
    for (NSDictionary *p in bl.buttons) for (NSDictionary *q in bl.buttons) {
        if (p == q) continue;
        double dx = ([p[@"x"] doubleValue] - [q[@"x"] doubleValue]) * w, dy = ([p[@"y"] doubleValue] - [q[@"y"] doubleValue]) * h;
        double margin = hypot(dx, dy) - ([p[@"width"] doubleValue] + [q[@"width"] doubleValue]) * unit / 2;
        if (margin < minMargin) minMargin = margin;
    }
    NSDictionary *a = btn(bl, @"A"), *y = btn(bl, @"Y"), *b = btn(bl, @"B"), *up = btn(bl, @"UP"), *x = btn(bl, @"X"), *zl = btn(bl, @"ZL"), *zr = btn(bl, @"ZR"),
        *plus = btn(bl, @"PLUS"), *l = btn(bl, @"L"), *r = btn(bl, @"R"), *minus = btn(bl, @"MINUS"), *down = btn(bl, @"DOWN"),
        *left = btn(bl, @"LEFT"), *right = btn(bl, @"RIGHT");
    double ax = [a[@"x"] doubleValue] * w, ay = [a[@"y"] doubleValue] * h;
    double yx = [y[@"x"] doubleValue] * w, yy = [y[@"y"] doubleValue] * h;
    double distAY = hypot(ax - yx, ay - yy);
    NSDictionary *ls = bl.sticks[0], *rs = bl.sticks[1];
    BOOL geom = bl.buttons.count == 14 && [got isEqualToSet:want]
        && fabs(ax - 724) < 2 && fabs(ay - 342) < 2 && fabs([a[@"width"] doubleValue] * unit - 92) < 1   // A 树钮 92pt (724,342)
        && fabs(distAY - 89.6) < 3 && (ax - yx) > 0 && (ay - yy) > 0   // Y 在 A 左上方，间距约 89.6pt
        && fabs(yx - 649) < 2 && fabs(yy - 293) < 2 && fabs([y[@"width"] doubleValue] * unit - 46) < 1
        && fabs([b[@"x"] doubleValue] * w - 626) < 2 && fabs([b[@"y"] doubleValue] * h - 358) < 2 && fabs([b[@"width"] doubleValue] * unit - 46) < 1
        && fabs([up[@"x"] doubleValue] * w - 734) < 2 && fabs([up[@"y"] doubleValue] * h - 237) < 2 && fabs([up[@"width"] doubleValue] * unit - 100) < 1   // 转盘 100pt（UP 键的画法）
        && fabs([x[@"x"] doubleValue] * w - 792) < 2 && fabs([x[@"y"] doubleValue] * h - 40) < 2 && fabs([x[@"width"] doubleValue] * unit - 56) < 1
        && fabs([zl[@"x"] doubleValue] * w - 754) < 2 && fabs([zl[@"y"] doubleValue] * h - 108) < 2 && fabs([zl[@"width"] doubleValue] * unit - 56) < 1
        && fabs([zr[@"x"] doubleValue] * w - 442) < 2 && fabs([zr[@"y"] doubleValue] * h - 37) < 2
        && fabs([zr[@"width"] doubleValue] * unit - 58) < 1 && fabs([zr[@"height"] doubleValue] * unit - 24) < 1   // ZR 笑脸药丸 58×24（宽高分开算）
        && fabs([plus[@"x"] doubleValue] * w - 130) < 2 && fabs([plus[@"y"] doubleValue] * h - 43) < 2
        && fabs([l[@"x"] doubleValue] * w - 260) < 2 && fabs([l[@"y"] doubleValue] * h - 37) < 2
        && fabs([r[@"x"] doubleValue] * w - 605) < 2 && fabs([r[@"y"] doubleValue] * h - 37) < 2
        && fabs([minus[@"x"] doubleValue] * w - 310) < 2 && fabs([minus[@"y"] doubleValue] * h - 37) < 2
        && fabs([down[@"x"] doubleValue] * w - 555) < 2 && fabs([down[@"y"] doubleValue] * h - 37) < 2
        && fabs([left[@"x"] doubleValue] * w - 60) < 2 && fabs([left[@"y"] doubleValue] * h - 130) < 2
        && fabs([right[@"x"] doubleValue] * w - 60) < 2 && fabs([right[@"y"] doubleValue] * h - 190) < 2
        && bl.sticks.count == 2 && fabs([ls[@"activation"][@"width"] doubleValue] - 0.5) < 0.01 && fabs([rs[@"activation"][@"x"] doubleValue] - 0.5) < 0.01
        && fabs([ls[@"radius"] doubleValue] * unit - 56) < 1 && fabs([rs[@"radius"] doubleValue] * unit - 56) < 1
        && minMargin >= -1;   // 任意两键圆心距不小于半径和（-1pt 容差，ZR 药丸按 58pt 宽算、偏保守）；最紧 A–UP（转盘）约 9.5pt
    CK([S2AVPadLayout isBuiltinIdentifier:b] && sel == nil && e2 == nil && geom,
       "② buttons 是内置方案：isBuiltin 真、selectedLayout nil 且不报错；几何 14 键齐、A(%.0f,%.0f) Y 距 A %.1fpt、最小键距余量 %.1fpt（实得 %d %s %s 键数 %lu 摇杆 %lu）",
       ax, ay, distAY, minMargin, [S2AVPadLayout isBuiltinIdentifier:b], sel ? "非空" : "nil", e2 ? e2.localizedDescription.UTF8String : "无错",
       (unsigned long)bl.buttons.count, (unsigned long)bl.sticks.count);
    // ③
    int r1 = [s setTouchOnly:YES error:&e];
    int r2 = [s setTouchOnly:NO error:&e];
    CK(r1 == 1 && [s.selectedIdentifier isEqualToString:b] && r2 == 1 && [readLastKeys(d1) isEqualToString:b],
       "③ buttons→仅触屏→切回：各 1、.last_keys.json 记 buttons、切回 buttons（实得 %d %d last_keys %s 选中 %s）",
       r1, r2, readLastKeys(d1).UTF8String, s.selectedIdentifier.UTF8String);
    // ④
    NSURL *d4 = tmpdir(); S2AVPadLayoutStore *f = [[S2AVPadLayoutStore alloc] initWithDirectory:d4];
    S2AVPadLayout *def = [S2AVPadLayout defaultForSafeRect:CGRectMake(0, 0, 832, 419)];
    NSData *data = [def JSONData:&e];
    NSMutableDictionary *doc = [[NSJSONSerialization JSONObjectWithData:data options:0 error:nil] mutableCopy];
    doc[@"id"] = b;
    NSData *bdata = [NSJSONSerialization dataWithJSONObject:doc options:0 error:&e];
    S2AVPadLayout *bl2 = [S2AVPadLayout readData:bdata error:&e];
    BOOL saved = bl2 ? [f saveLayout:bl2 error:&e] : NO;
    [NSFileManager.defaultManager createDirectoryAtURL:d4 withIntermediateDirectories:YES attributes:nil error:nil];
    [bdata writeToURL:[d4 URLByAppendingPathComponent:@"buttons.json"] options:NSDataWritingAtomic error:nil];
    S2AVPadLayoutStore *f2 = [[S2AVPadLayoutStore alloc] initWithDirectory:d4];
    NSArray *layouts = [f2 layouts];
    BOOL listed = NO; for (S2AVPadLayout *l in layouts) if ([l.identifier isEqualToString:b]) listed = YES;
    CK(bl2 && [bl2.identifier isEqualToString:b] && !saved && !listed && f2.diagnostics.count > 0,
       "④ buttons.json 不进列表、saveLayout 拒绝、记一条诊断（实得 读回 %d 保存 %d 在列 %d 诊断 %lu）",
       bl2 != nil, saved, listed, (unsigned long)f2.diagnostics.count);
    // ⑤
    NSURL *d5 = tmpdir(); S2AVPadLayoutStore *s5 = [[S2AVPadLayoutStore alloc] initWithDirectory:d5];
    BOOL ok5 = [s5 selectIdentifier:g error:&e];
    S2AVPadLayoutStore *s5r = [[S2AVPadLayoutStore alloc] initWithDirectory:d5];
    S2AVPadLayoutStore *s5b = [[S2AVPadLayoutStore alloc] initWithDirectory:d5];
    int r5a = [s5b setTouchOnly:YES error:&e];   // 先切仅触屏：.last_keys.json 记下 buttons
    NSData *lk = [NSJSONSerialization dataWithJSONObject:@{@"schemaVersion": @1, @"id": g} options:0 error:nil];
    [lk writeToURL:[d5 URLByAppendingPathComponent:@".last_keys.json"] options:NSDataWritingAtomic error:nil];   // 模拟旧记录：切走前记的是 gesture
    int r5 = [s5b setTouchOnly:NO error:&e];   // 切回：lastKeysIdentifier 把 gesture 映射成 buttons
    CK(ok5 && [s5.selectedIdentifier isEqualToString:b] && [readSel(d5) isEqualToString:b] && [s5r.selectedIdentifier isEqualToString:b]
       && r5a == 1 && r5 == 1 && [s5b.selectedIdentifier isEqualToString:b],
       "⑤ gesture 是 buttons 别名：选 gesture 即 buttons 且写盘 buttons；.last_keys.json 记 gesture 时切回 buttons（实得 ok %d 选中 %s 盘上 %s 切走 %d 切回 %d 选中 %s）",
       ok5, s5.selectedIdentifier.UTF8String, readSel(d5).UTF8String, r5a, r5, s5b.selectedIdentifier.UTF8String);
    // ⑥
    NSURL *d6 = tmpdir(); S2AVPadLayoutStore *f6 = [[S2AVPadLayoutStore alloc] initWithDirectory:d6];
    NSMutableDictionary *doc6 = [[NSJSONSerialization JSONObjectWithData:data options:0 error:nil] mutableCopy];
    doc6[@"id"] = g;
    NSData *gdata = [NSJSONSerialization dataWithJSONObject:doc6 options:0 error:&e];
    S2AVPadLayout *gl = [S2AVPadLayout readData:gdata error:&e];
    BOOL saved6 = gl ? [f6 saveLayout:gl error:&e] : NO;
    [NSFileManager.defaultManager createDirectoryAtURL:d6 withIntermediateDirectories:YES attributes:nil error:nil];
    [gdata writeToURL:[d6 URLByAppendingPathComponent:@"gesture.json"] options:NSDataWritingAtomic error:nil];
    S2AVPadLayoutStore *f6r = [[S2AVPadLayoutStore alloc] initWithDirectory:d6];
    BOOL listed6 = NO; for (S2AVPadLayout *l in f6r.layouts) if ([l.identifier isEqualToString:g]) listed6 = YES;
    CK(gl && [gl.identifier isEqualToString:g] && !saved6 && !listed6 && f6r.diagnostics.count > 0,
       "⑥ gesture.json 不进列表、saveLayout 拒绝、记一条诊断（实得 读回 %d 保存 %d 在列 %d 诊断 %lu）",
       gl != nil, saved6, listed6, (unsigned long)f6r.diagnostics.count);
    for (NSURL *d in @[d1, d4, d5, d6]) [NSFileManager.defaultManager removeItemAtURL:d error:nil];
    if (bad) printf("t_vpad_buttons：%d 项不过\n", bad); else printf("✓ t_vpad_buttons：6 项（选 buttons 持久化 / 内置无文件 + 几何 / 切触屏往返记 buttons / 内置名保留 buttons / gesture 别名 / 内置名保留 gesture）\n");
    return bad ? 1 : 0;
} }
