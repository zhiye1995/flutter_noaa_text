# 快速开始指南

## ✅ 已准备就绪

您的示例应用已经完全配置好，可以直接运行！

### 📁 确认清单

- ✅ Assets 文件夹存在：`example/assets/`
- ✅ 字体文件已添加：包含 19 个 TTF 字体文件
- ✅ 配置文件正确：`pubspec.yaml` 已正确配置
- ✅ 代码无错误：所有 lint 检查通过

---

## 🚀 立即运行

### 方法 1: 使用命令行

```bash
# 切换到 example 目录
cd example

# 运行应用（Windows）
flutter run -d windows

# 或运行在其他平台
flutter run -d chrome    # Web
flutter run -d macos     # macOS
flutter run -d linux     # Linux
```

### 方法 2: 使用 IDE

**VS Code**:
1. 打开 `example/lib/main.dart`
2. 按 F5 或点击 "Run and Debug"
3. 选择设备（Windows/Chrome/等）

**Android Studio / IntelliJ**:
1. 打开 example 项目
2. 选择运行设备
3. 点击运行按钮

---

## 🎨 应用功能

运行后，你将看到：

### 1. 文本输入区
- 可以输入任意中文或英文文字
- 实时更新显示

### 2. 控制面板
- **字体大小滑块**: 12-120px 可调
- **加粗开关**: 合成加粗效果
- **斜体开关**: 合成斜体效果

### 3. 对比展示
- **区域 1**: Flutter 原生 Text（平滑抗锯齿）
- **区域 2**: NoaaText（清晰锐利无抗锯齿）

### 4. 说明卡片
- 详细的技术说明
- 各种特性介绍

---

## 🔍 观察要点

### 抗锯齿对比
- **原生 Text**: 边缘平滑过渡，有灰色阴影
- **NoaaText**: 边缘清晰锐利，黑白分明

### 缩放测试
- 调整字体大小到不同值
- 观察两种渲染方式的差异
- 特别注意小字号（12-24px）和大字号（72-120px）的表现

### 样式测试
- 打开/关闭加粗，观察描边效果
- 打开/关闭斜体，观察倾斜角度
- 组合使用加粗+斜体

---

## 💡 使用提示

### 切换字体

如果想使用其他字体，修改 `lib/main.dart` 第 52 行：

```dart
// 当前使用微软雅黑
final data = await rootBundle.load('assets/微软雅黑.ttf');

// 可改为其他字体，例如：
final data = await rootBundle.load('assets/fzwb.ttf');          // 方正魏碑
final data = await rootBundle.load('assets/黑体.ttf');           // 黑体
final data = await rootBundle.load('assets/楷体.ttf');           // 楷体
```

同时修改第 208 行的 fontFamily（用于原生 Text 对比）：

```dart
fontFamily: '微软雅黑',  // 改为对应的字体家族名
```

### 测试不同字符集

输入框支持：
- ✅ 中文字符
- ✅ 英文字符
- ✅ 数字
- ✅ 标点符号

尝试输入不同的字符组合观察效果！

---

## 🐛 故障排除

### 问题：应用启动后一直显示"加载字体中..."

**解决方案**:
1. 检查控制台是否有错误信息
2. 确认字体文件完整（不是 0 字节）
3. 尝试使用其他字体文件
4. 清理并重新构建：
   ```bash
   flutter clean
   flutter pub get
   flutter run
   ```

### 问题：文本显示为空白或方块

**可能原因**:
- 字体文件不支持当前输入的字符
- 字体文件损坏

**解决方案**:
- 尝试输入该字体支持的字符
- 更换其他字体文件

### 问题：编译错误

**解决方案**:
```bash
cd example
flutter clean
flutter pub get
flutter analyze  # 检查是否有错误
flutter run
```

---

## 📚 了解更多

- **详细使用文档**: `../lib/README.md`
- **完整指南**: `../USAGE_GUIDE.md`
- **设置说明**: `SETUP.md`
- **诊断报告**: `DIAGNOSTIC_REPORT.md`

---

## 🎯 下一步

尝试在你自己的项目中使用 NoaaText：

```dart
import 'package:flutter_noaa_text/flutter_noaa_text.dart';

// 1. 加载字体
final data = await rootBundle.load('assets/你的字体.ttf');
final reader = PMFontReader();
final font = reader.parseTTFAsset(data);

// 2. 使用 NoaaText
NoaaText(
  '你的文本',
  font: font,
  style: NoaaTextStyle(
    fontSize: 48,
    fontWeight: FontWeight.bold,
  ),
)
```

祝使用愉快！🎉

