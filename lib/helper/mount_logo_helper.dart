import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class MountLogoHelper {
  static final Map<String, Future<bool>> _assetExistsCache = {};
  static final Set<String> _resolutionLogCache = <String>{};
  static final Map<String, String> _providerAliases = _buildProviderAliases();
  static final List<MapEntry<String, String>> _sortedAliasEntries =
      _providerAliases.entries.toList()
        ..sort((a, b) => b.key.length.compareTo(a.key.length));

  static String normalizeKey(String? value) {
    if (value == null || value.trim().isEmpty) return 'root';

    final normalized = value
        .trim()
        .toLowerCase()
        .replaceAll(
          RegExp(r'[\s\-—–_./\\]+'),
          '_',
        )
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');

    return normalized.isEmpty ? 'root' : normalized;
  }

  static Map<String, String> _buildProviderAliases() {
    const groups = <String, List<String>>{
      '115': ['115 cloud', '115', '115 open', '115 share', '115 网盘开放平台'],
      '123pan': ['123pan', '123 open', '123panlink', '123panshare', '123云盘'],
      '139yun': ['139yun', '中国移动云盘'],
      '189cloud': ['189cloud', '189cloudpc', '189cloudtv', '天翼云盘'],
      'aliyundrive': [
        'aliyundrive',
        'aliyundriveopen',
        'aliyundriveshare',
        '阿里云盘',
        '阿里云盘（Oauth2）'
      ],
      'baidu': ['baidunetdisk', 'baiduphoto', '百度网盘', '百度一刻相册'],
      'quark': ['quark', 'quarkopen', '夸克网盘', '夸克'],
      'netease': ['neteasemusic', '网易云音乐'],
      'uc': ['uc', 'uctv', 'uc网盘'],
      'weiyun': ['weiyun', '腾讯微云'],
      'wopan': ['wopan', '联通云盘'],
      'mopan': ['mopan', '移动云盘'],
      'lanzou': ['lanzou', '蓝奏云'],
      'ilanzou': ['ilanzou', '蓝奏云优享版'],
      'thunder': [
        'thunder',
        'thunderexpert',
        'thunderbrowser',
        'thunderbrowserexpert',
        'thunderx',
        'thunderxexpert',
        '迅雷'
      ],
      'onedrive': ['onedrive', 'onedriveapp', 'onedrive sharelink'],
      'google-drive': ['googledrive', 'google drive'],
      'google-photo': ['googlephoto', 'google photos'],
      'dropbox': ['dropbox'],
      'pikpak': ['pikpak', 'pikpakshare'],
      'mega': ['mega_nz', 'mega'],
      'proton-drive': ['protondrive', 'proton drive'],
      'mediafire': ['mediafire'],
      'terabox': ['terabox'],
      'yandex': ['yandexdisk', 'yandex disk'],
      'degoo': ['degoo'],
      'openlist': ['openlist', 'openlistshare'],
      'alist': ['alist v3', 'alist'],
      'cloudreve': ['cloudreve', 'cloudreve v4'],
      'seafile': ['seafile'],
      'kodbox': ['kodbox'],
      'webdav': ['webdav'],
      'ftp': ['ftp'],
      'sftp': ['sftp'],
      'smb': ['smb'],
      's3': ['s3'],
      'local': ['local'],
    };

    final aliases = <String, String>{};
    for (final entry in groups.entries) {
      aliases[normalizeKey(entry.key)] = entry.key;
      for (final alias in entry.value) {
        aliases[normalizeKey(alias)] = entry.key;
      }
    }
    return aliases;
  }

  static String canonicalProviderKey(String? value) {
    final normalized = normalizeKey(value);
    if (_isIgnoredKey(normalized)) return 'root';

    final exact = _providerAliases[normalized];
    if (exact != null) return exact;

    for (final entry in _sortedAliasEntries) {
      if (normalized.contains(entry.key)) {
        return entry.value;
      }
    }

    return normalized;
  }

  static bool _isIgnoredKey(String value) {
    return value == 'root' ||
        value == 'unknown' ||
        value == '未知' ||
        value == 'unknow';
  }

  static List<String> buildAssetCandidates({
    required String mountPath,
    String? provider,
    required bool isDarkMode,
  }) {
    if (mountPath == '/' &&
        (provider == null || provider.trim().isEmpty)) {
      return const <String>[];
    }

    final keys = <String>[];
    final providerKey = canonicalProviderKey(provider);
    final mountName = mountPath == '/'
        ? 'root'
        : mountPath
            .split('/')
            .where((item) => item.isNotEmpty)
            .last;
    final mountKey = canonicalProviderKey(mountName);

    if (mountKey != 'root' && !_isIgnoredKey(mountKey)) {
      keys.add(mountKey);
    }
    if (providerKey != 'root' &&
        !_isIgnoredKey(providerKey) &&
        providerKey != mountKey) {
      keys.add(providerKey);
    }

    final candidates = <String>[];
    final themedSuffixes = isDarkMode
        ? const ['dark', 'light']
        : const ['light', 'dark'];

    for (final key in keys.toSet()) {
      for (final suffix in themedSuffixes) {
        candidates.add('assets/mounts/${key}_$suffix.png');
        candidates.add('assets/mounts/${key}_$suffix.svg');
      }
      candidates.add('assets/mounts/$key.png');
      candidates.add('assets/mounts/$key.svg');
    }

    return candidates;
  }

  static Future<String?> resolveAssetPath({
    required String mountPath,
    String? provider,
    required bool isDarkMode,
  }) async {
    final providerKey = canonicalProviderKey(provider);
    final mountName = mountPath == '/'
        ? 'root'
        : mountPath
            .split('/')
            .where((item) => item.isNotEmpty)
            .last;
    final mountKey = canonicalProviderKey(mountName);
    final candidates = buildAssetCandidates(
      mountPath: mountPath,
      provider: provider,
      isDarkMode: isDarkMode,
    );

    String? matchedAssetPath;
    final candidateStatus = <String>[];
    for (final assetPath in candidates) {
      final exists = await assetExists(assetPath);
      candidateStatus.add('$assetPath=${exists ? 'FOUND' : 'MISS'}');
      if (exists) {
        matchedAssetPath = assetPath;
        break;
      }
    }

    final logKey =
        '${isDarkMode ? 'dark' : 'light'}|$mountPath|${provider ?? ''}|$matchedAssetPath';
    if (_resolutionLogCache.add(logKey)) {
      debugPrint('[MountLogo] mountPath=$mountPath');
      debugPrint('[MountLogo] providerRaw=${provider ?? ''}');
      debugPrint('[MountLogo] providerKey=$providerKey');
      debugPrint('[MountLogo] mountName=$mountName');
      debugPrint('[MountLogo] mountKey=$mountKey');
      debugPrint('[MountLogo] candidates=${candidates.join(', ')}');
      debugPrint('[MountLogo] candidateStatus=${candidateStatus.join(', ')}');
      debugPrint('[MountLogo] matched=${matchedAssetPath ?? 'NONE'}');
    }

    return matchedAssetPath;
  }

  static Future<bool> assetExists(String assetPath) {
    return _assetExistsCache.putIfAbsent(assetPath, () async {
      try {
        await rootBundle.load(assetPath);
        return true;
      } catch (_) {
        return false;
      }
    });
  }
}
