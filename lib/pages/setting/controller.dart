import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/constants/index.dart';
import 'package:xlist/database/entity/index.dart';
import 'package:xlist/services/database_service.dart';
import 'package:xlist/pages/homepage/index.dart';

class SettingController extends GetxController {
  static const double _compactChoiceMenuWidthPhone = 156;
  static const double _compactChoiceMenuWidthTablet = 176;
  final version = ''.obs; // 版本号
  final serverId = Get.find<UserStorage>().serverId.val.obs;
  final serverInfo =
      ServerEntity(url: '', type: 0, username: '', password: '').obs;
  final defaultMountPath = '/'.obs;
  final currentMountPath = '/'.obs;
  final _homepageController = Get.find<HomepageController>();

  // 自动播放
  final isAutoPlay = Get.find<PreferencesStorage>().isAutoPlay.val.obs;

  // 后台播放
  final isBackgroundPlay =
      Get.find<PreferencesStorage>().isBackgroundPlay.val.obs;

  // 硬件解码
  final isHardwareDecode =
      Get.find<PreferencesStorage>().isHardwareDecode.val.obs;

  // 显示预览图
  final isShowPreview = Get.find<PreferencesStorage>().isShowPreview.val.obs;
  final layoutType = Get.find<PreferencesStorage>().layoutType.val.obs;

  // 主题
  final themeModeText = ''.obs;
  final InAppReview inAppReview = InAppReview.instance;

  @override
  void onInit() async {
    super.onInit();

    // 获取当前版本号
    final packageInfo = await PackageInfo.fromPlatform();
    version.value = packageInfo.version;

    // 获取当前服务器信息
    serverInfo.value = (await DatabaseService.to.database.serverDao
            .findServerById(serverId.value)) ??
        ServerEntity(url: '', type: 0, username: '无', password: '');

    // 获取当前主题模式
    final storedThemeMode = Get.find<CommonStorage>().themeMode.val;
    themeModeText.value =
        ThemeModeTextMap[storedThemeMode] ?? ThemeModeTextMap['system']!;

    // 获取当前挂载路径
    defaultMountPath.value =
        Get.find<PreferencesStorage>().getDefaultMountPath(serverId.value);
    currentMountPath.value = _homepageController.currentMountPath.value;
  }

  double get _compactChoiceMenuWidth => CommonUtils.isPad
      ? _compactChoiceMenuWidthTablet
      : _compactChoiceMenuWidthPhone;

  /// 更换主题
  void changeTheme(Rect position, {double menuOffset = 0}) async {
    final currentThemeMode = Get.find<CommonStorage>().themeMode.val;
    final value = await PullDownMenuHelper.show<String>(
      position: position,
      menuOffset: menuOffset,
      width: _compactChoiceMenuWidth,
      accessibilityWidth: _compactChoiceMenuWidth + 32,
      actions: [
        PullDownMenuAction(
          title: '跟随系统',
          value: 'system',
          selected: currentThemeMode == 'system',
        ),
        PullDownMenuAction(
          title: '明亮',
          value: 'light',
          selected: currentThemeMode == 'light',
        ),
        PullDownMenuAction(
          title: '深邃',
          value: 'dark',
          selected: currentThemeMode == 'dark',
        ),
      ],
    );

    if (value != null) {
      Get.changeThemeMode(ThemeModeMap[value] ?? ThemeMode.system);
      themeModeText.value =
          ThemeModeTextMap[value] ?? ThemeModeTextMap['system']!;
      Get.find<CommonStorage>().themeMode.val = value;
      Future.delayed(Duration(milliseconds: 200), () {
        Get.forceAppUpdate();
      });
    }
  }

  String get defaultMountName =>
      _homepageController.mountLabel(defaultMountPath.value);

  String get currentMountName =>
      _homepageController.mountLabel(currentMountPath.value);

  String get layoutTypeText => LayoutType.getText(layoutType.value).tr;

  Future<void> changeDefaultMount(
    Rect position, {
    double menuOffset = 0,
  }) async {
    final path = await _homepageController.selectMountPath(
      position,
      selectedPath: defaultMountPath.value,
      menuOffset: menuOffset,
    );
    if (path == null) return;

    final normalizedPath = _homepageController.normalizeMountPath(path);
    Get.find<PreferencesStorage>()
        .setDefaultMountPath(serverId.value, normalizedPath);
    defaultMountPath.value = normalizedPath;
    _homepageController.defaultMountPath.value = normalizedPath;
  }

  Future<void> changeCurrentMount(
    Rect position, {
    double menuOffset = 0,
  }) async {
    final path = await _homepageController.selectMountPath(
      position,
      selectedPath: currentMountPath.value,
      menuOffset: menuOffset,
    );
    if (path == null) return;

    final normalizedPath = _homepageController.normalizeMountPath(path);
    await _homepageController.switchMount(normalizedPath, refresh: true);
    currentMountPath.value = normalizedPath;
  }

  Future<void> changeLayoutType(Rect position, {double menuOffset = 0}) async {
    final value = await PullDownMenuHelper.show<int>(
      position: position,
      menuOffset: menuOffset,
      width: _compactChoiceMenuWidth,
      accessibilityWidth: _compactChoiceMenuWidth + 32,
      actions: [
        PullDownMenuAction(
          title: 'pull_down_list'.tr,
          value: LayoutType.LIST,
          selected: layoutType.value == LayoutType.LIST,
        ),
        PullDownMenuAction(
          title: 'pull_down_grid'.tr,
          value: LayoutType.GRID,
          selected: layoutType.value == LayoutType.GRID,
        ),
      ],
    );

    if (value == null) return;

    layoutType.value = value;
    Get.find<PreferencesStorage>().layoutType.val = value;
    _homepageController.layoutType.value = value;
  }
}
