import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart' hide Response;
import 'package:easy_refresh/easy_refresh.dart';
import 'package:adaptive_dialog/adaptive_dialog.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/services/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/repositorys/index.dart';
import 'package:xlist/database/entity/index.dart';

class HomepageController extends GetxController {
  static const double _mountMenuLogoSize = 18;
  static const int _pageSize = 100;
  static const double _prefetchOffset = 480;
  final userInfo = UserModel().obs; // 用户信息
  final objects = <ObjectModel>[].obs; // Object 数据
  final rootObjects = <ObjectModel>[].obs; // 根目录挂载点
  final isFirstLoading = true.obs; // 是否是第一次加载
  final serverId = Get.find<UserStorage>().serverId.val.obs;
  final defaultMountPath = '/'.obs;
  final currentMountPath = '/'.obs;
  final currentMountProvider = ''.obs;
  final isMountMenuExpanded = false.obs;
  final showCompactNavTitle = false.obs;
  final sortType = Get.find<PreferencesStorage>().sortType.val.obs; // 排序方式
  final layoutType = Get.find<PreferencesStorage>().layoutType.val.obs; // 布局方式

  // 显示预览图
  final isShowPreview = Get.find<PreferencesStorage>().isShowPreview.val.obs;

  // ScrollController
  final ScrollController scrollController = ScrollController();
  EasyRefreshController easyRefreshController = EasyRefreshController(
    controlFinishRefresh: true,
    controlFinishLoad: true,
  );

  // 目录密码
  String password = '';
  int _currentPage = 1;
  int _totalCount = 0;
  bool _hasMore = false;
  bool _isLoadingMore = false;

  @override
  void onInit() async {
    super.onInit();
    scrollController.addListener(_handleScroll);

    // 获取服务器信息
    final server = await DatabaseService.to.database.serverDao
        .findServerById(serverId.value);
    if (server != null) {
      await loadServer(server);
    }

    // 加载完成
    isFirstLoading.value = false;

    // 绑定进度监听
    DownloadService.to.bindBackgroundIsolate((id, status, progress) {});
  }

  void _handleScroll() {
    final shouldShow =
        scrollController.hasClients && scrollController.offset > 48;
    if (showCompactNavTitle.value != shouldShow) {
      showCompactNavTitle.value = shouldShow;
    }

    if (!scrollController.hasClients || !_hasMore || _isLoadingMore) return;
    final position = scrollController.position;
    if (position.pixels >= position.maxScrollExtent - _prefetchOffset) {
      getObjectList(loadMore: true);
    }
  }

  String normalizeMountPath(String path) {
    if (path.isEmpty || path == '/') return '/';

    var value = path.trim();
    if (!value.startsWith('/')) value = '/$value';
    if (!value.endsWith('/')) value = '$value/';
    return value;
  }

  String mountPathFromObject(ObjectModel object) {
    if ((object.name ?? '').isEmpty) return '/';
    return normalizeMountPath(object.name!);
  }

  String mountLabel(String path) {
    final normalizedPath = normalizeMountPath(path);
    if (normalizedPath == '/') return 'mount_root'.tr;
    final items = normalizedPath.split('/').where((item) => item.isNotEmpty);
    return items.isEmpty ? 'mount_root'.tr : items.last;
  }

  String get homepageTitle {
    final normalizedPath = normalizeMountPath(currentMountPath.value);
    return normalizedPath == '/' ? 'mount_root'.tr : mountLabel(normalizedPath);
  }

  Future<String> getPasswordByPath(String path) async {
    final passwordManager = await DatabaseService.to.database.passwordManagerDao
        .findPasswordManagerByPath(serverId.value, path);
    if (passwordManager != null && passwordManager.isNotEmpty) {
      return passwordManager.last.password;
    }
    return '';
  }

  Future<void> loadRootObjects({bool refresh = false}) async {
    final rootPassword = await getPasswordByPath('/');
    final response = await ObjectRepository.getFullList(
      path: '/',
      password: rootPassword,
      refresh: refresh,
    );

    if (response['code'] == 200) {
      final data = FsListModel.fromJson(response['data']);
      rootObjects.value =
          (data.content ?? []).where((item) => item.isDir == true).toList();
    }
  }

  bool hasMountPath(String path) {
    final normalizedPath = normalizeMountPath(path);
    if (normalizedPath == '/') return true;
    return rootObjects
        .any((item) => mountPathFromObject(item) == normalizedPath);
  }

