import 'package:flutter/rendering.dart';
import 'noaa_text_style.dart';
import 'noaa_text_utils.dart';
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// NoaaTextPainter - 自定义文本绘制器
/// 
/// 这是一个基于 Flutter CustomPainter 的文本绘制器，专门用于绘制基于矢量路径的文本。
/// 与 Flutter 默认的文本渲染方式不同，此绘制器直接操作字形的矢量路径（Path），
/// 因此可以实现精确的渲染控制，包括完全关闭抗锯齿、自定义加粗和斜体效果等。
/// 
/// 核心功能：
/// - 从 TTF 字体文件生成文本的矢量路径（通过 TtfFont）
/// - 应用几何变换实现斜体效果（倾斜变换）
/// - 通过描边+填充实现加粗效果
/// - 精确控制抗锯齿开关（适用于像素艺术或特殊显示需求）
/// - 支持多行文本渲染
/// - 路径缓存机制提高重绘性能
/// 
/// 使用场景：
/// - 需要无抗锯齿的像素风格文本
/// - 需要对字形路径进行特殊处理（如动画、变形）
/// - 需要精确控制文本渲染的每个细节
/// - 需要在不同平台保持完全一致的渲染效果
class NoaaTextPainter extends CustomPainter {
  /// 要绘制的文本内容（按行分割）
  /// 
  /// 每个元素代表一行文本，绘制时会按顺序从上到下渲染。
  /// 空行会被跳过，不占用绘制资源。
  final List<String> lines;

  /// TTF 字体对象（通过 TtfParser 解析 .ttf 文件得到）
  /// 
  /// TtfFont 对象包含了字体的完整信息：
  /// - 字形轮廓数据（用于生成 Path）
  /// - 字符到字形的映射（cmap 表）
  /// - 字形度量信息（宽度、间距等）
  /// - 字体单位（unitsPerEm）
  final TtfFont font;

  /// 文本样式配置
  /// 
  /// 包含字体大小、颜色、加粗、斜体、字间距、行高等样式属性。
  final NoaaTextStyle style;

  /// 路径缓存：存储每行文本的原始路径（未应用变换）
  /// 
  /// Key: 行索引（0-based）
  /// Value: 该行文本对应的 Path 对象
  /// 
  /// 缓存的好处：
  /// - 避免重复生成路径（generatePathForText 是耗时操作）
  /// - 提高 shouldRepaint 返回 false 时的重绘性能
  final Map<int, Path> _cachedPaths = {};

  /// 最终路径缓存：存储应用斜体变换后的路径
  /// 
  /// Key: 行索引（0-based）
  /// Value: 应用了斜体倾斜变换后的 Path 对象
  /// 
  /// 只有在 style.isItalic 为 true 时才会被使用。
  /// 分离缓存的原因：
  /// - 斜体变换也是耗时操作（矩阵变换）
  /// - 避免每次重绘都重新计算变换
  final Map<int, Path> _cachedFinalPaths = {};

  /// 构造函数
  /// 
  /// 参数说明：
  /// - lines: 要绘制的文本行列表
  /// - font: 已解析的 TTF 字体对象
  /// - style: 文本样式配置
  NoaaTextPainter({
    required this.lines,
    required this.font,
    required this.style,
  });

