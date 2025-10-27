import 'dart:ui';
import 'package:flutter/widgets.dart' show Matrix4;
import 'noaa_text_style.dart';
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// NoaaText 工具类，提供路径生成和变换功能
class NoaaTextUtils {
  /// 判断字符是否为中文字符（包括中日韩统一表意文字）
  ///
  /// [charCode] 字符的 Unicode 码点
  ///
  /// 返回 true 如果是中文字符，false 如果是英文或其他字符
  static bool isChineseCharacter(int charCode) {
    // 中日韩统一表意文字 (CJK Unified Ideographs)
    // 基本汉字：U+4E00 到 U+9FFF
    // 扩展A：U+3400 到 U+4DBF
    // 扩展B及以上：U+20000 到 U+2A6DF 等
    // 兼容汉字：U+F900 到 U+FAFF
    // 兼容扩展：U+2F800 到 U+2FA1F
    return (charCode >= 0x4E00 && charCode <= 0x9FFF) ||  // 基本汉字
        (charCode >= 0x3400 && charCode <= 0x4DBF) ||      // 扩展A
        (charCode >= 0x20000 && charCode <= 0x2A6DF) ||    // 扩展B
        (charCode >= 0xF900 && charCode <= 0xFAFF) ||      // 兼容汉字
        (charCode >= 0x2F800 && charCode <= 0x2FA1F);      // 兼容扩展
  }

