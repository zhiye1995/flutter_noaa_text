import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kDebugMode, compute;
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:flutter_ttf_parser/flutter_ttf_parser.dart';

/// 顶层函数：在 Isolate 中解析字体数据
/// 
/// 这个函数会在独立的 Isolate 中运行，避免阻塞主线程
TtfFont _parseFontInIsolate(Uint8List fontBytes) {
  final parser = TtfParser();
  return parser.parse(fontBytes);
}

/// NoaaFontManager - 字体缓存管理器
///
/// 提供字体加载和缓存功能，避免重复解析 TTF 文件造成的内存浪费。
///
/// 特性：
/// - 单例模式：全局唯一实例
/// - 按需加载：首次请求时加载并缓存，后续直接复用
/// - LRU 缓存策略：自动淘汰最久未使用的字体，防止内存溢出
/// - 并发控制：防止同一字体被重复加载，提升性能
/// - 预加载支持：支持批量预加载字体，优化启动性能
/// - Isolate 优化：批量加载时使用独立线程解析，避免 UI 卡顿
/// - 内存优化：每个字体 TtfFont 对象只创建一次
///
/// 使用示例：
/// ```dart
/// final fontManager = NoaaFontManager();
/// 
/// // 单个字体加载（主线程）
/// final font = await fontManager.loadFont('assets/fonts/song_ti.ttf');
/// 
/// // 批量预加载（主线程，适合少量字体）
/// await fontManager.preloadFonts([
///   'assets/fonts/song_ti.ttf',
///   'assets/fonts/hei_ti.ttf',
/// ]);
/// 
/// // 批量预加载（Isolate 优化，适合大量字体，避免 UI 卡顿）
/// await fontManager.preloadFontsWithIsolate(
///   ['assets/fonts/song_ti.ttf', ...],
///   onProgress: (loaded, total, path) {
///     print('进度: $loaded/$total');
///   },
/// );
/// 
/// // 查看缓存统计
/// print(fontManager.getCacheStats());
/// ```
class NoaaFontManager {
  // 单例实例
  static final NoaaFontManager _instance = NoaaFontManager._internal();

  /// 获取 NoaaFontManager 单例实例
  factory NoaaFontManager() => _instance;

  // 私有构造函数
  NoaaFontManager._internal();

  // 最大缓存数量（LRU 策略）
  static const int _maxCacheSize = 20;

  // 字体缓存：assetPath -> TtfFont
  final Map<String, TtfFont> _fontCache = {};

  // LRU 队列：用于跟踪字体使用顺序（最新使用的在末尾）
  final List<String> _lruKeys = [];

  // 并发控制：防止同一字体被重复加载
  final Map<String, Future<TtfFont>> _loadingFutures = {};

  // 字体读取器（复用单个实例）
  final TtfParser _reader = TtfParser();

  /// 加载并缓存字体
  ///
  /// 如果字体已缓存，直接返回缓存的 TtfFont 对象（并更新 LRU）。
  /// 如果字体未缓存，加载并解析 TTF 文件，缓存后返回。
  /// 如果字体正在加载中，等待加载完成后返回（避免重复加载）。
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
    // 缓存命中：直接返回并更新 LRU
    if (_fontCache.containsKey(assetPath)) {
      if (kDebugMode) {
        print('[NoaaFontManager] 字体命中缓存: $assetPath');
      }
      _updateLRU(assetPath);
      return _fontCache[assetPath]!;
    }

    // 并发控制：如果字体正在加载中，等待加载完成
    if (_loadingFutures.containsKey(assetPath)) {
      if (kDebugMode) {
        print('[NoaaFontManager] 字体正在加载中，等待完成: $assetPath');
      }
      return _loadingFutures[assetPath]!;
    }

    // 开始加载：创建 Future 并加入并发控制队列
    final future = _loadFontInternal(assetPath);
    _loadingFutures[assetPath] = future;