  /// 执行实际的绘制操作
  /// 
  /// 这是 CustomPainter 的核心方法，Flutter 会在需要绘制时自动调用此方法。
  /// 方法内部会遍历所有文本行，为每行生成路径并绘制到 Canvas 上。
  /// 
  /// 绘制流程：
  /// 1. 提取样式参数（字体大小、行高、颜色、抗锯齿设置）
  /// 2. 遍历每一行文本
  /// 3. 为每行生成矢量路径（Path）
  /// 4. 应用斜体变换（如果需要）
  /// 5. 根据加粗设置选择绘制方式（描边+填充 或 纯填充）
  /// 6. 绘制路径到 Canvas
  /// 
  /// 参数：
  /// - canvas: Flutter 的绘制画布，所有图形操作都在这上面进行
  /// - size: 可用的绘制区域大小（由父 Widget 提供）
  @override
  void paint(Canvas canvas, Size size) {
    // ==================== 第一步：提取样式参数 ====================
    
    /// 实际使用的字体大小（像素单位）
    /// effectiveFontSize 会处理 null 值并返回默认值
    final fontSize = style.effectiveFontSize;
    
    /// 行高（像素单位）= 字体大小 × 行高系数
    /// 例如：fontSize=48, height=1.5 => lineHeight=72
    /// 这个值用于计算多行文本时每行之间的垂直间距
    final lineHeight = fontSize * style.effectiveHeight;
    
    /// 文本颜色（用于填充路径）
    final color = style.effectiveColor;
    
    /// 是否禁用抗锯齿
    /// true: 硬边缘、像素风格（适合像素艺术）
    /// false: 平滑边缘、高质量渲染（适合常规文本）
    final disableAntiAlias = style.effectiveDisableAntiAlias;

    // ==================== 第二步：遍历并绘制每一行 ====================
    
    for (int i = 0; i < lines.length; i++) {
      final line = lines[i];
      
      // 跳过空行（优化性能，避免不必要的绘制操作）
      if (line.isEmpty) continue;

      // ==================== 第三步：保存画布状态 ====================
      
      /// 保存当前画布的变换矩阵状态
      /// 这样可以安全地进行平移、旋转等操作，不会影响其他行的绘制
      /// 必须与 restore() 配对使用
      canvas.save();

      // ==================== 第四步：计算并应用位置偏移 ====================
      
      /// 计算当前行的 Y 轴偏移量
      /// 公式：ascender（缩放后）+ (行索引 * 行高)
      /// 
      /// 使用字体的 ascender 作为初始偏移：
      /// - ascender 是字体基线到顶部的距离（字体单位）
      /// - 需要缩放到当前字体大小：ascender * (fontSize / unitsPerEm)
      /// - 这样可以精确地将文本定位在正确的基线位置
      /// 
      /// 行索引 * 行高的作用：
      /// - 将每一行垂直分隔开
      /// - 第 0 行：y = ascender（缩放后）
      /// - 第 1 行：y = ascender（缩放后）+ lineHeight
      /// - 第 2 行：y = ascender（缩放后）+ lineHeight * 2
      final scale = fontSize / font.unitsPerEm;
      final scaledAscender = font.ascender * scale;
      final yOffset = scaledAscender + (i * lineHeight);
      
      /// 将画布原点向下平移 yOffset 像素
      /// 后续的所有绘制操作都会基于这个新原点进行
      canvas.translate(0, yOffset);

      // ==================== 第五步：生成或获取文本路径 ====================
      
      /// 使用 ?? 运算符实现懒加载缓存机制：
      /// - 如果缓存中已有该行的路径，直接使用（快）
      /// - 如果缓存中没有，调用 generatePathForText 生成并存入缓存（慢）
      /// 
      /// generatePathForText 做的事情：
      /// 1. 将文本字符串拆分为单个字符
      /// 2. 对每个字符，通过 cmap 表找到对应的字形 ID
      /// 3. 从 glyf 表读取字形的轮廓点坐标
      /// 4. 将坐标转换为 Flutter Path 对象
      /// 5. 应用缩放变换（字体单位 → 像素单位）
      /// 6. 按字符顺序水平排列（考虑字间距）
      /// 7. 合并所有字符的路径为一个完整路径
      _cachedPaths[i] ??= NoaaTextUtils.generatePathForText(line, font, style);

      // ==================== 第六步：应用斜体变换（可选）====================
      
      /// 初始化为原始路径（未变换）
      Path finalPath = _cachedPaths[i]!;
      
      /// 如果启用了斜体效果
      if (style.isItalic) {
        /// 使用类似的缓存机制处理斜体变换
        /// 
        /// applyItalicTransform 的工作原理：
        /// - 应用倾斜变换矩阵（Skew Transform）
        /// - 矩阵形式：[1, skewFactor, 0, 1]
        /// - 效果：x' = x + y * skewFactor, y' = y
        /// - skewFactor 通常为 0.2 左右（约 11° 倾斜角）
        /// 
        /// 为什么单独缓存：
        /// - 矩阵变换需要遍历路径中的所有点（耗时）
        /// - 变换结果不会改变（相同输入 → 相同输出）
        /// - 缓存可以避免重复计算
        _cachedFinalPaths[i] ??= NoaaTextUtils.applyItalicTransform(
          _cachedPaths[i]!,
          style.effectiveItalicSkewFactor,
        );
        finalPath = _cachedFinalPaths[i]!;
      }

      // ==================== 第七步：绘制路径到画布 ====================
      
      /// 根据是否加粗选择不同的绘制策略
      if (style.isBold) {
        /// 加粗绘制策略：描边 + 填充
        /// 
        /// 原理：
        /// 1. 先用描边（stroke）绘制路径的轮廓
        ///    - 描边宽度根据字体大小动态计算
        ///    - 描边会在路径两侧各扩展一定宽度
        /// 2. 再用填充（fill）绘制路径的内部
        /// 3. 两次绘制叠加产生加粗效果
        /// 
        /// 优点：
        /// - 不需要字体文件提供 Bold 变体
        /// - 加粗程度可调节（通过 boldStrokeWidthFactor）
        /// - 适用于任何字体
        /// 
        /// 缺点：
        /// - 不如真正的 Bold 字体精细
        /// - 极端情况下可能有锯齿
        NoaaTextUtils.drawBoldPath(
          canvas,
          finalPath,
          color,
          fontSize,
          style.effectiveBoldStrokeWidthFactor,
          disableAntiAlias,
        );
      } else {
        /// 普通绘制策略：纯填充
        /// 
        /// 创建 Paint 对象并设置：
        /// - style: PaintingStyle.fill（填充模式）
        /// - color: 文本颜色
        /// - isAntiAlias: 抗锯齿开关
        /// 
        /// 然后直接调用 canvas.drawPath 绘制路径
        NoaaTextUtils.drawNormalPath(
          canvas,
          finalPath,
          color,
          disableAntiAlias,
        );
      }

      // ==================== 第八步：恢复画布状态 ====================
      
      /// 恢复到 save() 之前的画布状态
      /// 撤销之前的 translate 操作，确保下一行从正确的位置开始绘制
      canvas.restore();
    }
  }