  /// 计算文本的实际宽度（基于 TTF 水平度量 advanceWidth）
  ///
  /// [text] 要计算的文本（单行）
  /// [font] TTF 字体对象
  /// [fontSize] 字体大小
  /// [letterSpacing] 字符间距（每字符附加的像素）
  static double calculateTextWidth(String text, TtfFont font, double fontSize, double letterSpacing) {
    double totalWidth = 0.0;
    
    // 获取字体的 unitsPerEm 值
      final unitsPerEm = font.unitsPerEm;
    if (unitsPerEm == 0) {
      throw Exception('字体数据无效：无法获取 unitsPerEm');
    }
    
    final scale = fontSize / unitsPerEm;

    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '\n') break; // 单行测量，遇到换行提前结束
      final charCode = text.codeUnitAt(i);
      final glyphId = font.getGlyphIdForCharacter(charCode);
      double advancePx;
      final aw = font.getAdvanceWidthForGlyphId(glyphId);
      if (aw != null) {
        advancePx = aw * scale;
      } else {
        // 回退：用字符路径 bounds 估算
        final path = font.generatePathForCharacter(charCode);
        final bounds = path.getBounds();
        advancePx = bounds.width * scale;
        if (advancePx == 0) {
          advancePx = fontSize * (isChineseCharacter(charCode) ? 1.0 : 0.6);
        }
      }
      totalWidth += advancePx + letterSpacing;
    }

    return totalWidth;
  }

  /// 将文本按照最大宽度分割成多行
  ///
  /// [text] 要分割的文本
  /// [maxWidth] 最大宽度
  /// [fontSize] 字体大小
  /// [letterSpacing] 字符间距
  /// [maxLines] 最大行数（null 表示无限制）
  ///
  /// 返回分割后的行列表
  static List<String> wrapText(
    String text,
    TtfFont font,
    double maxWidth,
    double fontSize,
    double letterSpacing, {
    int? maxLines,
  }) {
    if (text.isEmpty) return [];
    
    // 获取字体的 unitsPerEm 值
    final unitsPerEm = font.unitsPerEm;
    if (unitsPerEm == 0) {
      throw Exception('字体数据无效：无法获取 unitsPerEm');
    }
    
    final scale = fontSize / unitsPerEm;

    List<String> lines = [];
    String currentLine = '';
    double currentWidth = 0.0;

    for (int i = 0; i < text.length; i++) {
      // 检查是否达到最大行数
      if (maxLines != null && lines.length >= maxLines - 1) {
        // 最后一行，把剩余的文本都加进去（可能会被截断）
        currentLine += text.substring(i);
        break;
      }

      String char = text[i];
      int charCode = text.codeUnitAt(i);
      
      // 处理换行符
      if (char == '\n') {
        lines.add(currentLine);
        currentLine = '';
        currentWidth = 0.0;
        continue;
      }

      // 计算字符 advance 宽度
      double charWidth;
      final glyphId = font.getGlyphIdForCharacter(charCode);
      final aw = font.getAdvanceWidthForGlyphId(glyphId);
      if (aw != null) {
        charWidth = aw * scale + letterSpacing;
      } else {
        final path = font.generatePathForCharacter(charCode);
        final bounds = path.getBounds();
        final fallback = bounds.width * scale;
        charWidth = (fallback == 0 ? fontSize * (isChineseCharacter(charCode) ? 1.0 : 0.6) : fallback) + letterSpacing;
      }

      // 检查是否需要换行
      if (currentWidth + charWidth > maxWidth && currentLine.isNotEmpty) {
        lines.add(currentLine);
        currentLine = char;
        currentWidth = charWidth;
      } else {
        currentLine += char;
        currentWidth += charWidth;
      }
    }

    // 添加最后一行
    if (currentLine.isNotEmpty) {
      lines.add(currentLine);
    }

    return lines;
  }

  /// 将文本字符串转换为路径
  ///
  /// [text] 要转换的文本
  /// [font] TTF 字体对象
  /// [style] 文本样式
  ///
  /// 返回组合后的文本路径
  static Path generatePathForText(String text, TtfFont font, NoaaTextStyle style) {
    Path combinedPath = Path();
    double currentX = 0.0;

    // 获取字体的 unitsPerEm 值
    final unitsPerEm = font.unitsPerEm;
    if (unitsPerEm == 0) {
      throw Exception('字体数据无效：无法获取 unitsPerEm');
    }

    // 使用 unitsPerEm 计算缩放比例
    // fontSize 是目标像素大小，unitsPerEm 是字体设计单位
    final fontSize = style.effectiveFontSize;
    final scale = fontSize / unitsPerEm;

    // 额外字符间距
    final letterSpacing = style.effectiveLetterSpacing;

    // 备用字体列表
    final fallbackFonts = style.fontFamilyFallback ?? [];

    for (int i = 0; i < text.length; i++) {
      int charCode = text.codeUnitAt(i);

      // 生成单个字符的路径
      Path charPath = font.generatePathForCharacter(charCode);
      TtfFont effectiveFont = font;
      
      // 检查主字体是否有该字符的有效字形
      // 如果路径为空或边界为空，尝试使用备用字体
      if (charPath.getBounds().isEmpty && fallbackFonts.isNotEmpty) {
        // 遍历备用字体，找到第一个能显示该字符的字体
        for (final fallbackFont in fallbackFonts) {
          final fallbackPath = fallbackFont.generatePathForCharacter(charCode);
          if (!fallbackPath.getBounds().isEmpty) {
            charPath = fallbackPath;
            effectiveFont = fallbackFont;
            break;
          }
        }
      }

      // 根据使用的字体计算缩放比例
      final effectiveUnitsPerEm = effectiveFont.unitsPerEm;
      final effectiveScale = effectiveUnitsPerEm > 0 ? fontSize / effectiveUnitsPerEm : scale;

      // 移动和缩放字符路径
      Path transformedPath = TtfTransform.moveAndScale(charPath, currentX, 0.0, effectiveScale, effectiveScale);

      // 添加到组合路径
      combinedPath.addPath(transformedPath, Offset.zero);

      // 使用 hmtx advanceWidth 决定下一个字符位置
      final glyphId = effectiveFont.getGlyphIdForCharacter(charCode);
      final aw = effectiveFont.getAdvanceWidthForGlyphId(glyphId);
      if (aw != null) {
        currentX += aw * effectiveScale + letterSpacing;
      } else {
        // 回退：使用字符边界宽度
        final bounds = charPath.getBounds();
        final fallback = bounds.width * effectiveScale;
        currentX += (fallback == 0 ? fontSize * (isChineseCharacter(charCode) ? 1.0 : 0.6) : fallback) + letterSpacing;
      }
    }

    return combinedPath;
  }

  /// 应用斜体变换
  ///
  /// [path] 原始路径
  /// [skewFactor] 剪切系数（默认 -0.2，约 12 度倾斜）
  ///
  /// 返回应用斜体变换后的路径
  static Path applyItalicTransform(Path path, double skewFactor) {
    // 使用剪切变换（Skew Transform）实现斜体
    // tan(12°) ≈ 0.2126，通常使用 0.2 作为斜体系数
    final matrix = Matrix4.identity()..setEntry(0, 1, skewFactor); // 水平剪切，向右倾斜
    return path.transform(matrix.storage);
  }

  /// 绘制加粗效果
  ///
  /// [canvas] 画布
  /// [path] 要绘制的路径
  /// [color] 绘制颜色
  /// [fontSize] 字体大小
  /// [strokeWidthFactor] 描边宽度系数（相对于字号的比例）
  /// [disableAntiAlias] 是否禁用抗锯齿
  static void drawBoldPath(
    Canvas canvas,
    Path path,
    Color color,
    double fontSize,
    double strokeWidthFactor,
    bool disableAntiAlias,
  ) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = !disableAntiAlias;

    // 先绘制描边（增加笔画宽度）
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = fontSize * strokeWidthFactor;
    canvas.drawPath(path, paint);

    // 再填充中心
    paint.style = PaintingStyle.fill;
    canvas.drawPath(path, paint);
  }

  /// 绘制普通路径
  ///
  /// [canvas] 画布
  /// [path] 要绘制的路径
  /// [color] 绘制颜色
  /// [disableAntiAlias] 是否禁用抗锯齿
  static void drawNormalPath(Canvas canvas, Path path, Color color, bool disableAntiAlias) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = !disableAntiAlias;
    canvas.drawPath(path, paint);
  }

  /// 计算文本路径的边界框
  ///
  /// [path] 文本路径
  ///
  /// 返回路径的边界矩形
  static Rect getPathBounds(Path path) {
    return path.getBounds();
  }
}
