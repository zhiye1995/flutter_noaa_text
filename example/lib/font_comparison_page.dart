import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_noaa_text/flutter_noaa_text.dart';
import 'font_config.dart';

/// 字体字符支持度比对页面
class FontComparisonPage extends StatefulWidget {
  const FontComparisonPage({super.key});

  @override
  State<FontComparisonPage> createState() => _FontComparisonPageState();
}

class _FontComparisonPageState extends State<FontComparisonPage> {
  bool isLoading = true;
  List<FontCharacterStats> fontStats = [];
  String? errorMessage;
  int totalFonts = 0;
  int loadedFonts = 0;

  @override
  void initState() {
    super.initState();
    _loadAndCompareAllFonts();
  }

  /// 加载并比对所有字体（使用 Isolate 优化，避免 UI 卡顿）
  Future<void> _loadAndCompareAllFonts() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      fontStats = [];
      totalFonts = FontConfig.chineseNames.length;
      loadedFonts = 0;
    });

    final fontManager = NoaaFontManager();
    final List<FontCharacterStats> stats = [];

    // 准备所有字体路径
    final assetPaths = <String>[];
    final fontNameMap = <String, String>{}; // assetPath -> fontName

    for (final fontName in FontConfig.chineseNames) {
      final fontFamily = FontConfig.getFontFamily(fontName);
      if (fontFamily == null) continue;

      final assetPath = 'assets/fonts/$fontFamily';
      assetPaths.add(assetPath);
      fontNameMap[assetPath] = fontName;
    }

    if (kDebugMode) {
      print('[字体比对] 使用 Isolate 优化加载 ${assetPaths.length} 个字体');
    }

    // 记录开始时间和每个字体的加载时间
    final startTime = DateTime.now();
    final fontLoadTimes = <String, int>{}; // fontName -> 耗时(毫秒)
    var lastTime = startTime;

    // 使用 Isolate 批量加载字体
    await fontManager.preloadFontsWithIsolate(
      assetPaths,
      onProgress: (loaded, total, currentPath) {
        // 更新进度
        setState(() {
          loadedFonts = loaded;
        });

        // 如果加载成功，统计字符数
        if (currentPath != null) {
          try {
            final currentTime = DateTime.now();
            final font = fontManager.getCachedFont(currentPath);
            if (font != null) {
              final fontName = fontNameMap[currentPath] ?? '未知';
              final fontFamily = currentPath.split('/').last;
              final charCount = font.cmap.charToGlyphIndexMap.length;
              final glyphCount = font.numGlyphs;
              
              // 计算此字体的加载耗时
              final loadTime = currentTime.difference(lastTime).inMilliseconds;
              fontLoadTimes[fontName] = loadTime;
              lastTime = currentTime;

              stats.add(FontCharacterStats(
                fontName: fontName,
                fontFamily: fontFamily,
                characterCount: charCount,
                glyphCount: glyphCount,
                font: font,
              ));

              // 实时更新 UI
              setState(() {
                fontStats = List.from(stats);
              });

              if (kDebugMode) {
                print('[字体比对] $fontName: $charCount 个字符, $glyphCount 个字形 | 耗时: ${loadTime}ms');
              }
            }
          } catch (e) {
            if (kDebugMode) {
              print('[字体比对] 统计失败: $currentPath, 错误: $e');
            }
          }
        }
      },
    );

    // 按字符数降序排序
    stats.sort((a, b) => b.characterCount.compareTo(a.characterCount));

    setState(() {
      fontStats = stats;
      isLoading = false;
    });

    if (kDebugMode) {
      final totalTime = DateTime.now().difference(startTime).inMilliseconds;
      final avgTime = fontLoadTimes.isNotEmpty ? fontLoadTimes.values.reduce((a, b) => a + b) ~/ fontLoadTimes.length : 0;
      
      print('[字体比对] 完成！共加载 ${stats.length}/$totalFonts 个字体');
      print('[字体比对] 总耗时: ${totalTime}ms | 平均耗时: ${avgTime}ms');
      print('[字体比对] 缓存统计: ${fontManager.getCacheStats()}');
      
      print('\n========== 字体加载耗时排行榜 ==========');
      final sortedLoadTimes = fontLoadTimes.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      for (int i = 0; i < sortedLoadTimes.length; i++) {
        final entry = sortedLoadTimes[i];
        final rank = i + 1;
        print('第${rank.toString().padLeft(2)}名: ${entry.key.padRight(12)} | 耗时: ${entry.value.toString().padLeft(6)}ms');
      }
      print('=======================================\n');
      
      print('\n========== 字体字符支持度排行榜 ==========');
      for (int i = 0; i < stats.length; i++) {
        final rank = i + 1;
        final stat = stats[i];
        final medal = rank == 1 ? '🥇' : rank == 2 ? '🥈' : rank == 3 ? '🥉' : '  ';
        final loadTime = fontLoadTimes[stat.fontName] ?? 0;
        print('$medal 第$rank名: ${stat.fontName.padRight(12)} | 字符数: ${stat.characterCount.toString().padLeft(6)} | 字形数: ${stat.glyphCount.toString().padLeft(6)} | 耗时: ${loadTime.toString().padLeft(6)}ms | 文件: ${stat.fontFamily}');
      }
      print('========================================\n');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('字体字符支持度比对'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: '重新加载',
            onPressed: isLoading ? null : _loadAndCompareAllFonts,
          ),
        ],
      ),
      body: isLoading
          ? _buildLoadingView()
          : errorMessage != null
              ? _buildErrorView()
              : _buildResultView(),
    );
  }

  /// 构建加载视图
  Widget _buildLoadingView() {
    final progress = totalFonts > 0 ? loadedFonts / totalFonts : 0.0;
    
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          Text(
            '正在加载字体...',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Text(
            '$loadedFonts / $totalFonts',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 300,
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).primaryColor,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(progress * 100).toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          if (fontStats.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              '已加载的字体预览：',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: fontStats.length,
                itemBuilder: (context, index) {
                  final stat = fontStats[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          stat.fontName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${stat.characterCount} 字符',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// 构建错误视图
  Widget _buildErrorView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.red.shade300),
          const SizedBox(height: 16),
          Text(
            '加载失败',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            errorMessage ?? '未知错误',
            style: TextStyle(color: Colors.grey.shade600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadAndCompareAllFonts,
            icon: const Icon(Icons.refresh),
            label: const Text('重试'),
          ),
        ],
      ),
    );
  }

  /// 构建结果视图
  Widget _buildResultView() {
    if (fontStats.isEmpty) {
      return const Center(
        child: Text('没有可用的字体数据'),
      );
    }

    final topFont = fontStats.first;
    final fontManager = NoaaFontManager();
    final cacheStats = fontManager.getCacheStats();

    return SingleChildScrollView(
      child: Column(
        children: [
          // 冠军字体卡片
          _buildTopFontCard(topFont),
          
          // 缓存统计
          _buildCacheStatsCard(cacheStats),
          
          // 排名列表
          _buildRankingList(),
        ],
      ),
    );
  }

  /// 构建冠军字体卡片
  Widget _buildTopFontCard(FontCharacterStats topFont) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.amber.shade100, Colors.orange.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.shade200,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events, color: Colors.amber.shade700, size: 32),
              const SizedBox(width: 8),
              Text(
                '字符支持冠军',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            topFont.fontName,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            topFont.fontFamily,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildStatItem(
                icon: Icons.text_fields,
                label: '支持字符',
                value: topFont.characterCount.toString(),
                color: Colors.blue,
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey.shade300,
              ),
              _buildStatItem(
                icon: Icons.font_download,
                label: '字形数量',
                value: topFont.glyphCount.toString(),
                color: Colors.green,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 构建统计项
  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  /// 构建缓存统计卡片
  Widget _buildCacheStatsCard(Map<String, dynamic> stats) {
    final cacheSize = stats['cacheSize'] as int;
    final maxCacheSize = stats['maxCacheSize'] as int;
    final loadingCount = stats['loadingCount'] as int;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildCacheStatItem(
            icon: Icons.memory,
            label: '缓存使用',
            value: '$cacheSize / $maxCacheSize',
            color: Colors.blue,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.shade300,
          ),
          _buildCacheStatItem(
            icon: Icons.download,
            label: '加载中',
            value: loadingCount.toString(),
            color: Colors.orange,
          ),
          Container(
            width: 1,
            height: 40,
            color: Colors.grey.shade300,
          ),
          _buildCacheStatItem(
            icon: Icons.check_circle,
            label: '已加载',
            value: '${fontStats.length}',
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  /// 构建缓存统计项
  Widget _buildCacheStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  /// 构建排名列表
  Widget _buildRankingList() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade200,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.format_list_numbered, color: Colors.blue.shade700),
                const SizedBox(width: 8),
                const Text(
                  '完整排名',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: fontStats.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final stat = fontStats[index];
              final rank = index + 1;
              
              return ListTile(
                leading: _buildRankBadge(rank),
                title: Text(
                  stat.fontName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                subtitle: Text(
                  stat.fontFamily,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.text_fields, size: 14, color: Colors.blue.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '${stat.characterCount}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.font_download, size: 12, color: Colors.green.shade600),
                        const SizedBox(width: 4),
                        Text(
                          '${stat.glyphCount}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                onTap: () => _showFontDetailDialog(stat),
              );
            },
          ),
        ],
      ),
    );
  }

  /// 构建排名徽章
  Widget _buildRankBadge(int rank) {
    MaterialColor materialColor;
    String emoji;
    
    switch (rank) {
      case 1:
        materialColor = Colors.amber;
        emoji = '🥇';
        break;
      case 2:
        materialColor = Colors.grey;
        emoji = '🥈';
        break;
      case 3:
        materialColor = Colors.brown;
        emoji = '🥉';
        break;
      default:
        materialColor = Colors.blue;
        emoji = '';
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: materialColor.shade100,
        shape: BoxShape.circle,
        border: Border.all(color: materialColor.shade300, width: 2),
      ),
      child: Center(
        child: rank <= 3
            ? Text(
                emoji,
                style: const TextStyle(fontSize: 24),
              )
            : Text(
                '$rank',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: materialColor.shade700,
                ),
              ),
      ),
    );
  }

  /// 显示字体详情对话框
  void _showFontDetailDialog(FontCharacterStats stat) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(stat.fontName),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('字体文件', stat.fontFamily),
              const SizedBox(height: 8),
              _buildDetailRow('支持字符数', '${stat.characterCount}'),
              const SizedBox(height: 8),
              _buildDetailRow('字形数量', '${stat.glyphCount}'),
              const SizedBox(height: 8),
              _buildDetailRow('字体名称', stat.font.name.fontName ?? '未知'),
              const SizedBox(height: 8),
              _buildDetailRow('字体家族', stat.font.name.fontFamily ?? '未知'),
              const SizedBox(height: 8),
              _buildDetailRow('EM 单位', '${stat.font.unitsPerEm}'),
              const SizedBox(height: 8),
              _buildDetailRow('版本', stat.font.name.nameTableVersion ?? '未知'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  /// 构建详情行
  Widget _buildDetailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: Colors.grey.shade700,
            ),
          ),
        ),
      ],
    );
  }
}

/// 字体字符统计信息
class FontCharacterStats {
  final String fontName;
  final String fontFamily;
  final int characterCount;
  final int glyphCount;
  final TtfFont font;

  FontCharacterStats({
    required this.fontName,
    required this.fontFamily,
    required this.characterCount,
    required this.glyphCount,
    required this.font,
  });
}

