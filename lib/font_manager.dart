import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// NoaaFontManager - 字体缓存管理器
///
/// 提供字体加载和缓存功能，避免重复解析 TTF 文件造成的内存浪费。
///
/// 特性：
/// - 单例模式：全局唯一实例
/// - 按需加载：首次请求时加载并缓存，后续直接复用
/// - 内存优化：每个字体 TtfFont 对象只创建一次
///
/// 使用示例：
/// ```dart
/// final fontManager = NoaaFontManager();
/// final font = await fontManager.loadFont('assets/fonts/song_ti.ttf');
/// ```
class NoaaFontManager {
  // 单例实例
  static final NoaaFontManager _instance = NoaaFontManager._internal();

  /// 获取 NoaaFontManager 单例实例
  factory NoaaFontManager() => _instance;

  // 私有构造函数
  NoaaFontManager._internal();

  // 字体缓存：assetPath -> TtfFont
  final Map<String, TtfFont> _fontCache = {};

  // 字体读取器（复用单个实例）
  final TtfParser _reader = TtfParser();

  /// 加载并缓存字体
  ///
  /// 如果字体已缓存，直接返回缓存的 TtfFont 对象。
  /// 如果字体未缓存，加载并解析 TTF 文件，缓存后返回。
  ///
  /// 参数：
  /// - [assetPath]: 字体文件的 asset 路径，例如 'assets/fonts/song_ti.ttf'
  ///
  /// 返回：
  /// - 解析后的 TtfFont 对象
  ///
  /// 抛出：
  /// - 如果字体文件不存在或解析失败，抛出异常
  Future<TtfFont> loadFont(String assetPath) async {
    // 检查缓存
    if (_fontCache.containsKey(assetPath)) {
      if (kDebugMode) {
        print('[NoaaFontManager] 字体命中缓存: $assetPath');
      }
      return _fontCache[assetPath]!;
    }

    try {
      // 加载字体文件
      if (kDebugMode) {
        print('[NoaaFontManager] 正在加载字体: $assetPath');
      }

      final ByteData data = await rootBundle.load(assetPath);

      if (kDebugMode) {
        print('[NoaaFontManager] 字体文件大小: ${data.lengthInBytes} 字节');
      }

      // 解析 TTF 文件
      final TtfFont font = _reader.parse(data.buffer.asUint8List());

      // 验证字体数据完整性
      if (font.unitsPerEm == 0) {
        throw Exception('字体文件格式无效或损坏：缺少必要的 unitsPerEm 数据');
      }

      // 缓存字体
      _fontCache[assetPath] = font;

      if (kDebugMode) {
        print('[NoaaFontManager] 字体加载成功并已缓存: $assetPath');
        print('[NoaaFontManager] 当前缓存数量: ${_fontCache.length}');
      }

      return font;
    } catch (e) {
      if (kDebugMode) {
        print('[NoaaFontManager] 字体加载失败: $assetPath, 错误: $e');
      }
      rethrow;
    }
  }

  /// 获取已缓存的字体
  ///
  /// 如果字体已缓存，返回 TtfFont 对象，否则返回 null。
  /// 不会触发字体加载。
  ///
  /// 参数：
  /// - [assetPath]: 字体文件的 asset 路径
  ///
  /// 返回：
  /// - 如果已缓存，返回 TtfFont 对象，否则返回 null
  TtfFont? getCachedFont(String assetPath) {
    return _fontCache[assetPath];
  }

  /// 检查字体是否已缓存
  ///
  /// 参数：
  /// - [assetPath]: 字体文件的 asset 路径
  ///
  /// 返回：
  /// - 如果已缓存返回 true，否则返回 false
  bool isCached(String assetPath) {
    return _fontCache.containsKey(assetPath);
  }

  /// 清除字体缓存
  ///
  /// 如果提供 [assetPath] 参数，只清除指定字体的缓存。
  /// 如果不提供参数，清除所有字体缓存。
  ///
  /// 参数：
  /// - [assetPath]: 可选，要清除的字体文件路径
  void clearCache([String? assetPath]) {
    if (assetPath != null) {
      if (_fontCache.containsKey(assetPath)) {
        _fontCache.remove(assetPath);
        if (kDebugMode) {
          print('[NoaaFontManager] 已清除字体缓存: $assetPath');
        }
      }
    } else {
      _fontCache.clear();
      if (kDebugMode) {
        print('[NoaaFontManager] 已清除所有字体缓存');
      }
    }
  }

  /// 获取当前缓存的字体数量
  int get cacheSize => _fontCache.length;

  /// 获取所有已缓存的字体路径列表
  List<String> get cachedFontPaths => _fontCache.keys.toList();

  /// 获取缓存统计信息（用于调试）
  Map<String, dynamic> getCacheStats() {
    return {'cacheSize': _fontCache.length, 'cachedFonts': _fontCache.keys.toList()};
  }
}
