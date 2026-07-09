import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/routes/app_pages.dart';
import 'package:xlist/pages/setting/index.dart';
import 'package:xlist/pages/homepage/index.dart';

class SettingPage extends GetView<SettingController> {
  const SettingPage({Key? key}) : super(key: key);

  // NavigationBar
  CupertinoNavigationBar _buildNavigationBar() {
    return CupertinoNavigationBar(
      backgroundColor: CommonUtils.backgroundColor,
      border: Border.all(width: 0, color: Colors.transparent),
      leading: CupertinoButton(
        padding: EdgeInsets.zero,
        alignment: Alignment.centerLeft,
        child: FaIcon(FontAwesomeIcons.xmark, size: CommonUtils.navIconSize),
        onPressed: () => Get.back(),
      ),
      middle: Text('setting'.tr),
    );
  }

  /// ListTile
  /// [title] 标题
  /// [icon] 图标
  /// [onTap] 点击事件
  /// [additionalInfo] 附加信息
  Widget _buildListTile({
    Key? tileKey,
    required String title,
    required Object icon,
    double? iconSize,
    Color? iconColor,
    Function()? onTap,
    Widget trailing = const CupertinoListTileChevron(),
    String additionalInfo = '',
  }) {
    return CupertinoListTile(
      key: tileKey,
      title: Row(
        children: [
          Text(title, style: Get.textTheme.bodyLarge),
          SizedBox(width: 10),
        ],
      ),
      padding: EdgeInsets.only(left: 15, right: 10),
      leading: icon is FaIconData
          ? FaIcon(
              icon,
              size: iconSize ?? CommonUtils.navIconSize,
              color: iconColor ?? Get.theme.primaryColor,
            )
          : Icon(
              icon as IconData,
              size: iconSize ?? CommonUtils.navIconSize,
              color: iconColor ?? Get.theme.primaryColor,
            ),
      leadingToTitle: 5,
      additionalInfo: additionalInfo.isEmpty
          ? SizedBox()
          : ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: CommonUtils.isPad ? 180 : 220.w,
              ),
              child: Container(
                alignment: Alignment.centerRight,
                child: Text(
                  additionalInfo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Get.textTheme.bodyLarge?.copyWith(color: Colors.grey),
                ),
              )),
      trailing: trailing,
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final defaultMountKey = GlobalKey();
    final currentMountKey = GlobalKey();
    final themeKey = GlobalKey();
    final layoutKey = GlobalKey();

    // 通用高级功能列表项
    final favorite = [
      _buildListTile(
        title: 'favorite'.tr,
        icon: FontAwesomeIcons.star,
        onTap: () => Get.toNamed(Routes.SETTING_FAVORITE),
      ),
    ];

    final recent = [
      _buildListTile(
        title: 'recent'.tr,
        icon: FontAwesomeIcons.clockRotateLeft,
        onTap: () => Get.toNamed(Routes.SETTING_RECENT),
      ),
    ];

    final mediaPreview = [
      _buildListTile(
        title: 'setting_preview_image'.tr,
        icon: FontAwesomeIcons.images,
        trailing: Obx(
          () => CupertinoSwitch(
            value: controller.isShowPreview.value,
            onChanged: (value) {
              controller.isShowPreview.value = value;
              Get.find<PreferencesStorage>().isShowPreview.val = value;
              Get.find<HomepageController>().isShowPreview.value = value;
            },
          ),
        ),
      ),
    ];

