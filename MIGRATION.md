# 迁移说明 - 使用外部 flutter_ttf_parser 库

## 📦 更新内容

本项目已将本地的 `ttf_parser` 模块迁移为独立的外部库 `flutter_ttf_parser`。

### Git 仓库地址
```
https://gitea.cquni.com/yangjie/flutter_ttf_parser.git
```

## 🔄 主要变更

### 1. 依赖管理（pubspec.yaml）

**之前：** 使用本地的 `lib/ttf_parser/` 目录
```yaml
# 无需配置，直接使用本地代码
```

**现在：** 从 Git 仓库引入
```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_ttf_parser:
    git:
      url: https://gitea.cquni.com/yangjie/flutter_ttf_parser.git
```

### 2. 导入语句更新

**之前：**
```dart
import 'ttf_parser/ttf_parser.dart';
```

**现在：**
```dart
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';
```

### 3. 受影响的文件

以下文件的导入语句已更新：

- ✅ `lib/flutter_noaa_text.dart` - 导出语句
- ✅ `lib/font_manager.dart` - 导入语句
- ✅ `lib/noaa_text.dart` - 导入语句
- ✅ `lib/noaa_text_painter.dart` - 导入语句
- ✅ `lib/noaa_text_utils.dart` - 导入语句

### 4. 目录结构变化

**已删除：**
```
lib/ttf_parser/
├── parsers/
│   ├── tables/
│   └── ttf_parser.dart
├── stream/
├── utils/
├── ttf_font.dart
└── ttf_parser.dart
```

**现在：** 通过 `flutter_ttf_parser` 包引入，无需本地目录。

## 🚀 如何使用

### 1. 克隆项目后首次使用

```bash
# 获取依赖（会自动从 Git 下载 flutter_ttf_parser）
flutter pub get

# 进入示例目录
cd example
flutter pub get

# 运行示例
flutter run
```

### 2. 更新 flutter_ttf_parser 版本

如果外部库有更新，可以强制更新：

```bash
# 清除缓存
flutter pub cache repair

# 重新获取依赖
flutter pub get
```

或者直接删除 pubspec.lock 后重新获取：

```bash
rm pubspec.lock
flutter pub get
```

### 3. 指定特定版本或分支

如果需要使用特定分支或提交：

```yaml
dependencies:
  flutter_ttf_parser:
    git:
      url: https://gitea.cquni.com/yangjie/flutter_ttf_parser.git
      ref: main  # 或者指定 commit hash
```

## 🔍 验证迁移成功

运行以下命令确认一切正常：

```bash
# 分析代码（应该无错误）
flutter analyze

# 编译示例应用（Windows）
cd example
flutter build windows --debug

# 运行示例应用
flutter run -d windows
```

## 📝 API 保持不变

对外 API 完全兼容，以下类和方法使用方式不变：

- `TtfFont` - TTF 字体对象
- `TtfParser` - TTF 解析器
- `TtfTransform` - 字形变换
- `NoaaFontManager` - 字体管理器

所有使用 `flutter_noaa_text` 的代码无需修改！

## ⚠️ 注意事项

1. **发布限制**
   - 由于使用了 Git 依赖，本包设置了 `publish_to: none`
   - 如果要发布到 pub.dev，需要等待 `flutter_ttf_parser` 先发布到 pub.dev

2. **网络访问**
   - 首次运行 `flutter pub get` 需要访问 Git 仓库
   - 确保能访问 `gitea.cquni.com`

3. **缓存位置**
   - Git 依赖会缓存在 Flutter pub cache 中
   - 位置：`~/.pub-cache/git/` (Linux/Mac) 或 `%APPDATA%\Pub\Cache\git\` (Windows)

## 🎯 迁移优势

1. ✅ **代码复用** - ttf_parser 可以被其他项目使用
2. ✅ **独立维护** - ttf_parser 有独立的版本控制
3. ✅ **清晰职责** - flutter_noaa_text 专注于文本渲染，ttf_parser 专注于字体解析
4. ✅ **更新灵活** - 可以单独更新 ttf_parser 而不影响 flutter_noaa_text

## 🐛 常见问题

### Q: 提示无法连接到 Git 仓库
**A:** 检查网络连接，或配置 Git 代理：
```bash
git config --global http.proxy http://proxy.example.com:8080
```

### Q: 更新后代码有错误
**A:** 清理并重新获取依赖：
```bash
flutter clean
flutter pub get
```

### Q: 想使用本地开发版本的 flutter_ttf_parser
**A:** 使用路径依赖：
```yaml
dependencies:
  flutter_ttf_parser:
    path: ../flutter_ttf_parser  # 本地路径
```

---

**迁移完成时间：** 2025-10-26  
**外部库版本：** 0.0.1