    try {
      final font = await future;
      _updateCache(assetPath, font);
      return font;
    } finally {
      // 加载完成后移除 Future（无论成功或失败）
      _loadingFutures.remove(assetPath);
    }
  }

  /// 内部方法：实际执行字体加载和解析
  Future<TtfFont> _loadFontInternal(String assetPath) async {
    try {
      if (kDebugMode) {
        print('[NoaaFontManager] 正在加载字体: $assetPath');
      }

      // 加载字体文件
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

      if (kDebugMode) {
        print('[NoaaFontManager] 字体加载成功: $assetPath');
      }

      return font;
    } catch (e) {
      if (kDebugMode) {
        print('[NoaaFontManager] 字体加载失败: $assetPath, 错误: $e');
      }
      rethrow;
    }
  }

  /// 更新缓存：添加字体到缓存并维护 LRU 策略
  void _updateCache(String assetPath, TtfFont font) {
    // LRU 淘汰策略：如果缓存已满，移除最久未使用的字体
    if (_fontCache.length >= _maxCacheSize && !_fontCache.containsKey(assetPath)) {
      final oldestKey = _lruKeys.removeAt(0);
      _fontCache.remove(oldestKey);
      if (kDebugMode) {
        print('[NoaaFontManager] LRU 淘汰字体: $oldestKey');
      }
    }

    // 添加到缓存
    _fontCache[assetPath] = font;
    _lruKeys.add(assetPath);

    if (kDebugMode) {
      print('[NoaaFontManager] 字体已缓存: $assetPath');
      print('[NoaaFontManager] 当前缓存数量: ${_fontCache.length}/$_maxCacheSize');
    }
  }

  /// 更新 LRU：将字体移到队列末尾（标记为最近使用）
  void _updateLRU(String assetPath) {
    _lruKeys.remove(assetPath);
    _lruKeys.add(assetPath);
  }

  /// 预加载多个字体
  ///
  /// 批量加载多个字体文件，可在应用启动时调用以提升后续渲染性能。
  /// 所有字体并行加载，失败的字体不会影响其他字体的加载。
  ///
  /// 参数：
  /// - [assetPaths]: 字体文件的 asset 路径列表
  ///
  /// 返回：
  /// - 成功加载的字体数量
  ///
  /// 示例：
  /// ```dart
  /// await fontManager.preloadFonts([
  ///   'assets/fonts/song_ti.ttf',
  ///   'assets/fonts/hei_ti.ttf',
  /// ]);
  /// ```
  Future<int> preloadFonts(List<String> assetPaths) async {
    if (kDebugMode) {
      print('[NoaaFontManager] 开始预加载 ${assetPaths.length} 个字体');
    }

    int successCount = 0;
    await Future.wait(
      assetPaths.map((path) async {
        try {
          await loadFont(path);
          successCount++;
          return true;
        } catch (e) {
          if (kDebugMode) {
            print('[NoaaFontManager] 预加载失败: $path, 错误: $e');
          }
          return false;
        }
      }),
    );

    if (kDebugMode) {
      print('[NoaaFontManager] 预加载完成: $successCount/${assetPaths.length} 成功');
    }

    return successCount;
  }

  /// 使用 Isolate 批量加载字体（优化版，避免 UI 卡顿）
  ///
  /// 在后台 Isolate 中解析字体，避免阻塞主线程导致 UI 卡顿。
  /// 适合一次性加载大量字体的场景（如字体比对页面）。
  ///
  /// 参数：
  /// - [assetPaths]: 字体文件的 asset 路径列表
  /// - [onProgress]: 可选的进度回调，返回 (已加载数量, 总数量, 字体路径)
  ///
  /// 返回：
  /// - 成功加载的字体数量
  ///
  /// 示例：
  /// ```dart
  /// await fontManager.preloadFontsWithIsolate(
  ///   ['assets/fonts/song_ti.ttf', 'assets/fonts/hei_ti.ttf'],
  ///   onProgress: (loaded, total, path) {
  ///     print('进度: $loaded/$total - $path');
  ///   },
  /// );
  /// ```
  Future<int> preloadFontsWithIsolate(
    List<String> assetPaths, {
    void Function(int loaded, int total, String? currentPath)? onProgress,
  }) async {
    if (kDebugMode) {
      print('[NoaaFontManager] 开始使用 Isolate 预加载 ${assetPaths.length} 个字体');
    }

    int successCount = 0;
    int loadedCount = 0;
    final total = assetPaths.length;

    // 逐个加载，每个字体在独立的 Isolate 中解析
    for (final assetPath in assetPaths) {
      try {
        // 检查缓存
        if (_fontCache.containsKey(assetPath)) {
          if (kDebugMode) {
            print('[NoaaFontManager] 字体命中缓存（跳过）: $assetPath');
          }
          _updateLRU(assetPath);
          successCount++;
          loadedCount++;
          onProgress?.call(loadedCount, total, assetPath);
          continue;
        }

        // 检查是否正在加载中
        if (_loadingFutures.containsKey(assetPath)) {
          if (kDebugMode) {
            print('[NoaaFontManager] 字体正在加载中（等待）: $assetPath');
          }
          await _loadingFutures[assetPath]!;
          successCount++;
          loadedCount++;
          onProgress?.call(loadedCount, total, assetPath);
          continue;
        }

        // 使用 Isolate 加载新字体
        final future = _loadFontWithIsolate(assetPath);
        _loadingFutures[assetPath] = future;

        try {
          final font = await future;
          _updateCache(assetPath, font);
          successCount++;
          
          if (kDebugMode) {
            print('[NoaaFontManager] Isolate 加载成功: $assetPath');
          }
        } finally {
          _loadingFutures.remove(assetPath);
          loadedCount++;
          onProgress?.call(loadedCount, total, assetPath);
        }
      } catch (e) {
        if (kDebugMode) {
          print('[NoaaFontManager] Isolate 加载失败: $assetPath, 错误: $e');
        }
        loadedCount++;
        onProgress?.call(loadedCount, total, null);
      }
    }

    if (kDebugMode) {
      print('[NoaaFontManager] Isolate 预加载完成: $successCount/$total 成功');
      print('[NoaaFontManager] 当前缓存: ${_fontCache.length}/$_maxCacheSize');
    }

    return successCount;
  }

  /// 在 Isolate 中加载单个字体
  Future<TtfFont> _loadFontWithIsolate(String assetPath) async {
    try {
      if (kDebugMode) {
        print('[NoaaFontManager] 使用 Isolate 加载字体: $assetPath');
      }

      // 步骤1：在主线程加载字体文件数据
      final ByteData data = await rootBundle.load(assetPath);
      final Uint8List fontBytes = data.buffer.asUint8List();

      if (kDebugMode) {
        print('[NoaaFontManager] 字体文件大小: ${fontBytes.length} 字节');
      }

      // 步骤2：在独立的 Isolate 中解析字体（避免阻塞主线程）
      final TtfFont font = await compute(_parseFontInIsolate, fontBytes);

      // 步骤3：验证字体数据完整性
      if (font.unitsPerEm == 0) {
        throw Exception('字体文件格式无效或损坏：缺少必要的 unitsPerEm 数据');
      }

      if (kDebugMode) {
        print('[NoaaFontManager] Isolate 解析成功: $assetPath');
      }

      return font;
    } catch (e) {
      if (kDebugMode) {
        print('[NoaaFontManager] Isolate 加载失败: $assetPath, 错误: $e');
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
        _lruKeys.remove(assetPath);
        if (kDebugMode) {
          print('[NoaaFontManager] 已清除字体缓存: $assetPath');
        }
      }
    } else {
      _fontCache.clear();
      _lruKeys.clear();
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
  ///
  /// 返回包含以下信息的 Map：
  /// - cacheSize: 当前缓存的字体数量
  /// - maxCacheSize: 最大缓存容量
  /// - cachedFonts: 所有已缓存字体的路径列表
  /// - lruOrder: LRU 队列顺序（从最久未使用到最近使用）
  /// - loadingCount: 正在加载中的字体数量
  /// - loadingFonts: 正在加载中的字体路径列表
  Map<String, dynamic> getCacheStats() {
    return {
      'cacheSize': _fontCache.length,
      'maxCacheSize': _maxCacheSize,
      'cachedFonts': _fontCache.keys.toList(),
      'lruOrder': List<String>.from(_lruKeys),
      'loadingCount': _loadingFutures.length,
      'loadingFonts': _loadingFutures.keys.toList(),
    };
  }
}
