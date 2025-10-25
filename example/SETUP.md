# 设置示例应用

## 在运行示例之前，请完成以下步骤：

### 1. 创建 assets 文件夹

在 `example/` 目录下创建 `assets/` 文件夹：

```bash
mkdir assets
```

### 2. 添加 TTF 字体文件

将一个中文 TTF 字体文件复制到 `example/assets/` 文件夹，并命名为 `微软雅黑.ttf`。

你可以使用任何中文 TTF 字体文件，例如：
- 微软雅黑.ttf
- SimHei.ttf（黑体）
- SimSun.ttf（宋体）
- 等等

**重要**：字体文件必须是 TTF 格式（不支持 OTF）。

### 3. 如果使用不同的字体文件名

如果你的字体文件名不是 `微软雅黑.ttf`，需要修改 `lib/main.dart` 第 53 行：

```dart
// 将这一行：
final data = await rootBundle.load('assets/微软雅黑.ttf');

// 改为你的字体文件名：
final data = await rootBundle.load('assets/你的字体文件名.ttf');
```

同时修改第 217 行（如果需要对比原生 Text）：

```dart
// 将这一行：
fontFamily: '微软雅黑',

// 改为你的字体家族名
fontFamily: '你的字体家族名',
```

### 4. 运行示例

```bash
flutter run
```

或者在 Windows 上运行：

```bash
flutter run -d windows
```

## 故障排除

### 问题：字体加载失败

**解决方案**：
1. 确认 `example/assets/` 文件夹存在
2. 确认字体文件在该文件夹中
3. 确认字体文件是 TTF 格式
4. 确认 `pubspec.yaml` 中已配置 assets

### 问题：找不到字体文件

**解决方案**：
检查 `example/pubspec.yaml` 中的 assets 配置：

```yaml
flutter:
  assets:
    - assets/
```

### 问题：文本显示为方块或空白

**解决方案**：
1. 确认字体文件支持中文字符
2. 尝试使用不同的字体文件
3. 检查字体文件是否损坏

## 示例字体来源

你可以从以下位置获取中文 TTF 字体：

1. **系统字体**（Windows）：
   - `C:\Windows\Fonts\`
   - 查找 `msyh.ttc`（微软雅黑）或其他中文字体
   - 注意：需要转换为 TTF 格式（如果是 TTC）

2. **免费字体**：
   - 思源黑体（Source Han Sans）
   - 思源宋体（Source Han Serif）
   - 文泉驿微米黑

3. **商用字体**：
   - 确保有使用授权

## 目录结构

运行前确保目录结构如下：

```
example/
├── assets/
│   └── 微软雅黑.ttf    ← 你的字体文件
├── lib/
│   └── main.dart
├── pubspec.yaml
└── SETUP.md
```

