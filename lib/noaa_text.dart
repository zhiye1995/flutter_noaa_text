import 'package:flutter/widgets.dart';
import 'noaa_text_style.dart';
import 'noaa_text_painter.dart';
import 'noaa_text_utils.dart';
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// NoaaText - 基于路径绘制的无抗锯齿文本 Widget
/// 
/// 使用方法：
/// ```dart
/// // 1. 加载字体
/// final data = await rootBundle.load('assets/font.ttf');
/// final parser = TtfParser();
/// final font = parser.parse(data.buffer.asUint8List());
/// 
/// // 2. 使用 NoaaText
/// NoaaText(
///   '你好世界',
///   font: font,
///   style: NoaaTextStyle(
///     fontSize: 48,
///     color: Colors.black,
///     fontWeight: FontWeight.bold,
///     fontStyle: FontStyle.italic,
///   ),
/// )
/// 
/// // 3. 使用备用字体（当主字体无法显示某些字符时）
/// final fallbackData = await rootBundle.load('assets/fallback_font.ttf');
/// final fallbackFont = parser.parse(fallbackData.buffer.asUint8List());
/// 
/// NoaaText(
///   '你好世界 含生僻字：焜',
///   font: font,
///   style: NoaaTextStyle(
///     fontSize: 48,
///     fontFamilyFallback: [fallbackFont], // 备用字体列表
///   ),
/// )
/// ```
class NoaaText extends StatelessWidget {
  /// 要显示的文本
  final String text;

  /// TTF 字体对象（必需）
  final TtfFont font;

  /// 文本样式
  final NoaaTextStyle? style;

  /// 文本对齐方式（暂未实现）
  final TextAlign? textAlign;

  /// 文本方向（暂未实现）
  final TextDirection? textDirection;

  /// 是否自动换行（默认 true）
  final bool? softWrap;

  /// 最大行数（null 表示无限制）
  final int? maxLines;

  /// 文本溢出处理（暂未实现）
  final TextOverflow? overflow;

  const NoaaText(
    this.text, {
    super.key,
    required this.font,
    this.style,
    this.textAlign,
    this.textDirection,
    this.softWrap,
    this.maxLines,
    this.overflow,
  });

  @override
  Widget build(BuildContext context) {
    // 合并默认样式和用户样式
    final effectiveStyle = NoaaTextStyle.defaultStyle.merge(style);
    final fontSize = effectiveStyle.effectiveFontSize;
    final letterSpacing = effectiveStyle.effectiveLetterSpacing;
    final lineHeight = fontSize * effectiveStyle.effectiveHeight;
    final effectiveSoftWrap = softWrap ?? true;

    // 如果不需要自动换行，使用固定宽度
    if (!effectiveSoftWrap) {
      final estimatedWidth = NoaaTextUtils.calculateTextWidth(text, font, fontSize, letterSpacing);
      final height = lineHeight; // 单行高度就是行高

      return SizedBox(
        width: estimatedWidth,
        height: height,
        child: CustomPaint(
          painter: NoaaTextPainter(
            lines: [text], // 单行
            font: font,
            style: effectiveStyle,
          ),
          size: Size(estimatedWidth, height),
        ),
      );
    }

    // 使用 LayoutBuilder 来获取可用宽度，实现自动换行
    return LayoutBuilder(
      builder: (context, constraints) {
        // 获取可用宽度
        final maxWidth = constraints.maxWidth.isFinite 
            ? constraints.maxWidth 
            : NoaaTextUtils.calculateTextWidth(text, font, fontSize, letterSpacing);

        // 根据可用宽度分割文本为多行
        final lines = NoaaTextUtils.wrapText(
          text,
          font,
          maxWidth,
          fontSize,
          letterSpacing,
          maxLines: maxLines,
        );

        // 计算实际高度：行数 × 行高
        final actualHeight = lines.length * lineHeight;

        // 计算实际宽度（取所有行中最长的）
        double actualWidth = 0.0;
        for (final line in lines) {
          final lineWidth = NoaaTextUtils.calculateTextWidth(line, font, fontSize, letterSpacing);
          if (lineWidth > actualWidth) {
            actualWidth = lineWidth;
          }
        }

        return SizedBox(
          width: actualWidth,
          height: actualHeight,
          child: CustomPaint(
            painter: NoaaTextPainter(
              lines: lines,
              font: font,
              style: effectiveStyle,
            ),
            size: Size(actualWidth, actualHeight),
          ),
        );
      },
    );
  }
}