  String resolveDefaultMountPath() {
    final defaultPath = normalizeMountPath(
      Get.find<PreferencesStorage>().getDefaultMountPath(serverId.value),
    );
    return hasMountPath(defaultPath) ? defaultPath : '/';
  }

  Future<void> loadServer(
    ServerEntity server, {
    bool forceToken = false,
    bool refreshRoot = false,
  }) async {
    await resetUserToken(server, force: forceToken);
    await loadRootObjects(refresh: refreshRoot);
    final resolvedDefaultPath = resolveDefaultMountPath();
    defaultMountPath.value = resolvedDefaultPath;
    await switchMount(resolvedDefaultPath);
  }

  /// 获取对象列表
  Future<void> getObjectList({
    bool refresh = false,
    bool loadMore = false,
  }) async {
    if (loadMore) {
      if (_isLoadingMore || !_hasMore) return;
      _isLoadingMore = true;
    }

    try {
      final response = await ObjectRepository.getList(
        path: currentMountPath.value,
        page: loadMore ? _currentPage + 1 : 1,
        pageSize: _pageSize,
        password: password,
        refresh: !loadMore && refresh,
      );

      // 权限校验
      if (response['code'] == 403) {
        final text = await showTextInputDialog(
          context: Get.context!,
          title: 'detail_dialog_password_title'.tr,
          message: 'detail_dialog_password_message'.tr,
          okLabel: 'confirm'.tr,
          cancelLabel: 'cancel'.tr,
          textFields: [
            DialogTextField(hintText: 'detail_dialog_password_hint'.tr),
          ],
        );
        if (text == null) return;

        // 更新本地数据库密码
        await DatabaseService.to.database.passwordManagerDao
            .insertPasswordManager(PasswordManagerEntity(
                serverId: serverId.value,
                path: currentMountPath.value,
                password: text.first));

        // 重新获取数据
        password = text.first;
        await getObjectList(refresh: refresh);
        return;
      }

      if (response['code'] != 200) {
        throw Exception(response['message']);
      }

      // 格式化数据
      final data = FsListModel.fromJson(response['data']);
      currentMountProvider.value = data.provider ?? '';
      final pageItems = data.content ?? <ObjectModel>[];
      final mergedItems = loadMore
          ? <ObjectModel>[...objects, ...pageItems]
          : <ObjectModel>[...pageItems];

      // 排序
      final list = CommonUtils.sortObjectList(mergedItems, sortType.value);
      _currentPage = loadMore ? _currentPage + 1 : 1;
      _totalCount = data.total ?? list.length;
      _hasMore = list.length < _totalCount && pageItems.isNotEmpty;

      objects.clear(); // 清空数据
      objects.addAll(list);
      objects.refresh(); // 刷新数据

      if (loadMore) {
        easyRefreshController.finishLoad(
          _hasMore ? IndicatorResult.success : IndicatorResult.noMore,
        );
      } else {
        easyRefreshController.resetFooter();
        _schedulePrefetchIfNeeded();
      }
    } catch (e) {
      if (loadMore) {
        easyRefreshController.finishLoad(IndicatorResult.fail);
      }
    } finally {
      if (loadMore) {
        _isLoadingMore = false;
      }
    }
  }

  Future<void> switchMount(String path, {bool refresh = false}) async {
    currentMountPath.value = normalizeMountPath(path);
    password = await getPasswordByPath(currentMountPath.value);
    await getObjectList(refresh: refresh);
  }

  Future<void> loadNextPage() async {
    await getObjectList(loadMore: true);
  }

