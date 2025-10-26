# flutter_noaa_text

🎨 **基于路径绘制的无抗锯齿文本渲染库** - Flutter NoaaText

没有抗锯齿的字体渲染解决方案，通过直接绘制 TTF 字体的矢量路径实现精确控制。

## ✨ 特性

- 🎯 **路径绘制** - 解析 TTF 字体文件，通过矢量路径精确绘制文本
- 🚫 **无抗锯齿** - 完全禁用抗锯齿，获得清晰锐利的边缘
- 💪 **合成加粗** - 使用描边+填充技术模拟加粗效果，无需额外字体文件
- 📐 **合成斜体** - 使用 Matrix4 剪切变换实现斜体效果
- 📝 **自动换行** - 支持根据容器宽度自动换行，智能处理中英文混排
- 🔄 **字体缓存** - 内置字体管理器，自动缓存已加载字体

## 📦 依赖

本项目依赖独立的 TTF 字体解析库：

```yaml
dependencies:
  flutter_ttf_parser:
    git:
      url: https://gitea.cquni.com/yangjie/flutter_ttf_parser.git
```

## 🚀 快速开始

### 1. 添加依赖

```yaml
# pubspec.yaml
dependencies:
  flutter_noaa_text:
    git:
      url: [你的仓库地址]
```

### 2. 添加字体文件

```yaml
# pubspec.yaml
flutter:
  assets:
    - assets/fonts/song_ti.ttf
```

### 3. 使用示例

```dart
import 'package:flutter_noaa_text/flutter_noaa_text.dart';

// 加载字体
final fontManager = NoaaFontManager();
final font = await fontManager.loadFont('assets/fonts/song_ti.ttf');

// 使用 NoaaText
NoaaText(
  '你好世界',
  font: font,
  style: NoaaTextStyle(
    fontSize: 48.0,
    color: Colors.black,
    fontWeight: FontWeight.bold,    // 合成加粗
    fontStyle: FontStyle.italic,    // 合成斜体
    disableAntiAlias: true,         // 禁用抗锯齿
  ),
)
```

## 📖 详细文档

- [库文档](lib/README.md) - 完整的 API 文档和使用说明
- [迁移说明](MIGRATION.md) - 从本地 ttf_parser 迁移到外部库的说明
- [示例应用](example/README.md) - 完整的示例应用

## 🎯 核心组件

### NoaaText Widget
无抗锯齿文本渲染组件，支持自动换行、多行显示等。

### NoaaFontManager
字体缓存管理器，避免重复加载字体文件。

### NoaaTextPainter
自定义文本绘制器，基于 Canvas 绘制矢量路径。

### NoaaTextStyle
文本样式配置，支持字体大小、颜色、加粗、斜体等。

## 🔧 技术实现

- **字体解析**: 使用 [flutter_ttf_parser](https://gitea.cquni.com/yangjie/flutter_ttf_parser.git) 解析 TTF 字体文件
- **路径绘制**: 通过 `unitsPerEm` 精确计算缩放比例，使用 Canvas 绘制矢量路径
- **合成加粗**: 先绘制约 3% 字号宽度的描边，再填充中心
- **合成斜体**: 使用 Matrix4 水平剪切变换（系数 -0.2），倾斜约 12 度
- **自动换行**: 英文字符宽度为中文的一半，智能混排

## 📱 示例应用

运行示例应用查看完整功能：

```bash
cd example
flutter run
```

示例包含：
- 🎨 多种字体选择
- 📏 字体大小调整
- 💪 加粗/斜体效果
- 📊 与 Flutter 原生 Text 对比
- 📸 导出图片功能
- ℹ️ 字体详细信息查看

## 🛠️ 开发

### 获取依赖
```bash
flutter pub get
```

### 分析代码
```bash
flutter analyze
```

### 运行测试
```bash
flutter test
```

## 📄 许可证

请查看 [LICENSE](LICENSE) 文件。

## 🔗 相关项目

- [flutter_ttf_parser](https://gitea.cquni.com/yangjie/flutter_ttf_parser.git) - TTF 字体解析库

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

---

**注意**: 本项目使用了 Git 依赖，设置了 `publish_to: none`，暂不支持发布到 pub.dev。

