# 图片导出功能使用指南

## 功能说明

该应用现在支持将 Flutter 原生 Text 和 NoaaText 的渲染结果导出为图片并保存到相册。

## 主要特性

1. **三个导出区域**：
   - Flutter 原生 Text 绘制
   - NoaaText 路径绘制（无抗锯齿）
   - NoaaText 自动换行演示

2. **高质量截图**：
   - 使用 3.0 像素比率生成高清图片
   - PNG 格式保存，保证图片质量

3. **自动权限管理**：
   - Android：自动请求存储和照片访问权限
   - iOS：自动请求照片库访问权限

## 使用方法

1. 在应用界面上，每个对比区域的标题右侧都有一个"导出"按钮
2. 点击"导出"按钮
3. 首次使用时，系统会请求相册访问权限，请选择"允许"
4. 等待片刻，图片将自动保存到相册
5. 屏幕底部会显示保存成功的提示

## 技术实现

### 依赖包

- **gal**: 用于保存图片到相册（跨平台支持）
- **permission_handler**: 用于请求和管理存储权限

### 核心代码

```dart
// 使用 RepaintBoundary 包裹需要截图的组件
RepaintBoundary(
  key: globalKey,
  child: Container(
    // 你的内容
  ),
)

// 截图并保存
Future<void> _captureAndSave(GlobalKey key, String name) async {
  // 获取 RenderRepaintBoundary
  RenderRepaintBoundary boundary =
      key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  
  // 转换为图片
  ui.Image image = await boundary.toImage(pixelRatio: 3.0);
  ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  Uint8List pngBytes = byteData!.buffer.asUint8List();
  
  // 保存到相册
  await Gal.putImageBytes(pngBytes, name: filename);
}
```

### 权限配置

**Android (AndroidManifest.xml)**:
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
<uses-permission android:name="android.permission.WRITE_EXTERNAL_STORAGE"
    android:maxSdkVersion="32" />
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES" />
```

**iOS (Info.plist)**:
```xml
<key>NSPhotoLibraryAddUsageDescription</key>
<string>需要访问相册以保存图片</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>需要访问相册以保存图片</string>
```

## 注意事项

1. **权限**：首次使用时请确保授予应用相册访问权限
2. **Android 版本**：
   - Android 10+ (API 29+): 使用 Scoped Storage
   - Android 13+ (API 33+): 使用 READ_MEDIA_IMAGES 权限
3. **iOS 版本**：需要 iOS 11.0 或更高版本
4. **存储空间**：确保设备有足够的存储空间

## 故障排除

### 问题：保存失败

**可能原因**：
1. 没有授予相册访问权限
2. 存储空间不足
3. 文件系统错误

**解决方法**：
1. 检查应用权限设置
2. 清理设备存储空间
3. 重启应用重试

### 问题：图片质量不佳

**解决方法**：
- 调整 `pixelRatio` 参数（当前为 3.0）
- 确保原始内容清晰度足够

## 文件命名规则

导出的图片文件名格式：`{timestamp}_{name}.png`

例如：
- `1730000000000_flutter_text.png`
- `1730000000000_noaa_text.png`
- `1730000000000_noaa_text_wrap.png`

## 支持的平台

- ✅ Android (API 21+)
- ✅ iOS (11.0+)
- ✅ macOS (10.14+)
- ✅ Web（部分支持，取决于浏览器）
- ✅ Linux
- ✅ Windows

## 更新日志

### v1.0.0
- 初始版本
- 支持三个区域的图片导出
- 自动权限管理
- 高清图片保存