  void _schedulePrefetchIfNeeded() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scrollController.hasClients || !_hasMore || _isLoadingMore) return;
      if (scrollController.position.maxScrollExtent <= 0) {
        getObjectList(loadMore: true);
      }
    });
  }

  Future<String?> selectMountPath(
    Rect position, {
    String? selectedPath,
    double menuOffset = 0,
  }) async {
    if (serverId.value == 0) {
      SmartDialog.showToast('homepage_empty_server_title'.tr);
      return null;
    }

    if (rootObjects.isEmpty) {
      await loadRootObjects(refresh: true);
    }

    final normalizedSelectedPath = normalizeMountPath(
      selectedPath ?? currentMountPath.value,
    );
    final isDarkMode = Get.isDarkMode;
    final rootAssetPath = await MountLogoHelper.resolveAssetPath(
      mountPath: '/',
      provider: currentMountProvider.value,
      isDarkMode: isDarkMode,
    );
    final mountLogoEntries = await Future.wait(
      rootObjects.map((item) async {
        final path = mountPathFromObject(item);
        final assetPath = await MountLogoHelper.resolveAssetPath(
          mountPath: path,
          provider: item.provider,
          isDarkMode: isDarkMode,
        );
        return MapEntry(path, assetPath);
      }),
    );
    final mountLogoMap = Map<String, String?>.fromEntries(mountLogoEntries);
    final actions = <PullDownMenuAction<String>>[
      PullDownMenuAction(
        title: mountLabel('/'),
        value: '/',
        selected: normalizedSelectedPath == '/',
        iconWidget: _buildMountMenuLogo(rootAssetPath),
      ),
      ...rootObjects.map(
        (item) {
          final path = mountPathFromObject(item);
          return PullDownMenuAction<String>(
            title: mountLabel(path),
            value: path,
            selected: path == normalizedSelectedPath,
            iconWidget: _buildMountMenuLogo(mountLogoMap[path]),
          );
        },
      ),
    ];

    return await PullDownMenuHelper.show<String>(
      position: position,
      actions: actions,
      menuOffset: menuOffset,
    );
  }

  Widget? _buildMountMenuLogo(String? assetPath) {
    if (assetPath == null) return null;

    final logo = assetPath.endsWith('.svg')
        ? SvgPicture.asset(
            assetPath,
            width: _mountMenuLogoSize,
            height: _mountMenuLogoSize,
            fit: BoxFit.contain,
          )
        : Image.asset(
            assetPath,
            width: _mountMenuLogoSize,
            height: _mountMenuLogoSize,
            fit: BoxFit.contain,
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        width: _mountMenuLogoSize,
        height: _mountMenuLogoSize,
        child: logo,
      ),
    );
  }

  Future<void> changeCurrentMount(
    Rect position, {
    double menuOffset = 0,
  }) async {
    final path = await selectMountPath(
      position,
      menuOffset: menuOffset,
    );
    if (path == null) return;
    await switchMount(path, refresh: true);
  }

  /// 重置用户 token
  /// 用于切换服务器后，重置用户 token
  /// [server] 服务器信息
  /// [force] 是否强制刷新
  Future<UserModel> resetUserToken(
    ServerEntity server, {
    bool force = false,
  }) async {
    try {
      userInfo.value = await UserRepository.me();
    } catch (e) {}

    // 如果可以获取到用户信息, 不需要重新获取 token
    final userId = Get.find<UserStorage>().id.val;
    if (userInfo.value.id != null &&
        userInfo.value.id.toString() == userId &&
        !force) {
      return userInfo.value;
    }

    String token = '';
    UserModel _userInfo = UserModel();
    try {
      Response response = await Repository.post(
        '${server.url}/api/auth/login',
        data: {'username': server.username, 'password': server.password},
      );

      // 2FA 验证
      if (response.data['code'] == 402) {
        SmartDialog.dismiss();
        final data = await showTextInputDialog(
          context: Get.context!,
          title: 'add_server_dialog_2fa_title'.tr,
          okLabel: 'confirm'.tr,
          cancelLabel: 'cancel'.tr,
          textFields: [
            DialogTextField(hintText: 'add_server_dialog_2fa_hint'.tr),
          ],
        );
        if (data == null || data.isEmpty) return _userInfo;
        if (data.first.isEmpty) return _userInfo;

        // 重新获取 token
        response = await Repository.post(
          '${server.url}/api/auth/login',
          data: {
            'username': server.username,
            'password': server.password,
            'otp_code': data.first
          },
        );
      }

      if (response.data['code'] != 200) {
        throw Exception(response.data['message']);
      }

      token = response.data['data']['token'];
    } catch (e) {}

    // 更新 token
    Get.find<UserStorage>().token.val = token;

    // 获取用户信息
    try {
      _userInfo = await UserRepository.me();
      Get.find<UserStorage>().id.val = userInfo.value.id.toString();
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }

    // 更新用户信息
    if (_userInfo.id != null) userInfo.value = _userInfo;
    return _userInfo;
  }

  @override
  void onClose() {
    scrollController.removeListener(_handleScroll);
    scrollController.dispose();
    super.onClose();

    // 解绑进度监听
    DownloadService.to.unbindBackgroundIsolate();
  }
}
