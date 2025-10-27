import 'dart:io' show Platform;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_noaa_text/flutter_noaa_text.dart';
import 'package:gal/gal.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:window_manager/window_manager.dart';
import 'font_config.dart';
import 'font_comparison_page.dart';

void main() async {
  // 确保 Flutter 绑定初始化
  WidgetsFlutterBinding.ensureInitialized();

  // Windows 平台窗口配置
  if (Platform.isWindows) {
    await windowManager.ensureInitialized();

    // 窗口选项配置
    const WindowOptions windowOptions = WindowOptions(
      size: Size(1200, 900),
      // 窗口大小
      center: true,
      // 居中显示
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      // 显示在任务栏
      titleBarStyle: TitleBarStyle.normal,
      // 标准标题栏
      title: 'NoaaText 演示 - 字体渲染示例', // 窗口标题
    );

    // 等待窗口准备就绪
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show(); // 显示窗口
      await windowManager.focus(); // 获取焦点
      await windowManager.setMinimumSize(const Size(800, 600)); // 最小尺寸
      await windowManager.setMaximumSize(const Size(1920, 1080)); // 最大尺寸

      if (kDebugMode) {
        print('[WindowManager] Windows 窗口配置完成');
      }
    });
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NoaaText 示例',
      debugShowCheckedModeBanner: false,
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
  TtfFont? myFont;
  TtfFont? fallbackFont; // 备用字体（思源黑体）
  bool isLoading = true;
  String inputText = "你好世界发火昆焜怎么读uuuYUUAGFASGSDFASFASFASFASFSAFASFASFASGDSHGFJYHGKUYK";

  double fontSize = 48.0;
  bool isBold = false;
  bool isItalic = false;

  // 字体选择
  String selectedFontName = '思源黑体';
  String? currentFontFamily;

  late final TextEditingController _textController = TextEditingController(text: inputText);

  /// 检查字体是否已缓存
  bool _isFontCached(String fontName) {
    final fontFamily = FontConfig.getFontFamily(fontName);
    if (fontFamily == null) return false;

    final assetPath = 'assets/fonts/$fontFamily';
    final fontManager = NoaaFontManager();
    return fontManager.isCached(assetPath);
  }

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
  Future<void> _loadFont([String? fontName]) async {
    setState(() {
      isLoading = true;
    });

    try {
      // 获取字体文件名
      final chineseName = fontName ?? selectedFontName;
      final fontFamily = FontConfig.getFontFamily(chineseName);

      if (fontFamily == null) {
        throw Exception('未找到字体: $chineseName');
      }

      // 使用字体管理器加载字体（自动缓存）
      final assetPath = 'assets/fonts/$fontFamily';
      final fontManager = NoaaFontManager();
      final isCached = fontManager.isCached(assetPath);
      final font = await fontManager.loadFont(assetPath);

      // 加载思源黑体作为备用字体（如果主字体不是思源黑体）
      TtfFont? backup;
      if (chineseName != '思源黑体') {
        final sourceHanFamily = FontConfig.getFontFamily('思源黑体');
        if (sourceHanFamily != null) {
          final backupPath = 'assets/fonts/$sourceHanFamily';
          try {
            backup = await fontManager.loadFont(backupPath);
            if (kDebugMode) {
              print('备用字体: $sourceHanFamily [已加载]');
            }
          } catch (e) {
            if (kDebugMode) {
              print('加载备用字体失败: $e');
            }
          }
        }
      }

      if (kDebugMode) {
        print('字体: $fontFamily ${isCached ? "[缓存]" : "[新加载]"}, 总缓存: ${fontManager.cacheSize}');
      }

      setState(() {
        myFont = font;
        fallbackFont = backup;
        currentFontFamily = fontFamily;
        selectedFontName = chineseName;
        isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        print('加载字体失败: $e');
      }

      // 加载失败时，不更新 myFont，保持之前的字体或 null
      setState(() {
        isLoading = false;
        // 如果加载失败且之前没有字体，保持选择为上一个可用的字体
        if (myFont == null) {
          selectedFontName = fontName ?? selectedFontName;
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('加载字体失败: $e\n请尝试其他字体'), duration: const Duration(seconds: 3)));
      }
    }
  }

  /// 切换字体
  void _changeFont(String fontName) {
    if (fontName != selectedFontName) {
      _loadFont(fontName);
    }
  }

  /// 检查字符支持情况并生成警告信息
  /// 返回 Map: 
  /// - 'mainUnsupported': 主字体不支持的字符列表
  /// - 'fallbackUnsupported': 备用字体也不支持的字符列表
  /// - 'mainFontName': 主字体名称
  Map<String, dynamic> _checkCharacterSupport(String text) {
    final result = <String, dynamic>{
      'mainUnsupported': <String>[],
      'fallbackUnsupported': <String>[],
      'mainFontName': selectedFontName,
    };

    if (myFont == null) return result;

    // 检查主字体支持情况
    final mainUnsupported = <String>[];
    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '\n' || char == ' ') continue; // 跳过空白字符
      
      if (!myFont!.isCharacterSupported(char)) {
        if (!mainUnsupported.contains(char)) {
          mainUnsupported.add(char);
        }
      }
    }

    result['mainUnsupported'] = mainUnsupported;

    // 检查备用字体能否覆盖主字体不支持的字符
    if (fallbackFont != null && mainUnsupported.isNotEmpty) {
      final stillUnsupported = <String>[];
      for (final char in mainUnsupported) {
        if (!fallbackFont!.isCharacterSupported(char)) {
          stillUnsupported.add(char);
        }
      }
      result['fallbackUnsupported'] = stillUnsupported;
    } else {
      result['fallbackUnsupported'] = mainUnsupported;
    }

    return result;
  }

  /// 构建字符支持警告组件
  Widget _buildCharacterSupportWarning(String text) {
    final supportInfo = _checkCharacterSupport(text);
    final mainUnsupported = supportInfo['mainUnsupported'] as List<String>;
    final fallbackUnsupported = supportInfo['fallbackUnsupported'] as List<String>;
    final mainFontName = supportInfo['mainFontName'] as String;

    // 如果所有字符都支持，不显示警告
    if (mainUnsupported.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        border: Border.all(color: Colors.red.shade300, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 8),
              Text(
                '字符支持警告',
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '主字体「$mainFontName」不支持以下字符：${mainUnsupported.join(', ')}',
            style: TextStyle(
              color: Colors.red.shade900,
              fontSize: 12,
            ),
          ),
          if (fallbackFont != null && fallbackUnsupported.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '备用字体「思源黑体」可以显示这些字符 ✓',
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (fallbackUnsupported.isNotEmpty && fallbackFont != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '备用字体「思源黑体」也不支持：${fallbackUnsupported.join(', ')}',
                style: TextStyle(
                  color: Colors.orange.shade900,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          if (fallbackFont == null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '未加载备用字体，这些字符将显示为空白',
                style: TextStyle(
                  color: Colors.orange.shade900,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// 构建缓存统计信息小部件
  Widget _buildCacheStats() {
    final fontManager = NoaaFontManager();
    final stats = fontManager.getCacheStats();
    final cacheSize = stats['cacheSize'] as int;
    final maxCacheSize = stats['maxCacheSize'] as int;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cacheSize > 0 ? Colors.blue.shade50 : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cacheSize > 0 ? Colors.blue.shade200 : Colors.grey.shade300),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.memory, size: 14, color: cacheSize > 0 ? Colors.blue.shade700 : Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(
            '缓存: $cacheSize/$maxCacheSize',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: cacheSize > 0 ? Colors.blue.shade700 : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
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
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('需要存储权限才能保存图片')));
        }
        return;
      }

      // 显示加载提示
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('正在生成图片...')));
      }

      // 获取 RenderRepaintBoundary
      RenderRepaintBoundary boundary = key.currentContext!.findRenderObject() as RenderRepaintBoundary;

      // 转换为图片
      ui.Image image = await boundary.toImage(pixelRatio: 1.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      // 保存到相册
      final tempPath = '${DateTime.now().millisecondsSinceEpoch}_$name.png';
      await Gal.putImageBytes(pngBytes, name: tempPath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('图片已保存到相册: $name')));
      }
    } catch (e) {
      if (kDebugMode) {
        print('保存图片失败: $e');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('保存失败: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("NoaaText 演示"),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.compare),
            tooltip: '字体字符支持度比对',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const FontComparisonPage()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.info),
            tooltip: '查看字体详细信息',
            onPressed: () {
              if (myFont != null) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => FontDetailPage(font: myFont!, fontName: selectedFontName),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('请先加载字体')));
              }
            },
          ),
        ],
      ),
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
                    // 字体选择
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.font_download, color: Colors.blue),
                              const SizedBox(width: 16),
                              const Text('选择字体:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              const Spacer(),
                              // 缓存统计信息
                              _buildCacheStats(),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const SizedBox(width: 40),
                              Expanded(
                                child: DropdownButton<String>(
                                  value: selectedFontName,
                                  isExpanded: true,
                                  underline: Container(),
                                  items: FontConfig.chineseNames.map((String fontName) {
                                    final description = FontConfig.getDescription(fontName);
                                    final isCached = _isFontCached(fontName);
                                    return DropdownMenuItem<String>(
                                      value: fontName,
                                      child: Row(
                                        children: [
                                          // 加载状态指示器
                                          Icon(
                                            isCached ? Icons.check_circle : Icons.circle_outlined,
                                            size: 16,
                                            color: isCached ? Colors.green : Colors.grey.shade400,
                                          ),
                                          const SizedBox(width: 8),
                                          // 字体名称和描述
                                          Expanded(
                                            child: Text(
                                              '$fontName - $description',
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: isCached ? Colors.black : Colors.grey.shade600,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          // 缓存状态标签
                                          if (isCached)
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.green.shade50,
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: Colors.green.shade200),
                                              ),
                                              child: Text(
                                                '已加载',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.green.shade700,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            )
                                          else
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade100,
                                                borderRadius: BorderRadius.circular(4),
                                                border: Border.all(color: Colors.grey.shade300),
                                              ),
                                              child: Text('未加载', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                                            ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                  onChanged: (String? newValue) {
                                    if (newValue != null) {
                                      _changeFont(newValue);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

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
                              softWrap: true,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontFamily: currentFontFamily ?? 'fzwb',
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
                                fontFamilyFallback: fallbackFont != null ? [fallbackFont!] : null,
                              ),
                            ),
                            _buildCharacterSupportWarning(inputText),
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NoaaText(
                              "这是一段很长的中英文混合文本 This is a long mixed Chinese and English text 用于演示自动换行功能",
                              font: myFont!,
                              softWrap: true, // 启用自动换行（默认就是 true）
                              maxLines: null, // 不限制行数
                              style: NoaaTextStyle(
                                fontSize: fontSize * 0.5, // 使用较小字号
                                color: Colors.black87,
                                disableAntiAlias: true,
                                fontFamilyFallback: fallbackFont != null ? [fallbackFont!] : null,
                              ),
                            ),
                            _buildCharacterSupportWarning("这是一段很长的中英文混合文本 This is a long mixed Chinese and English text 用于演示自动换行功能"),
                          ],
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
              child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            if (onExport != null)
              ElevatedButton.icon(
                onPressed: onExport,
                icon: const Icon(Icons.download, size: 18),
                label: const Text('导出'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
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
              description: "只需传入预加载的 TtfFont 对象和样式，无需额外的 Bold/Italic 字体文件",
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

/// 字体详细信息页面
class FontDetailPage extends StatelessWidget {
  final TtfFont font;
  final String fontName;

  const FontDetailPage({super.key, required this.font, required this.fontName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('字体详情 - $fontName'), backgroundColor: Theme.of(context).colorScheme.inversePrimary),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection(context, '基本信息', Icons.info_outline, [
            _buildInfoRow('字体名称', font.name.fontName ?? '未知'),
            _buildInfoRow('字体家族', font.name.fontFamily ?? '未知'),
            _buildInfoRow('子家族', font.name.subFamily ?? '未知'),
            _buildInfoRow('子家族 ID', font.name.subFamilyID ?? '未知'),
            _buildInfoRow('PostScript 名称', font.name.fontNamePostScript ?? '未知'),
            _buildInfoRow('版本', font.name.nameTableVersion ?? '未知'),
            _buildInfoRow('版权信息', font.name.copyright ?? '未知'),
            _buildInfoRow('商标声明', font.name.trademarkNotice ?? '未知'),
            _buildInfoRow('制造商', font.name.manufacturer ?? '未知'),
          ]),
          const SizedBox(height: 16),
          _buildSection(context, '技术参数', Icons.settings, [
            _buildInfoRow('字形数量', '${font.numGlyphs}'),
            _buildInfoRow('EM 单位', '${font.unitsPerEm}'),
            _buildInfoRow('上升高度 (ascent)', '${font.hhea.ascent}'),
            _buildInfoRow('下降高度 (descent)', '${font.hhea.descent}'),
            _buildInfoRow('行间距 (lineGap)', '${font.hhea.lineGap}'),
            _buildInfoRow('最大前进宽度', '${font.hhea.advanceWidthMax}'),
            _buildInfoRow('字形版本', font.head.version.toStringAsFixed(2)),
            _buildInfoRow('字体修订版', font.head.fontRevision.toStringAsFixed(2)),
            _buildInfoRow('最小可读像素大小', '${font.head.lowestRecPPEM}'),
            _buildInfoRow('索引到位置格式', '${font.head.indexToLocFormat}'),
          ]),
          const SizedBox(height: 16),
          _buildSection(context, '字形边界', Icons.crop_free, [
            _buildInfoRow('X 最小值', '${font.head.xMin}'),
            _buildInfoRow('Y 最小值', '${font.head.yMin}'),
            _buildInfoRow('X 最大值', '${font.head.xMax}'),
            _buildInfoRow('Y 最大值', '${font.head.yMax}'),
            _buildInfoRow('宽度', '${font.head.xMax - font.head.xMin}'),
            _buildInfoRow('高度', '${font.head.yMax - font.head.yMin}'),
          ]),
          const SizedBox(height: 16),
          _buildSection(context, '字符映射 (CMAP)', Icons.text_fields, [
            _buildInfoRow('映射字符数', '${font.cmap.charToGlyphIndexMap.length}'),
            _buildInfoRow('语言 ID', font.cmap.languageID?.toString() ?? '未设置'),
          ]),
          const SizedBox(height: 16),
          _buildCharacterSamples(context),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, IconData icon, List<Widget> children) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 160,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.black87),
            ),
          ),
          Expanded(
            child: SelectableText(value, style: const TextStyle(color: Colors.black54)),
          ),
        ],
      ),
    );
  }

  Widget _buildCharacterSamples(BuildContext context) {
    // 获取一些示例字符的信息
    final sampleChars = ['A', 'B', 'C', 'a', 'b', 'c', '中', '文', '字', '体', '你', '好', '0', '1', '2', '!', '?', '.'];
    final samples = <Map<String, dynamic>>[];

    for (final char in sampleChars) {
      try {
        final glyphInfo = font.getGlyphInfo(char);
        if (glyphInfo != null) {
          samples.add({
            'char': char,
            'unicode': char.codeUnitAt(0),
            'glyphIndex': glyphInfo.index,
            'contours': glyphInfo.numberOfContours,
            'xMin': glyphInfo.xMin,
            'yMin': glyphInfo.yMin,
            'xMax': glyphInfo.xMax,
            'yMax': glyphInfo.yMax,
          });
        }
      } catch (e) {
        // 忽略无法获取的字符
        if (kDebugMode) {
          print('无法获取字符 "$char" 的信息: $e');
        }
      }
    }

    if (samples.isEmpty) {
      return Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.warning, color: Colors.orange[700]),
              const SizedBox(width: 8),
              const Text('无可用的字形示例'),
            ],
          ),
        ),
      );
    }

    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.font_download, color: Theme.of(context).primaryColor),
                const SizedBox(width: 8),
                Text(
                  '字形示例 (${samples.length} 个)',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 24),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                headingRowColor: WidgetStateProperty.all(Colors.grey[100]),
                columns: const [
                  DataColumn(
                    label: Text('字符', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('Unicode', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('索引', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('轮廓数', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('X 范围', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  DataColumn(
                    label: Text('Y 范围', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
                rows: samples.map((sample) {
                  return DataRow(
                    cells: [
                      DataCell(Text(sample['char'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                      DataCell(Text('U+${sample['unicode'].toRadixString(16).toUpperCase().padLeft(4, '0')}')),
                      DataCell(Text('${sample['glyphIndex']}')),
                      DataCell(Text('${sample['contours']}')),
                      DataCell(Text('${sample['xMin']} ~ ${sample['xMax']}')),
                      DataCell(Text('${sample['yMin']} ~ ${sample['yMax']}')),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
