import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/models/index.dart';
import 'package:xlist/services/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/constants/index.dart';
import 'package:xlist/repositorys/index.dart';
import 'package:xlist/pages/homepage/index.dart';

class ImagePreviewController extends GetxController {
  final imageUrls = <String>[].obs;
  final imageHeaders = <String, String>{}.obs;
  final userInfo = UserModel().obs; // 用户信息
  final serverUrl = Get.find<UserStorage>().serverUrl.val;
  final _loadingIndexes = <int>{};

  // 获取参数
  final String path = Get.arguments['path'] ?? '';
  final String name = Get.arguments['name'] ?? '';
  final int initialIndexArg = Get.arguments['initialIndex'] ?? -1;
  final ObjectModel? currentObjectArg = Get.arguments['object'];
  List<ObjectModel> objects = Get.arguments['objects'] ?? [];

  // 图片控制器
  final currentIndex = 0.obs;
  final isDragUpdate = false.obs;
  late PageController pageController;

  @override
  void onInit() async {
    super.onInit();

    // 过滤非图片
    objects = objects.where((o) => PreviewHelper.isImage(o.name!)).toList();

    // 初始化图片控制器
    final resolvedIndex =
        initialIndexArg >= 0 && initialIndexArg < objects.length
            ? initialIndexArg
            : objects.indexWhere((e) => e.name == name);
    currentIndex.value = resolvedIndex >= 0 ? resolvedIndex : 0;
    pageController = PageController(initialPage: currentIndex.value);
    _jumpToCurrentPage();

    // 尽量复用已存在的用户信息，避免进入预览时再阻塞请求一次 /me
    if (Get.isRegistered<HomepageController>() &&
        Get.find<HomepageController>().userInfo.value.id != null) {
      userInfo.value = Get.find<HomepageController>().userInfo.value;
    } else {
      userInfo.value = await UserRepository.me();
    }

    final currentObject = currentObjectArg ??
        (objects.isNotEmpty ? objects[currentIndex.value] : null);
    if (currentObject == null) return;

    imageUrls.value = List<String>.filled(objects.length, '');
    await ensureImageUrl(currentIndex.value);
    _warmupAround(currentIndex.value);

    // 加入最近浏览
    await CommonUtils.addRecent(currentObject, path, name);
  }

  void _jumpToCurrentPage() {
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (pageController.hasClients) {
        pageController.jumpToPage(currentIndex.value);
      }
    });
  }

  /// 页面切换
  /// [index] 当前页面索引
  void onPageChanged(int index) {
    currentIndex.value = index;
    ensureImageUrl(index);
    _warmupAround(index);
  }

  Future<void> ensureImageUrl(int index) async {
    if (index < 0 || index >= objects.length) return;
    if (_loadingIndexes.contains(index)) return;
    if (imageUrls[index].isNotEmpty) {
      imageHeaders.value =
          DriverHelper.getHeaders(objects[index].provider, imageUrls[index]);
      return;
    }

    _loadingIndexes.add(index);
    try {
      final detail =
          await ObjectRepository.get(path: '${path}${objects[index].name}');
      objects[index] = detail;

      final resolvedUrl = (detail.rawUrl != null && detail.rawUrl!.isNotEmpty)
          ? detail.rawUrl!
          : CommonUtils.getDownloadLink(
              path,
              object: detail,
              userInfo: userInfo.value,
            );

      imageUrls[index] = resolvedUrl;
      imageHeaders.value =
          DriverHelper.getHeaders(detail.provider, resolvedUrl);
      imageUrls.refresh();
    } finally {
      _loadingIndexes.remove(index);
    }
  }

  void _warmupAround(int index) {
    for (final target in [index - 1, index + 1]) {
      if (target < 0 || target >= objects.length) continue;
      ensureImageUrl(target);
    }
  }

  /// 显示更多操作
  void moreActionSheet(Rect position) async {
    final value = await PullDownMenuHelper.show<String>(
      position: position,
      actions: [
        PullDownMenuAction(title: 'pull_down_copy_link'.tr, value: 'copy'),
        PullDownMenuAction(title: 'pull_down_save_image'.tr, value: 'save'),
      ],
    );
    if (value == null) return;
    if (value == 'save') await saveImage();
    if (value == 'copy') copyLink();
  }

  /// 复制链接
  void copyLink() {
    Clipboard.setData(ClipboardData(
      text: CommonUtils.getDownloadLink(
        path,
        object: objects[currentIndex.value],
        userInfo: userInfo.value,
      ),
    ));
    SmartDialog.showToast('toast_copy_success'.tr);
  }

  /// 保存图片
  Future<void> saveImage() async {
    try {
      SmartDialog.showLoading();
      final response = await DioService.to.dio.get(
        imageUrls[currentIndex.value],
        options: Options(
          responseType: ResponseType.bytes,
          headers: imageHeaders,
        ),
      );

      final result = await ImageGallerySaver.saveImage(
        Uint8List.fromList(response.data),
      );

      SmartDialog.dismiss();
      if (result['isSuccess'] == false) throw 'toast_save_image_fail'.tr;
      SmartDialog.showToast('toast_save_success'.tr);
    } catch (e) {}
  }
}
