## 0.0.1

### 🎉 初始版本

基于路径绘制的无抗锯齿文本渲染库首次发布。

#### ✨ 主要特性

- **路径绘制**: 解析 TTF 字体文件，通过矢量路径绘制文本
- **无抗锯齿**: 禁用抗锯齿渲染，获得清晰锐利的边缘
- **合成加粗**: 使用描边+填充技术模拟加粗效果
- **合成斜体**: 使用 Matrix4 剪切变换实现斜体效果
- **自动换行**: 支持根据容器宽度自动换行，智能处理中英文混排
- **字体缓存**: 内置 NoaaFontManager，自动缓存已加载字体

#### 📦 核心组件

- `NoaaText` - 无抗锯齿文本 Widget
- `NoaaTextStyle` - 文本样式配置
- `NoaaTextPainter` - 自定义文本绘制器
- `NoaaTextUtils` - 文本处理工具类
- `NoaaFontManager` - 字体缓存管理器

#### 🔧 技术架构

- **字体解析**: 使用独立的 `flutter_ttf_parser` 库解析 TTF 字体文件
- **依赖管理**: 通过 Git 引入外部库，代码结构更清晰
- **缓存优化**: 字体对象单例缓存，避免重复加载

#### 📱 示例应用

包含完整的示例应用，展示以下功能：
- 多种字体选择（11 种中文字体）
- 字体大小调整（12-120px）
- 加粗/斜体效果切换
- 与 Flutter 原生 Text 对比
- 导出图片功能
- 字体详细信息查看页面

#### 🗂️ 项目结构

```
lib/
├── flutter_noaa_text.dart    # 主入口文件
├── noaa_text.dart             # NoaaText Widget
├── noaa_text_style.dart       # 样式配置
├── noaa_text_painter.dart     # 自定义绘制器
├── noaa_text_utils.dart       # 工具类
└── font_manager.dart          # 字体管理器

example/
└── lib/
    ├── main.dart              # 示例应用主文件
    └── font_config.dart       # 字体配置
```

#### 📝 文档

- [README.md](README.md) - 项目说明
- [lib/README.md](lib/README.md) - 详细 API 文档
- [MIGRATION.md](MIGRATION.md) - 迁移说明
- [example/README.md](example/README.md) - 示例应用说明

#### 🔗 外部依赖

- `flutter_ttf_parser`: TTF 字体解析库
  - 仓库: https://gitea.cquni.com/yangjie/flutter_ttf_parser.git
  - 版本: 0.0.1

#### ⚙️ 系统要求

- Flutter SDK: >=3.3.0
- Dart SDK: ^3.9.2

---

**发布日期**: 2025-10-26
