import 'package:get/get.dart';
import 'package:jiffy/jiffy.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:xlist/helper/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/common/index.dart';
import 'package:xlist/constants/index.dart';

class ObjectGridItem extends StatefulWidget {
  final ObjectModel object;
  final bool isShowPreview;
  final String parentPath;
  final int crossAxisCount;

  const ObjectGridItem({
    Key? key,
    required this.object,
    required this.isShowPreview,
    required this.parentPath,
    required this.crossAxisCount,
  }) : super(key: key);

  @override
  _ObjectGridItemState createState() => _ObjectGridItemState();
}

class _ObjectGridItemState extends State<ObjectGridItem>
    with AutomaticKeepAliveClientMixin {
  ObjectModel get object => widget.object;
  bool get _isRootMountFolder =>
      widget.parentPath == '/' && object.isDir == true;
  String get _displayName => _buildBalancedDisplayName(object.name ?? '');

  Color get _metaColor =>
      Get.isDarkMode ? const Color(0xFF9EA8B5) : const Color(0xFF6B7280);

  String? get _previewUrl {
    if (PreviewHelper.isImage(object.name ?? '') &&
        object.rawUrl != null &&
        object.rawUrl!.isNotEmpty) {
      return object.rawUrl;
    }
    if (object.thumb != null && object.thumb!.isNotEmpty) {
      return object.thumb;
    }
    return null;
  }

  String get _visualKey =>
      FileType.getVisualKey(object.type ?? 0, object.name ?? '');

  Color get _accentColor {
    switch (_visualKey) {
      case 'folder':
        return CommonUtils.folderColor;
      case 'image':
        return const Color(0xFF2D9CDB);
      case 'video':
        return const Color(0xFFFF7A45);
      case 'audio':
        return const Color(0xFF8E5CF6);
      case 'pdf':
        return const Color(0xFFE74C3C);
      case 'word':
        return const Color(0xFF2F6FED);
      case 'excel':
        return const Color(0xFF27AE60);
      case 'powerpoint':
        return const Color(0xFFF2994A);
      case 'text':
        return const Color(0xFF6C7A89);
      case 'code':
        return const Color(0xFF3D5AFE);
      case 'archive':
        return const Color(0xFF8D6E63);
      case 'app':
        return const Color(0xFF16A085);
      default:
        return Get.theme.primaryColor;
    }
  }

  bool _isUpperCase(String char) =>
      char.toUpperCase() == char && char.toLowerCase() != char;

  bool _isLowerCase(String char) =>
      char.toLowerCase() == char && char.toUpperCase() != char;

  bool _isDigit(String char) => RegExp(r'\d').hasMatch(char);

  bool _isSeparator(String char) => RegExp(r'[\s._-]').hasMatch(char);

  bool _isCjk(String char) => RegExp(r'[\u3400-\u9FFF]').hasMatch(char);

  bool _isVowel(String char) => 'aeiouAEIOU'.contains(char);

  bool _isPreferredBoundary(String name, int index) {
    if (index <= 0 || index >= name.length) return false;

    final prev = name[index - 1];
    final current = name[index];
    final next = index + 1 < name.length ? name[index + 1] : '';

    if (_isSeparator(prev) || _isSeparator(current)) {
      return true;
    }
    if (_isUpperCase(current) && (_isLowerCase(prev) || _isDigit(prev))) {
      return true;
    }
    if (_isUpperCase(prev) &&
        _isUpperCase(current) &&
        next.isNotEmpty &&
        _isLowerCase(next)) {
      return true;
    }
    if ((_isDigit(prev) && !_isDigit(current)) ||
        (!_isDigit(prev) && _isDigit(current))) {
      return true;
    }
    if (_isCjk(prev) != _isCjk(current)) {
      return true;
    }
    return false;
  }

  bool _containsEnglishLetters(String name) =>
      RegExp(r'[A-Za-z]').hasMatch(name);

  int _splitScore(String name, int index, double midpoint, int lineLimit) {
    final prev = name[index - 1];
    final current = name[index];
    final next = index + 1 < name.length ? name[index + 1] : '';
    final firstLen = index;
    final secondLen = name.length - index;
    var score = (firstLen - secondLen).abs() * 10;

    if (_isSeparator(prev) || _isSeparator(current)) {
      score -= 24;
    } else if (_isUpperCase(current) &&
        (_isLowerCase(prev) || _isDigit(prev))) {
      score -= 20;
    } else if (_isUpperCase(prev) &&
        _isUpperCase(current) &&
        next.isNotEmpty &&
        _isLowerCase(next)) {
      score -= 18;
    } else if ((_isDigit(prev) && !_isDigit(current)) ||
        (!_isDigit(prev) && _isDigit(current))) {
      score -= 10;
    } else if (_isCjk(prev) != _isCjk(current)) {
      score -= 8;
    } else if (_isLowerCase(prev) && _isLowerCase(current)) {
      if (_isVowel(current)) {
        score += 28;
      } else if (_isVowel(prev)) {
        score += 16;
      } else {
        score += 6;
      }
    }

    if (firstLen < 2 || secondLen < 2) {
      score += 80;
    }

    if (index > lineLimit + 1) {
      score += (index - lineLimit - 1) * 12;
    }

    return score;
  }

  int _preferredSplitIndex(String name, int lineLimit) {
    if (name.length <= 1) return name.length;

    final midpoint = name.length / 2;
    final preferredIndexes = <int>[];
    for (int i = 1; i < name.length; i++) {
      if (_isPreferredBoundary(name, i)) {
        preferredIndexes.add(i);
      }
    }

    final candidates = preferredIndexes.isNotEmpty
        ? preferredIndexes
        : List<int>.generate(name.length - 1, (i) => i + 1);

    var bestIndex = candidates.first;
    var bestScore = _splitScore(name, bestIndex, midpoint, lineLimit);

    for (final i in candidates.skip(1)) {
      final score = _splitScore(name, i, midpoint, lineLimit);
      if (score < bestScore) {
        bestScore = score;
        bestIndex = i;
      }
    }

    return bestIndex;
  }

  String _buildBalancedDisplayName(String name) {
    if (name.isEmpty) return name;

    final lineLimit = CommonUtils.isPad
        ? (widget.crossAxisCount >= 9
            ? 10
            : widget.crossAxisCount >= 7
                ? 11
                : widget.crossAxisCount >= 5
                    ? 13
                    : 18)
        : (widget.crossAxisCount >= 3 ? 11 : 12);

    if (name.length <= lineLimit) {
      return name;
    }

    final splitIndex = _preferredSplitIndex(name, lineLimit);
    final firstLine = name.substring(0, splitIndex).trim();
    var secondLine = name.substring(splitIndex).trim();

    final secondLineLimit = CommonUtils.isPad
        ? (widget.crossAxisCount >= 7 ? 10 : 12)
        : (widget.crossAxisCount >= 3 ? 11 : 12);

    if (secondLine.length > secondLineLimit) {
      final visibleCount = secondLineLimit > 1 ? secondLineLimit - 1 : 1;

      if (_containsEnglishLetters(secondLine)) {
        var cutIndex = visibleCount;
        for (int i = 1; i <= visibleCount && i < secondLine.length; i++) {
          if (_isPreferredBoundary(secondLine, i)) {
            cutIndex = i;
          }
        }
        secondLine = '${secondLine.substring(0, cutIndex).trim()}…';
      } else {
        secondLine = '${secondLine.substring(0, visibleCount).trim()}…';
      }
    }

    return '$firstLine\n$secondLine';
  }

  double get _iconSize {
    if (widget.crossAxisCount >= 9) {
      return CommonUtils.isPad ? 62.0 : 138.sp;
    }
    if (widget.crossAxisCount >= 7) {
      return CommonUtils.isPad ? 76.0 : 138.sp;
    }
    if (widget.crossAxisCount >= 4) {
      return CommonUtils.isPad ? 118.0 : 138.sp;
    }
    if (widget.crossAxisCount == 3) {
      return CommonUtils.isPad ? 138.0 : 174.sp;
    }
    return CommonUtils.isPad ? 186.0 : 292.sp;
  }

  double get _mountLogoSize {
    if (widget.crossAxisCount >= 9) {
      return CommonUtils.isPad ? 64.0 : 138.sp;
    }
    if (widget.crossAxisCount >= 7) {
      return CommonUtils.isPad ? 78.0 : 138.sp;
    }
    if (widget.crossAxisCount >= 4) {
      return CommonUtils.isPad ? 108.0 : 128.sp;
    }
    if (widget.crossAxisCount == 3) {
      return CommonUtils.isPad ? 126.0 : 164.sp;
    }
    return CommonUtils.isPad ? 168.0 : 268.sp;
  }

  Widget _buildMountLogo(String assetPath) {
    return Center(
      child: assetPath.endsWith('.svg')
          ? SvgPicture.asset(
              assetPath,
              width: _mountLogoSize,
              height: _mountLogoSize,
              fit: BoxFit.contain,
            )
          : Image.asset(
              assetPath,
              width: _mountLogoSize,
              height: _mountLogoSize,
              fit: BoxFit.contain,
            ),
    );
  }

  Widget _buildPreviewIcon() {
    final previewInset = CommonUtils.isPad ? 8.0 : 6.r;
    final previewBottomGap = CommonUtils.isPad ? 12.0 : 10.h;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        previewInset,
        previewInset,
        previewInset,
        previewInset + previewBottomGap,
      ),
      child: FractionallySizedBox(
        widthFactor: 0.97,
        heightFactor: 0.93,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(CommonUtils.isPad ? 8.0 : 8.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: _previewUrl!,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.medium,
                fadeInDuration: Duration.zero,
                fadeOutDuration: Duration.zero,
                placeholder: (context, url) =>
                    const CupertinoActivityIndicator(),
                errorWidget: (context, url, error) => Icon(
                  FileType.getIcon(object.type ?? 0, object.name ?? ''),
                  size: _iconSize,
                  color: _accentColor,
                ),
              ),
              if (PreviewHelper.isVideo(object.name ?? ''))
                Align(
                  alignment: Alignment.bottomRight,
                  child: Container(
                    margin: EdgeInsets.all(CommonUtils.isPad ? 6 : 5.r),
                    padding: EdgeInsets.all(CommonUtils.isPad ? 5 : 4.r),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius:
                          BorderRadius.circular(CommonUtils.isPad ? 10 : 10.r),
                    ),
                    child: Icon(
                      CupertinoIcons.video_camera_solid,
                      size: CommonUtils.isPad ? 18 : 15.sp,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultIcon() {
    return Center(
      child: Icon(
        FileType.getIcon(object.type ?? 0, object.name ?? ''),
        size: _iconSize,
        color: _accentColor,
      ),
    );
  }

  Widget _buildIcon() {
    if (_isRootMountFolder) {
      return FutureBuilder<String?>(
        future: MountLogoHelper.resolveAssetPath(
          mountPath: '/${object.name ?? ''}/',
          provider: object.provider,
          isDarkMode: Get.isDarkMode,
        ),
        builder: (context, snapshot) {
          final assetPath = snapshot.data;
          if (assetPath != null) {
            return _buildMountLogo(assetPath);
          }
          return _buildDefaultIcon();
        },
      );
    }

    if (widget.isShowPreview && _previewUrl != null) {
      return _buildPreviewIcon();
    }

    return _buildDefaultIcon();
  }

  Widget _buildMetaLine(String text) {
    if (text.isEmpty) {
      return SizedBox(height: CommonUtils.isPad ? 12 : 10.h);
    }

    return Text(
      text,
      maxLines: 1,
      textAlign: TextAlign.center,
      overflow: TextOverflow.ellipsis,
      style: Get.textTheme.bodySmall?.copyWith(color: _metaColor, height: 1.05),
    );
  }

  Widget _buildTitleAndMeta() {
    final modified = object.modified == null
        ? ''
        : Jiffy.parseFromDateTime(object.modified!)
            .format(pattern: 'yyyy/MM/dd');
    final sizeText = object.isDir!
        ? 'directory'.tr
        : CommonUtils.formatFileSize(object.size!);
    final titleStyle = Get.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      height: CommonUtils.isPad ? 1.0 : 1.08,
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(
          _displayName,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        SizedBox(height: CommonUtils.isPad ? 4 : 3.h),
        _buildMetaLine(sizeText),
        SizedBox(height: CommonUtils.isPad ? 2 : 2.h),
        _buildMetaLine(modified),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final contentWidth = constraints.maxWidth *
              (CommonUtils.isPad
                  ? (widget.crossAxisCount >= 7 ? 0.88 : 0.9)
                  : 0.92);

          return Container(
            color: Colors.transparent,
            child: Column(
              children: [
                Expanded(
                  flex: widget.crossAxisCount >= 3 ? 14 : 15,
                  child: SizedBox(
                    width: double.infinity,
                    child: Center(
                      child: SizedBox(
                        width: contentWidth,
                        height: contentWidth,
                        child: _buildIcon(),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: CommonUtils.isPad ? 2 : 2.h),
                Expanded(
                  flex: widget.crossAxisCount >= 3 ? 13 : 10,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: contentWidth,
                      child: _buildTitleAndMeta(),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  bool get wantKeepAlive => false;
}
