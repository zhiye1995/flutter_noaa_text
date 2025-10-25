import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kDebugMode, ByteData;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_noaa_text/flutter_noaa_text.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoaaText 示例',
      theme: ThemeData(primarySwatch: Colors.blue, useMaterial3: true),
      home: const NoaaTextDemo(),
    );
  }
}

class NoaaTextDemo extends StatefulWidget {
  const NoaaTextDemo({super.key});

  @override
  State<NoaaTextDemo> createState() => _NoaaTextDemoState();
}

class _NoaaTextDemoState extends State<NoaaTextDemo> {
  PMFont? myFont;
  bool isLoading = true;
  String inputText = "你好世界";
  double fontSize = 48.0;
  bool isBold = false;
  bool isItalic = false;

  final TextEditingController _textController = TextEditingController(text: "你好世界");
  
  // GlobalKeys for screenshot
  final GlobalKey _flutterTextKey = GlobalKey();
  final GlobalKey _noaaTextKey = GlobalKey();
  final GlobalKey _noaaTextWrapKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadFont();
  }

  /// 加载字体
  Future<void> _loadFont() async {
    try {
      // 加载字体文件
      ByteData data = await rootBundle.load('assets/fzwb.ttf');
      print('字体文件大小: ${data.lengthInBytes} 字节');
      final reader = PMFontReader();
      final font = reader.parseTTFAsset(data);

      setState(() {
        myFont = font;
        isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print('加载字体失败: $e');
      }
      setState(() {
        isLoading = false;
      });
    }
  }

  /// 请求存储权限
  Future<bool> _requestPermission() async {
    if (Theme.of(context).platform == TargetPlatform.android) {
      final status = await Permission.photos.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        return false;
      }
    } else if (Theme.of(context).platform == TargetPlatform.iOS) {
      final status = await Permission.photos.request();
      if (status.isDenied || status.isPermanentlyDenied) {
        return false;
      }
    }
    return true;
  }

  /// 截图并保存到相册
  Future<void> _captureAndSave(GlobalKey key, String name) async {
    try {
      // 检查权限
      final hasPermission = await _requestPermission();
      if (!hasPermission) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('需要存储权限才能保存图片')),
          );
        }
        return;
      }

      // 显示加载提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('正在生成图片...')),
        );
      }

      // 获取 RenderRepaintBoundary
      RenderRepaintBoundary boundary =
          key.currentContext!.findRenderObject() as RenderRepaintBoundary;

      // 转换为图片
      ui.Image image = await boundary.toImage(pixelRatio: 1.0);
      ByteData? byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // 保存到相册
      final tempPath = '${DateTime.now().millisecondsSinceEpoch}_$name.png';
      await Gal.putImageBytes(pngBytes, name: tempPath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('图片已保存到相册: $name')),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        print('保存图片失败: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('保存失败: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("NoaaText 演示"), backgroundColor: Theme.of(context).colorScheme.inversePrimary),
      body: isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [CircularProgressIndicator(), SizedBox(height: 16), Text("加载字体中...")],
              ),
            )
          : myFont == null
          ? const Center(child: Text("字体加载失败，请检查 assets 文件夹"))
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 输入框
                    TextField(
                      controller: _textController,
                      decoration: const InputDecoration(labelText: "输入文本", border: OutlineInputBorder(), hintText: "输入要显示的文字"),
                      onChanged: (value) {
                        setState(() {
                          inputText = value;
                        });
                      },
                    ),
                    const SizedBox(height: 24),

                    // 字体大小调整
                    Row(
                      children: [
                        const Text("字体大小:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Slider(
                            value: fontSize,
                            min: 12.0,
                            max: 120.0,
                            divisions: 108,
                            label: fontSize.toInt().toString(),
                            onChanged: (value) {
                              setState(() {
                                fontSize = value;
                              });
                            },
                          ),
                        ),
                        SizedBox(
                          width: 60,
                          child: Text('${fontSize.toInt()}px', style: const TextStyle(fontSize: 14), textAlign: TextAlign.right),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // 加粗和斜体开关
                    Row(
                      children: [
                        const Text("文字样式:", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Row(
                            children: [
                              Checkbox(
                                value: isBold,
                                onChanged: (value) {
                                  setState(() {
                                    isBold = value ?? false;
                                  });
                                },
                              ),
                              const Text("加粗 (Bold)"),
                              const SizedBox(width: 24),
                              Checkbox(
                                value: isItalic,
                                onChanged: (value) {
                                  setState(() {
                                    isItalic = value ?? false;
                                  });
                                },
                              ),
                              const Text("斜体 (Italic)"),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),

                    // 对比标题
                    const Text(
                      "对比展示",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blue),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),

                    // 1. Flutter 原生 Text 绘制（与 NoaaText 使用相同字体，确保公平对比）
                    _buildComparisonSection(
                      title: "1️⃣ Flutter 原生 Text",
                      color: Colors.green.shade50,
                      globalKey: _flutterTextKey,
                      onExport: () => _captureAndSave(_flutterTextKey, 'flutter_text'),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inputText,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontFamily: 'fzwb',
                                color: Colors.black,
                                height: 1.0,
                                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                                fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 2. NoaaText 绘制
                    _buildComparisonSection(
                      title: "2️⃣ NoaaText - 路径绘制（无抗锯齿）",
                      color: Colors.blue.shade50,
                      globalKey: _noaaTextKey,
                      onExport: () => _captureAndSave(_noaaTextKey, 'noaa_text'),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NoaaText(
                              inputText,
                              font: myFont!,
                              style: NoaaTextStyle(
                                fontSize: fontSize,
                                color: Colors.black,
                                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                                fontStyle: isItalic ? FontStyle.italic : FontStyle.normal,
                                disableAntiAlias: true,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // 3. NoaaText 自动换行演示
                    _buildComparisonSection(
                      title: "3️⃣ NoaaText - 自动换行（固定宽度容器）",
                      color: Colors.orange.shade50,
                      globalKey: _noaaTextWrapKey,
                      onExport: () => _captureAndSave(_noaaTextWrapKey, 'noaa_text_wrap'),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        width: 300, // 固定宽度，触发自动换行
                        alignment: Alignment.centerLeft,
                        child: NoaaText(
                          "这是一段很长的中英文混合文本 This is a long mixed Chinese and English text 用于演示自动换行功能",
                          font: myFont!,
                          softWrap: true, // 启用自动换行（默认就是 true）
                          maxLines: null, // 不限制行数
                          style: NoaaTextStyle(
                            fontSize: fontSize * 0.5, // 使用较小字号
                            color: Colors.black87,
                            disableAntiAlias: true,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // 对比说明
                    _buildInfoCard(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildComparisonSection({
    required String title,
    required Color color,
    required Widget child,
    GlobalKey? globalKey,
    VoidCallback? onExport,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (onExport != null)
              ElevatedButton.icon(
                onPressed: onExport,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('导出'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        RepaintBoundary(
          key: globalKey,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300, width: 2),
              borderRadius: BorderRadius.circular(8),
              color: color,
            ),
            child: child,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                const Text("NoaaText 特点", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 24),
            _buildInfoRow(
              icon: Icons.timeline,
              title: "路径绘制",
              description: "解析 TTF 字体文件，通过 unitsPerEm 精确计算缩放，使用 Canvas 绘制矢量路径",
              color: Colors.blue,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(icon: Icons.block, title: "无抗锯齿", description: "禁用抗锯齿渲染，获得清晰锐利的边缘，适用于像素级精确显示", color: Colors.red),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.format_bold,
              title: "合成加粗",
              description: "使用描边(stroke)技术：先绘制约3%字号宽度的描边，再填充中心，模拟加粗效果",
              color: Colors.deepOrange,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.format_italic,
              title: "合成斜体",
              description: "使用剪切变换(Skew Transform)：Matrix4水平剪切系数-0.2，使文字向右倾斜约12度",
              color: Colors.teal,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.wrap_text,
              title: "自动换行",
              description: "支持根据容器宽度自动换行，英文字符宽度为中文的一半，混合文本显示更加合理",
              color: Colors.orange,
            ),
            const SizedBox(height: 12),
            _buildInfoRow(
              icon: Icons.star_outline,
              title: "使用方式",
              description: "只需传入预加载的 PMFont 对象和样式，无需额外的 Bold/Italic 字体文件",
              color: Colors.purple,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow({required IconData icon, required String title, required String description, required Color color}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontWeight: FontWeight.bold, color: color),
              ),
              const SizedBox(height: 4),
              Text(description, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }
}
