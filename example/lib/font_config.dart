/// 字体配置
/// 提供中文名称到字体文件名的映射
/// 前端和后端统一使用字体文件名作为 fontFamily
class FontConfig {
  /// 字体映射
  /// Key: 中文显示名称
  /// Value: FontInfo(字体文件名, 描述信息)
  static const Map<String, FontInfo> fontMap = {
    '思源黑体': FontInfo('source_han_sans.ttf', '思源黑体 - 现代简约风格'),
    '微软雅黑': FontInfo('microsoft_yahei.ttf', '微软雅黑 - 清晰易读'),
    '宋体': FontInfo('song_ti.ttf', '宋体 - 传统印刷体'),
    '楷体': FontInfo('kai_ti.ttf', '楷体 - 书法风格'),
    '黑体': FontInfo('hei_ti.ttf', '黑体 - 粗壮醒目'),
    '仿宋': FontInfo('fang_song.ttf', '仿宋 - 仿宋刻本'),
    '方正魏碑': FontInfo('fangzheng_weibei.ttf', '方正魏碑 - 碑刻风格'),
    '粗宋简': FontInfo('cu_song_jian.ttf', '粗宋简 - 粗宋体简化'),
    '小标宋体': FontInfo('xiao_biao_song.ttf', '小标宋体 - 小号标题'),
    '大标宋体': FontInfo('da_biao_song.ttf', '大标宋体 - 大号标题'),
    'Times New Roman': FontInfo('times_new_roman.ttf', 'Times New Roman - 英文衬线体'),
  };

  /// 获取所有中文字体名称列表（用于 UI 显示）
  static List<String> get chineseNames => fontMap.keys.toList();

  /// 根据中文名称获取字体文件名（前端和后端统一使用）
  static String? getFontFamily(String chineseName) {
    return fontMap[chineseName]?.fontFamily;
  }

  /// 根据中文名称获取字体描述
  static String? getDescription(String chineseName) {
    return fontMap[chineseName]?.description;
  }

  /// 根据字体文件名获取中文名称
  static String? getChineseName(String fontFamily) {
    for (var entry in fontMap.entries) {
      if (entry.value.fontFamily == fontFamily) {
        return entry.key;
      }
    }
    return null;
  }
}

/// 字体信息
class FontInfo {
  /// 字体文件名（前端和后端统一使用）
  final String fontFamily;
  
  /// 字体描述信息
  final String description;

  const FontInfo(this.fontFamily, this.description);
}

