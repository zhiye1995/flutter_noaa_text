/// Flutter NoaaText - 基于路径绘制的无抗锯齿文本渲染库
/// 
/// 主要功能：
/// - 路径绘制：解析 TTF 字体文件，通过矢量路径绘制文本
/// - 无抗锯齿：禁用抗锯齿渲染，获得清晰锐利的边缘
/// - 合成加粗：使用描边+填充技术模拟加粗效果
/// - 合成斜体：使用 Matrix4 剪切变换实现斜体效果
library;

// 导出核心类
export 'noaa_text.dart';
export 'noaa_text_style.dart';
export 'noaa_text_painter.dart';
export 'noaa_text_utils.dart';
export 'package:flutter_ttf_parser/flutter_ttf_parser.dart' show TtfFont, TtfParser, TtfTransform;
export 'font_manager.dart' show NoaaFontManager;