  /// 判断是否需要重新绘制
  /// 
  /// 这是 CustomPainter 的优化机制核心方法。Flutter 会在每次 Widget 重建时
  /// 调用此方法，询问是否需要重新执行 paint() 方法。
  /// 
  /// 返回值含义：
  /// - true: 需要重绘，Flutter 会调用 paint() 方法
  /// - false: 不需要重绘，Flutter 会复用上次的绘制结果（大幅提高性能）
  /// 
  /// 判断逻辑：
  /// 只有在以下情况之一发生时才需要重绘：
  /// 1. 文本行数发生变化（增加或减少行）
  /// 2. 任意一行的文本内容发生变化（字符修改）
  /// 3. 字体对象发生变化（切换了字体文件）
  /// 4. 样式对象发生变化（颜色、大小、加粗、斜体等）
  /// 
  /// 优化策略：
  /// - 如果以上都没变化，返回 false，避免昂贵的路径生成和绘制操作
  /// - 即使返回 false，由于有缓存机制（_cachedPaths），重绘也不会太慢
  /// 
  /// 参数：
  /// - oldDelegate: 上一次绘制时使用的 NoaaTextPainter 对象
  ///   用于比较新旧状态，判断是否有变化
  @override
  bool shouldRepaint(covariant NoaaTextPainter oldDelegate) {
    // ==================== 检查文本行数是否变化 ====================
    /// 如果行数不同，肯定需要重绘
    /// 例如：从 3 行变为 2 行，或从 1 行变为 5 行
    if (oldDelegate.lines.length != lines.length) return true;
    
    // ==================== 逐行检查文本内容是否变化 ====================
    /// 遍历每一行，对比新旧文本内容
    /// 只要有任意一行的内容发生变化，就需要重绘
    for (int i = 0; i < lines.length; i++) {
      if (oldDelegate.lines[i] != lines[i]) return true;
    }
    
    // ==================== 检查字体和样式是否变化 ====================
    /// 使用 != 运算符比较对象引用
    /// - font != oldDelegate.font: 检查是否切换了字体文件
    /// - style != oldDelegate.style: 检查样式对象是否变化
    /// 
    /// 注意：这里比较的是对象引用，而不是对象内容
    /// 因此如果 NoaaTextStyle 是不可变对象（immutable），
    /// 任何样式修改都会创建新对象，自动触发重绘
    return oldDelegate.font != font || oldDelegate.style != style;
  }

  /// 清除所有缓存的路径数据
  /// 
  /// 使用场景：
  /// - 内存压力大时，主动释放缓存占用的内存
  /// - 字体文件重新加载后，清除旧字体的路径缓存
  /// - 调试时，强制重新生成路径以验证逻辑
  /// 
  /// 效果：
  /// - 清空 _cachedPaths（原始路径缓存）
  /// - 清空 _cachedFinalPaths（斜体变换路径缓存）
  /// - 下次绘制时会重新生成所有路径（性能开销）
  /// 
  /// 注意：
  /// - 通常不需要手动调用此方法
  /// - Flutter 会在 CustomPaint Widget 被销毁时自动释放资源
  /// - 只有在特殊情况下才需要主动清除缓存
  void clearCache() {
    _cachedPaths.clear();
    _cachedFinalPaths.clear();
  }
}