    return CupertinoPageScaffold(
      navigationBar: _buildNavigationBar(),
      backgroundColor: CommonUtils.backgroundColor,
      child: Container(
        height: Get.height,
        padding: EdgeInsets.only(bottom: 20.h),
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          child: Column(
            children: [
              Obx(
                () => CupertinoListSection.insetGrouped(
                  backgroundColor: CommonUtils.backgroundColor,
                  dividerMargin: 20,
                  additionalDividerMargin: 30,
                  header: Container(
                    padding: EdgeInsets.only(left: 15),
                    alignment: Alignment.centerLeft,
                    child: Text('general'.tr, style: Get.textTheme.bodySmall),
                  ),
                  children: [
                    _buildListTile(
                      title: 'server'.tr,
                      icon: FontAwesomeIcons.cloud,
                      additionalInfo: controller.serverInfo.value.username,
                      onTap: () => Get.toNamed(Routes.SETTING_SERVER),
                    ),
                    _buildListTile(
                      tileKey: defaultMountKey,
                      title: 'setting_default_mount'.tr,
                      icon: FontAwesomeIcons.hardDrive,
                      additionalInfo: controller.defaultMountName,
                      onTap: () => controller.changeDefaultMount(
                        PullDownMenuHelper.rectFromKeyBottomRight(
                          defaultMountKey,
                          inset: 8,
                          dy: -1,
                        ),
                        menuOffset: 0,
                      ),
                    ),
                    _buildListTile(
                      tileKey: currentMountKey,
                      title: 'setting_current_mount'.tr,
                      icon: FontAwesomeIcons.rightLeft,
                      additionalInfo: controller.currentMountName,
                      onTap: () => controller.changeCurrentMount(
                        PullDownMenuHelper.rectFromKeyBottomRight(
                          currentMountKey,
                          inset: 8,
                          dy: -1,
                        ),
                        menuOffset: 0,
                      ),
                    ),
                    _buildListTile(
                      tileKey: themeKey,
                      title: 'setting_theme'.tr,
                      icon: FontAwesomeIcons.palette,
                      additionalInfo: controller.themeModeText.value,
                      onTap: () => controller.changeTheme(
                        PullDownMenuHelper.rectFromKeyBottomRight(
                          themeKey,
                          inset: 8,
                          dy: -1,
                        ),
                        menuOffset: 0,
                      ),
                    ),
                    _buildListTile(
                      tileKey: layoutKey,
                      title: 'setting_layout'.tr,
                      icon: FontAwesomeIcons.tableCellsLarge,
                      additionalInfo: controller.layoutTypeText,
                      onTap: () => controller.changeLayoutType(
                        PullDownMenuHelper.rectFromKeyBottomRight(
                          layoutKey,
                          inset: 8,
                          dy: -1,
                        ),
                        menuOffset: 0,
                      ),
                    ),
                    ...favorite,
                    ...recent,
                    _buildListTile(
                      title: 'download_manager'.tr,
                      icon: FontAwesomeIcons.download,
                      onTap: () => Get.toNamed(Routes.SETTING_DOWNLOAD),
                    ),
                  ],
                ),
              ),
              CupertinoListSection.insetGrouped(
                backgroundColor: CommonUtils.backgroundColor,
                dividerMargin: 20,
                additionalDividerMargin: 30,
                header: Container(
                  padding: EdgeInsets.only(left: 15),
                  alignment: Alignment.centerLeft,
                  child: Text('preview'.tr, style: Get.textTheme.bodySmall),
                ),
                children: [
                  _buildListTile(
                    title: 'document'.tr,
                    icon: FontAwesomeIcons.fileLines,
                    onTap: () => Get.toNamed(Routes.SETTING_PREVIEW_DOCUMENT),
                  ),
                  _buildListTile(
                    title: 'image'.tr,
                    icon: FontAwesomeIcons.image,
                    onTap: () => Get.toNamed(Routes.SETTING_PREVIEW_IMAGE),
                  ),
                  _buildListTile(
                    title: 'video'.tr,
                    icon: FontAwesomeIcons.film,
                    onTap: () => Get.toNamed(Routes.SETTING_PREVIEW_VIDEO),
                  ),
                  _buildListTile(
                    title: 'audio'.tr,
                    icon: FontAwesomeIcons.music,
                    onTap: () => Get.toNamed(Routes.SETTING_PREVIEW_AUDIO),
                  ),
                  _buildListTile(
                    title: 'setting_autoplay'.tr,
                    icon: FontAwesomeIcons.circlePlay,
                    trailing: Obx(
                      () => CupertinoSwitch(
                        value: controller.isAutoPlay.value,
                        onChanged: (value) {
                          controller.isAutoPlay.value = value;
                          Get.find<PreferencesStorage>().isAutoPlay.val = value;
                        },
                      ),
                    ),
                  ),
                  _buildListTile(
                    title: 'setting_hardware'.tr,
                    icon: FontAwesomeIcons.microchip,
                    trailing: Obx(
                      () => CupertinoSwitch(
                        value: controller.isHardwareDecode.value,
                        onChanged: (value) {
                          controller.isHardwareDecode.value = value;
                          Get.find<PreferencesStorage>().isHardwareDecode.val =
                              value;
                        },
                      ),
                    ),
                  ),
                  ...mediaPreview,
                  _buildListTile(
                    title: 'setting_background_playback'.tr,
                    icon: FontAwesomeIcons.tv,
                    trailing: Obx(
                      () => CupertinoSwitch(
                        value: controller.isBackgroundPlay.value,
                        onChanged: (value) {
                          controller.isBackgroundPlay.value = value;
                          Get.find<PreferencesStorage>().isBackgroundPlay.val =
                              value;
                        },
                      ),
                    ),
                  ),
                ],
              ),
              CupertinoListSection.insetGrouped(
                backgroundColor: CommonUtils.backgroundColor,
                dividerMargin: 20,
                additionalDividerMargin: 30,
                children: [
                  _buildListTile(
                    title: 'feedback'.tr,
                    icon: FontAwesomeIcons.comments,
                    onTap: () => launchUrl(
                      Uri.parse(
                          'mailto:hello@gaozihang.com?subject=${'app_name'.tr}, v${controller.version.value}}'),
                    ),
                  ),
                  _buildListTile(
                    title: 'setting_review'.tr,
                    icon: FontAwesomeIcons.starHalfStroke,
                    additionalInfo: 'setting_review_description'.tr,
                    onTap: () => controller.inAppReview.openStoreListing(
                      appStoreId: '6448833200',
                    ),
                  ),
                  _buildListTile(
                    title: 'about'.tr,
                    icon: FontAwesomeIcons.circleInfo,
                    onTap: () => Get.toNamed(Routes.SETTING_ABOUT),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
