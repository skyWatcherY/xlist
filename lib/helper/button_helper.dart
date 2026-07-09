import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:pull_down_button/pull_down_button.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/constants/index.dart';
import 'package:xlist/routes/app_pages.dart';

class ButtonHelper {
  static Widget _menuIcon(IconData icon) {
    return Icon(
      icon,
      color: Get.theme.primaryColor,
      size: CommonUtils.isPad ? 20 : 22,
    );
  }

  /// 创建一个默认的按钮
  /// [text] 按钮文本
  /// [onPressed] 按钮点击事件
  /// [backgroundColor] 按钮背景颜色
  static createElevatedButton(
    String text, {
    required Function? onPressed,
    Color? backgroundColor,
    double? borderRadius,
  }) {
    return ElevatedButton(
      child: Text(
        text,
        style: Get.textTheme.titleMedium?.copyWith(
          color: Colors.white,
        ),
      ),
      style: ElevatedButton.styleFrom(
        elevation: 0,
        splashFactory: NoSplash.splashFactory,
        backgroundColor: backgroundColor ?? Get.theme.primaryColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius ?? 30.r),
        ),
        minimumSize: const Size.fromHeight(50),
      ),
      onPressed: onPressed as void Function()?,
    );
  }

  /// 构建下拉按钮
  static Widget createPullDownButton({
    required dynamic controller,
    required String path,
    required String source,
    required String pageTag,
    bool includeSettings = true,
  }) {
    List<PullDownMenuEntry> items = [];

    // 上传
    if (controller.userInfo.value.permission != null &&
        PermissionHelper.canWrite(controller.userInfo.value)) {
      items.addAll([
        PullDownMenuItem(
          title: 'pull_down_new_file'.tr,
          iconWidget: _menuIcon(Icons.note_add_rounded),
          onTap: () => ObjectHelper.createFile(
            path: path,
            source: source,
            pageTag: pageTag,
            password: controller.password,
          ),
        ),
        PullDownMenuItem(
          title: 'pull_down_new_folder'.tr,
          iconWidget: _menuIcon(Icons.create_new_folder_rounded),
          onTap: () => ObjectHelper.mkdir(
            path: path,
            source: source,
            pageTag: pageTag,
          ),
        ),
        PullDownMenuDivider.large(),
        PullDownMenuItem(
          title: 'pull_down_upload_file'.tr,
          iconWidget: _menuIcon(Icons.upload_file_rounded),
          onTap: () => ObjectHelper.uploadFile(
            path: path,
            source: source,
            pageTag: pageTag,
            password: controller.password,
          ),
        ),
        PullDownMenuItem(
          title: 'pull_down_upload_image'.tr,
          iconWidget: _menuIcon(Icons.add_photo_alternate_rounded),
          onTap: () => ObjectHelper.upload(
            type: FileType.IMAGE,
            path: path,
            source: source,
            pageTag: pageTag,
            password: controller.password,
          ),
        ),
        PullDownMenuItem(
          title: 'pull_down_upload_video'.tr,
          iconWidget: _menuIcon(Icons.video_call_rounded),
          onTap: () => ObjectHelper.upload(
            type: FileType.VIDEO,
            path: path,
            source: source,
            pageTag: pageTag,
            password: controller.password,
          ),
        ),
        PullDownMenuDivider.large(),
      ]);
    }

    // 刷新
    items.add(PullDownMenuItem(
      title: 'pull_down_refresh'.tr,
      iconWidget: _menuIcon(Icons.refresh_rounded),
      onTap: () async => await controller.getObjectList(),
    ));

    // 强制刷新, 只有有可写权限的用户才能看到
    if (controller.userInfo.value.permission != null &&
        PermissionHelper.canWrite(controller.userInfo.value)) {
      items.add(PullDownMenuItem(
        title: 'pull_down_force_refresh'.tr,
        iconWidget: _menuIcon(Icons.sync_rounded),
        onTap: () async => await controller.getObjectList(refresh: true),
      ));
    }

    // 布局方式
    final layoutType = controller.layoutType.value;

    // 布局
    items.addAll([
      PullDownMenuDivider.large(),
      PullDownMenuItem(
        title: 'pull_down_list'.tr,
        iconWidget: _menuIcon(
          layoutType == LayoutType.LIST
              ? Icons.check_rounded
              : Icons.view_list_rounded,
        ),
        onTap: () async {
          controller.layoutType.value = LayoutType.LIST;
          Get.find<PreferencesStorage>().layoutType.val = LayoutType.LIST;
        },
      ),
      PullDownMenuItem(
        title: 'pull_down_grid'.tr,
        iconWidget: _menuIcon(
          layoutType == LayoutType.GRID
              ? Icons.check_rounded
              : Icons.grid_view_rounded,
        ),
        onTap: () async {
          controller.layoutType.value = LayoutType.GRID;
          Get.find<PreferencesStorage>().layoutType.val = LayoutType.GRID;
        },
      ),
    ]);

    // 目前选择的排序方式
    final sortType = controller.sortType.value;

    // 排序
    items.addAll([
      PullDownMenuDivider.large(),
      PullDownMenuItem(
        title: 'pull_down_time'.tr,
        iconWidget: [0, 1].contains(sortType)
            ? _menuIcon(
                sortType == 0
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
              )
            : _menuIcon(Icons.schedule_rounded),
        onTap: () async {
          sortType == 0
              ? controller.sortType.value = 1
              : controller.sortType.value = 0;
          Get.find<PreferencesStorage>().sortType.val =
              controller.sortType.value;
          await controller.getObjectList();
        },
      ),
      PullDownMenuItem(
        title: 'pull_down_name'.tr,
        iconWidget: [2, 3].contains(sortType)
            ? _menuIcon(
                sortType == 2
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
              )
            : _menuIcon(Icons.sort_by_alpha_rounded),
        onTap: () async {
          sortType == 3
              ? controller.sortType.value = 2
              : controller.sortType.value = 3;
          Get.find<PreferencesStorage>().sortType.val =
              controller.sortType.value;
          await controller.getObjectList();
        },
      ),
    ]);

    if (includeSettings) {
      items.addAll([
        PullDownMenuDivider.large(),
        PullDownMenuItem(
          title: 'setting'.tr,
          iconWidget: _menuIcon(Icons.settings_rounded),
          tapHandler: PullDownMenuItem.delayedTapHandler,
          onTap: () => Get.toNamed(Routes.SETTING),
        ),
      ]);
    }

    return PullDownButton(
      routeTheme: PullDownMenuRouteTheme(
        width: CommonUtils.actionMenuWidth(Get.context!),
        accessibilityWidth:
            CommonUtils.actionMenuAccessibilityWidth(Get.context!),
      ),
      itemBuilder: (context) => items,
      buttonBuilder: (context, showMenu) => CupertinoButton(
        onPressed: showMenu,
        padding: EdgeInsets.zero,
        alignment: Alignment.centerRight,
        child: Icon(
          CupertinoIcons.ellipsis_circle,
          size: CommonUtils.navIconSize,
        ),
      ),
    );
  }
}
