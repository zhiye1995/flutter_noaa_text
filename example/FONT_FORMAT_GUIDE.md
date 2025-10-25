# 字体格式指南

## 支持的字体格式

本插件目前**仅支持标准的 TTF (TrueType Font) 格式**，不支持 TTC (TrueType Collection) 格式。

## 如何识别字体格式

- **TTF 文件**：单一字体文件，通常文件扩展名为 `.ttf`
- **TTC 文件**：字体集合文件，包含多个字体变体（如常规、粗体、斜体等），扩展名为 `.ttc`

## 微软雅黑字体问题

Windows 系统自带的微软雅黑字体通常是 **TTC 格式**，位于：
```
C:\Windows\Fonts\msyh.ttc (微软雅黑)
C:\Windows\Fonts\msyhbd.ttc (微软雅黑粗体)
```

这些文件**无法直接使用**，需要转换为 TTF 格式。

## 解决方案

### 方案 1：使用字体转换工具

#### 方法 A：使用 FontForge（推荐）

1. 下载安装 [FontForge](https://fontforge.org/)
2. 打开 FontForge，File -> Open -> 选择 `msyh.ttc`
3. 选择要导出的字体变体
4. File -> Generate Fonts -> 选择 TrueType 格式
5. 保存为 `microsoft_yahei.ttf`

#### 方法 B：使用在线工具

访问 [CloudConvert](https://cloudconvert.com/ttc-to-ttf) 或类似的在线转换工具：
1. 上传 TTC 文件
2. 选择输出格式为 TTF
3. 下载转换后的 TTF 文件

### 方案 2：使用其他黑体字体替代

如果转换困难，可以使用以下替代字体：

#### 思源黑体（推荐）
- 开源免费
- 质量优秀
- 支持多种字重
- 下载地址：https://github.com/adobe-fonts/source-han-sans/releases

#### 站酷黑体
- 开源免费
- 现代简约风格
- 下载地址：https://www.zcool.com.cn/special/zcoolfonts/

## 验证字体文件

转换完成后，可以通过以下方式验证：

### 1. 查看文件信息
在 Windows 资源管理器中右键点击字体文件，查看属性：
- TTC 文件通常较大（20MB+），包含多个字体
- TTF 文件相对较小，单一字体

### 2. 使用插件测试
运行示例应用，尝试加载字体：
- 如果是 TTC 格式，会提示：`不支持 TTC (TrueType Collection) 格式`
- 如果是无效的 TTF，会提示：`字体文件缺少必要的表`
- 加载成功会显示字体名称和缓存状态

## 调试日志

在 Debug 模式下，插件会输出详细的解析日志：

```
[PMFontReader] 字体版本: 0x10000, 表数量: 15
[PMFontReader] 必要的表验证通过
[PMFontReader] head 表解析成功: unitsPerEm=2048
[PMFontReader] maxp 表解析成功: 65535 个字形
[PMFontReader] cmap 表解析成功: 29063 个字符映射
[PMFontReader] 字形创建成功: 65536 个字形
[PMFontReader] 字体解析成功：65535 个字形，29063 个字符映射
```

## 常见错误及解决

### 错误 1：不支持 TTC 格式
```
不支持 TTC (TrueType Collection) 格式，请使用单一的 TTF 文件
```
**解决方法**：使用上述工具将 TTC 转换为 TTF

### 错误 2：字体文件缺少必要的表
```
字体文件缺少必要的表: head, cmap
```
**解决方法**：字体文件损坏或格式不正确，尝试重新下载或转换

### 错误 3：unitsPerEm 值无效
```
unitsPerEm 值无效: 0
```
**解决方法**：head 表数据损坏，字体文件可能不完整

## 推荐字体源

### 开源中文字体

1. **思源黑体** (Source Han Sans)
   - 质量：⭐⭐⭐⭐⭐
   - 来源：Adobe & Google
   - 格式：TTF/OTF

2. **思源宋体** (Source Han Serif)
   - 质量：⭐⭐⭐⭐⭐
   - 来源：Adobe & Google
   - 格式：TTF/OTF

3. **文泉驿微米黑**
   - 质量：⭐⭐⭐⭐
   - 完全开源
   - 格式：TTF

4. **站酷系列字体**
   - 多种风格可选
   - 免费商用
   - 格式：TTF

### 字体下载网站

- Google Fonts：https://fonts.google.com/
- GitHub Fonts：搜索 "chinese fonts"
- 站酷字体：https://www.zcool.com.cn/special/zcoolfonts/

## 注意事项

1. **版权问题**：确保你有权使用字体，特别是商业用途
2. **文件大小**：中文字体通常较大（5-20MB），注意应用体积
3. **字符覆盖**：确认字体包含你需要的所有字符
4. **性能考虑**：首次加载字体需要解析时间，建议使用字体缓存管理器

## 技术细节

### TTF vs TTC

| 特性 | TTF | TTC |
|------|-----|-----|
| 包含字体数 | 单一字体 | 多个字体 |
| 文件大小 | 较小 | 较大 |
| 复杂度 | 简单 | 复杂 |
| 本插件支持 | ✅ 是 | ❌ 否 |

### 必要的 TTF 表

本插件需要以下表才能正确解析字体：

- `head`：字体头部信息（unitsPerEm 等）
- `maxp`：最大轮廓信息（字形数量）
- `cmap`：字符到字形映射
- `glyf`：字形轮廓数据
- `loca`：字形位置索引
- `hhea`：水平头部（可选，用于高级排版）
- `hmtx`：水平度量（可选，用于高级排版）

## 获取帮助

如果遇到字体加载问题：

1. 查看 Debug 日志输出
2. 验证字体文件格式
3. 尝试使用推荐的开源字体
4. 在 GitHub 上提交 Issue 并附带日志信息

