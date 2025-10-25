import 'dart:ui';
import 'package:flutter/rendering.dart';
import 'noaa_text_style.dart';
import 'noaa_text_utils.dart';
import 'pm/pm_font.dart';

/// 自定义绘制器，用于绘制基于路径的文本
/// 
/// 核心功能：
/// - 生成文本路径
/// - 应用斜体变换
/// - 应用加粗效果
/// - 控制抗锯齿
/// - 支持多行文本
class NoaaTextPainter extends CustomPainter {
  /// 要绘制的文本（可以是单行或多行）
  final List<String> lines;

  /// TTF 字体对象
  final PMFont font;

  /// 文本样式
  final NoaaTextStyle style;

  /// 缓存的文本路径（每行一个）
  final Map<int, Path> _cachedPaths = {};

  /// 缓存的最终路径（应用斜体变换后，每行一个）
  final Map<int, Path> _cachedFinalPaths = {};

  NoaaTextPainter({
    required this.lines,
    required this.font,
    required this.style,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fontSize = style.effectiveFontSize;
    final lineHeight = fontSize * style.effectiveHeight;
    final color = style.effectiveColor;
    final disableAntiAlias = style.effectiveDisableAntiAlias;

    // 遍历每一行进行绘制
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.isEmpty) continue;

      canvas.save();

      // 调整位置：
      // Y 偏移 = 初始偏移(fontSize * 1.5) + 行索引 * 行高
      final yOffset = fontSize * 1.5 + (i * lineHeight);
      canvas.translate(0, yOffset);

      // 生成或获取缓存的文本路径
      _cachedPaths[i] ??= NoaaTextUtils.generatePathForText(line, font, style);

      // 应用斜体变换
      Path finalPath = _cachedPaths[i]!;
      if (style.isItalic) {
        _cachedFinalPaths[i] ??= NoaaTextUtils.applyItalicTransform(
          _cachedPaths[i]!,
          style.effectiveItalicSkewFactor,
        );
        finalPath = _cachedFinalPaths[i]!;
      }

      // 绘制路径
      if (style.isBold) {
        // 合成加粗：使用描边 + 填充的方式
        NoaaTextUtils.drawBoldPath(
          canvas,
          finalPath,
          color,
          fontSize,
          style.effectiveBoldStrokeWidthFactor,
          disableAntiAlias,
        );
      } else {
        // 普通渲染
        NoaaTextUtils.drawNormalPath(
          canvas,
          finalPath,
          color,
          disableAntiAlias,
        );
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant NoaaTextPainter oldDelegate) {
    // 比较行列表是否相同
    if (oldDelegate.lines.length != lines.length) return true;
    for (int i = 0; i < lines.length; i++) {
      if (oldDelegate.lines[i] != lines[i]) return true;
    }
    return oldDelegate.font != font || oldDelegate.style != style;
  }

  /// 清除缓存的路径
  void clearCache() {
    _cachedPaths.clear();
    _cachedFinalPaths.clear();
  }
}

