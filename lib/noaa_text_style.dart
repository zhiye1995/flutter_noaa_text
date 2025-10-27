import 'package:flutter/painting.dart';
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// 文本样式类，用于配置 NoaaText 的外观
/// 参考 Flutter TextStyle API 设计
class NoaaTextStyle {
  /// 字体大小（像素）
  final double? fontSize;

  /// 文本颜色
  final Color? color;

  /// 字体粗细（用于判断是否需要合成加粗）
  final FontWeight? fontWeight;

  /// 字体样式（用于判断是否需要合成斜体）
  final FontStyle? fontStyle;

  /// 字符间距（字符之间的额外间距）
  final double? letterSpacing;

  /// 行高（相对于字体大小的倍数）
  final double? height;

  /// 文本基线对齐方式
  final TextBaseline? textBaseline;

  /// 是否禁用抗锯齿（默认 true，即禁用抗锯齿）
  final bool? disableAntiAlias;

  /// 加粗描边宽度系数（相对于字号的比例，默认 0.03）
  final double? boldStrokeWidthFactor;

  /// 斜体剪切系数（默认 -0.2，约 12 度倾斜）
  final double? italicSkewFactor;

  /// 备用字体族列表（当主字体无法显示某个字符时使用）
  final List<TtfFont>? fontFamilyFallback;

  const NoaaTextStyle({
    this.fontSize,
    this.color,
    this.fontWeight,
    this.fontStyle,
    this.letterSpacing,
    this.height,
    this.textBaseline,
    this.disableAntiAlias,
    this.boldStrokeWidthFactor,
    this.italicSkewFactor,
    this.fontFamilyFallback,
  });

  /// 默认样式
  static const NoaaTextStyle defaultStyle = NoaaTextStyle(
    fontSize: 14.0,
    color: Color(0xFF000000),
    fontWeight: FontWeight.normal,
    fontStyle: FontStyle.normal,
    letterSpacing: 0.0,
    height: 1.0,
    textBaseline: TextBaseline.alphabetic,
    disableAntiAlias: true,
    boldStrokeWidthFactor: 0.03,
    italicSkewFactor: -0.2,
  );

  /// 判断是否需要加粗
  bool get isBold {
    final weight = fontWeight ?? FontWeight.normal;
    return weight.index >= FontWeight.bold.index;
  }

  /// 判断是否需要斜体
  bool get isItalic {
    return fontStyle == FontStyle.italic;
  }

  /// 获取实际字体大小
  double get effectiveFontSize => fontSize ?? 14.0;

  /// 获取实际颜色
  Color get effectiveColor => color ?? const Color(0xFF000000);

  /// 获取实际字符间距
  double get effectiveLetterSpacing => letterSpacing ?? 0.0;

  /// 获取实际行高
  double get effectiveHeight => height ?? 1.0;

  /// 获取实际抗锯齿设置
  bool get effectiveDisableAntiAlias => disableAntiAlias ?? true;

  /// 获取实际加粗描边宽度系数
  double get effectiveBoldStrokeWidthFactor => boldStrokeWidthFactor ?? 0.03;

  /// 获取实际斜体剪切系数
  double get effectiveItalicSkewFactor => italicSkewFactor ?? -0.2;

  /// 复制并修改样式
  NoaaTextStyle copyWith({
    double? fontSize,
    Color? color,
    FontWeight? fontWeight,
    FontStyle? fontStyle,
    double? letterSpacing,
    double? height,
    TextBaseline? textBaseline,
    bool? disableAntiAlias,
    double? boldStrokeWidthFactor,
    double? italicSkewFactor,
    List<TtfFont>? fontFamilyFallback,
  }) {
    return NoaaTextStyle(
      fontSize: fontSize ?? this.fontSize,
      color: color ?? this.color,
      fontWeight: fontWeight ?? this.fontWeight,
      fontStyle: fontStyle ?? this.fontStyle,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      height: height ?? this.height,
      textBaseline: textBaseline ?? this.textBaseline,
      disableAntiAlias: disableAntiAlias ?? this.disableAntiAlias,
      boldStrokeWidthFactor: boldStrokeWidthFactor ?? this.boldStrokeWidthFactor,
      italicSkewFactor: italicSkewFactor ?? this.italicSkewFactor,
      fontFamilyFallback: fontFamilyFallback ?? this.fontFamilyFallback,
    );
  }

  /// 合并样式（other 优先）
  NoaaTextStyle merge(NoaaTextStyle? other) {
    if (other == null) return this;
    return copyWith(
      fontSize: other.fontSize,
      color: other.color,
      fontWeight: other.fontWeight,
      fontStyle: other.fontStyle,
      letterSpacing: other.letterSpacing,
      height: other.height,
      textBaseline: other.textBaseline,
      disableAntiAlias: other.disableAntiAlias,
      boldStrokeWidthFactor: other.boldStrokeWidthFactor,
      italicSkewFactor: other.italicSkewFactor,
      fontFamilyFallback: other.fontFamilyFallback,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is NoaaTextStyle &&
        other.fontSize == fontSize &&
        other.color == color &&
        other.fontWeight == fontWeight &&
        other.fontStyle == fontStyle &&
        other.letterSpacing == letterSpacing &&
        other.height == height &&
        other.textBaseline == textBaseline &&
        other.disableAntiAlias == disableAntiAlias &&
        other.boldStrokeWidthFactor == boldStrokeWidthFactor &&
        other.italicSkewFactor == italicSkewFactor &&
        _listEquals(other.fontFamilyFallback, fontFamilyFallback);
  }

  @override
  int get hashCode {
    return Object.hash(
      fontSize,
      color,
      fontWeight,
      fontStyle,
      letterSpacing,
      height,
      textBaseline,
      disableAntiAlias,
      boldStrokeWidthFactor,
      italicSkewFactor,
      Object.hashAll(fontFamilyFallback ?? []),
    );
  }

  /// 辅助方法：比较两个列表是否相等
  static bool _listEquals<T>(List<T>? a, List<T>? b) {
    if (a == null) return b == null;
    if (b == null || a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

