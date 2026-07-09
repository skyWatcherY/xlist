import 'package:get/get.dart';
import 'package:keframe/keframe.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:xlist/common/index.dart';
import 'package:xlist/helper/index.dart';
import 'package:xlist/storages/index.dart';
import 'package:xlist/constants/index.dart';
import 'package:xlist/components/index.dart';
import 'package:xlist/routes/app_pages.dart';
import 'package:xlist/pages/homepage/index.dart';
import 'package:xlist/database/entity/index.dart';
import 'package:xlist/services/browser_service.dart';

class Homepage extends GetView<HomepageController> {
  const Homepage({Key? key}) : super(key: key);

  Widget _buildMountLogo({
    required String assetPath,
    required double size,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: assetPath.endsWith('.svg')
          ? SvgPicture.asset(
              assetPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
            )
          : Image.asset(
              assetPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
            ),
    );
  }

  Widget _buildTitleMountSwitcher(
    BuildContext context, {
    bool compact = false,
  }) {
    final buttonKey = GlobalKey();

    Future<void> openMountMenu() async {
      if (controller.isMountMenuExpanded.value) return;

      controller.isMountMenuExpanded.value = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        try {
          await controller.changeCurrentMount(
            PullDownMenuHelper.rectFromKeyBottomLeft(
              buttonKey,
              inset: compact ? 4 : 8,
              dy: -1,
            ),
            menuOffset: 0,
          );
        } finally {
          controller.isMountMenuExpanded.value = false;
        }
      });
    }

    return CupertinoButton(
      key: buttonKey,
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
      onPressed: openMountMenu,
      child: Obx(
        () {
          final title = controller.homepageTitle;
          final isExpanded = controller.isMountMenuExpanded.value;
          final titleStyle = compact
              ? CupertinoTheme.of(context).textTheme.navTitleTextStyle
              : CupertinoTheme.of(context).textTheme.navLargeTitleTextStyle;
          final titleColor = titleStyle.color ?? CupertinoColors.label;
          final titleHeight = (titleStyle.fontSize ?? (compact ? 17 : 34)) *
              (titleStyle.height ?? 1.0);
          final logoSize = titleHeight;
          final titleGap = compact
              ? (CommonUtils.isPad ? 6.0 : 8.w)
              : (CommonUtils.isPad ? 10.0 : 14.w);
          final chevronSize = titleHeight;

          return ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: compact
                  ? (CommonUtils.isPad ? 240.0 : Get.width - 180.w)
                  : (CommonUtils.isPad ? 520.0 : Get.width - 120.w),
            ),
            child: FutureBuilder<String?>(
              future: MountLogoHelper.resolveAssetPath(
                mountPath: controller.currentMountPath.value,
                provider: controller.currentMountProvider.value,
                isDarkMode: Get.isDarkMode,
              ),
              builder: (context, snapshot) {
                final assetPath = snapshot.data;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (assetPath != null)
                      _buildMountLogo(
                        assetPath: assetPath,
                        size: logoSize,
                      ),
                    if (assetPath != null) SizedBox(width: titleGap),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle.copyWith(color: titleColor),
                      ),
                    ),
                    SizedBox(
                      width: CommonUtils.isPad ? 8.0 : 10.w,
                    ),
                    Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: chevronSize,
                      color: Get.theme.primaryColor,
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  /// NavigationBar
  Widget _buildNavigationBar(
    BuildContext context, {
    required bool showCompactTitle,
  }) {
    final barHeight = CommonUtils.isPad ? 52.0 : 40.0;

    return SafeArea(
      bottom: false,
      child: Container(
        color: CommonUtils.backgroundColor,
        padding: EdgeInsets.only(
          left: CommonUtils.isPad ? 20 : 12,
          right: CommonUtils.isPad ? 20 : 12,
        ),
        child: SizedBox(
          height: barHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    child: FaIcon(
                      FontAwesomeIcons.gear,
                      size: CommonUtils.navIconSize,
                    ),
                    onPressed: () => Get.toNamed(Routes.SETTING)
                        ?.then((value) => controller.getObjectList()),
                  ),
                  const Spacer(),
                  Obx(
                    () => ButtonHelper.createPullDownButton(
                      controller: controller,
                      path: controller.currentMountPath.value,
                      source: PageSource.HOMEPAGE,
                      pageTag: tag ?? '',
                      includeSettings: false,
                    ),
                  ),
                ],
              ),
              if (showCompactTitle)
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: CommonUtils.isPad ? 88 : 72,
                  ),
                  child: Align(
                    alignment: Alignment.center,
                    child: _buildTitleMountSwitcher(
                      context,
                      compact: true,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTitleHeader(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.only(
          left: CommonUtils.isPad ? 20 : 30.r,
          right: CommonUtils.isPad ? 20 : 30.r,
          top: CommonUtils.isPad ? 14 : 18.h,
          bottom: CommonUtils.isPad ? 10 : 16.h,
        ),
        child: _buildTitleMountSwitcher(context, compact: false),
      ),
    );
  }

  /// 无设置服务器
  Widget _buildEmptyServer() {
    return Column(
      children: [
        SizedBox(height: 500.h),
        Text(
          'homepage_empty_server_title'.tr,
          style: Get.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
        ),
        CupertinoButton(
          padding: EdgeInsets.zero,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.help_outline_rounded,
                size: CommonUtils.isPad ? 20 : 50.sp,
              ),
              SizedBox(width: 5.w),
              Text('homepage_empty_server_help'.tr),
            ],
          ),
          onPressed: () => BrowserService.to.open('https://alist.nn.ci'),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 100.r),
          child: ButtonHelper.createElevatedButton(
            'homepage_empty_server_button'.tr,
            onPressed: () async {
              final result = await BottomSheetHelper.showBottomSheet(
                AddServerBottomSheet(),
              );
              if (result == null) return;
              if (!(result is ServerEntity)) return;

              // 重置本地信息
              Get.find<UserStorage>().serverId.val = result.id!;
              Get.find<UserStorage>().serverUrl.val = result.url;

              // 重置首页信息
              controller.serverId.value = result.id!;
              await controller.loadServer(
                result,
                forceToken: true,
                refreshRoot: true,
              );
            },
          ),
        ),
      ],
    );
  }

  /// SliverList
  Widget _buildSliverList() {
    if (controller.isFirstLoading.isTrue) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 500.h),
          child: CupertinoActivityIndicator(),
        ),
      );
    }

    return SizeCacheWidget(
      child: controller.layoutType.value == LayoutType.GRID
          ? ObjectGridComponent(
              tag: '',
              source: PageSource.HOMEPAGE,
              userInfo: controller.userInfo.value,
              path: controller.currentMountPath.value,
              objects: controller.objects.value,
              isShowPreview: controller.isShowPreview.value,
            )
          : ObjectListComponent(
              tag: '',
              source: PageSource.HOMEPAGE,
              userInfo: controller.userInfo.value,
              path: controller.currentMountPath.value,
              objects: controller.objects.value,
              isShowPreview: controller.isShowPreview.value,
            ),
    );
  }

  // ScrollView
  // Replace to [NestedScrollView]
  Widget _buildCustomScrollView(BuildContext context) {
    return CustomScrollView(
      shrinkWrap: false,
      controller: controller.scrollController,
      slivers: <Widget>[
        HeaderLocator.sliver(),
        _buildTitleHeader(context),
        SliverPadding(
          padding:
              EdgeInsets.symmetric(horizontal: CommonUtils.isPad ? 20 : 50.r)
                  .copyWith(bottom: 30.h),
          sliver: Obx(
            () => SliverToBoxAdapter(
              child: SearchComponent(path: controller.currentMountPath.value),
            ),
          ),
        ),
        Obx(
          () => SliverPadding(
            padding:
                EdgeInsets.symmetric(horizontal: CommonUtils.isPad ? 15 : 30.r),
            sliver: controller.serverId.value == 0 &&
                    controller.isFirstLoading.isFalse
                ? SliverToBoxAdapter(child: _buildEmptyServer())
                : _buildSliverList(),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return CupertinoPageScaffold(
      backgroundColor: CommonUtils.backgroundColor,
      child: Column(
        children: [
          Obx(
            () => _buildNavigationBar(
              context,
              showCompactTitle: controller.showCompactNavTitle.value,
            ),
          ),
          Expanded(
            child: EasyRefresh(
              controller: controller.easyRefreshController,
              header: CupertinoHeader(
                  position: IndicatorPosition.locator, safeArea: false),
              onRefresh: () async {
                await HapticFeedback.selectionClick();
                await controller.getObjectList(refresh: true);
                controller.easyRefreshController.finishRefresh();
                controller.easyRefreshController.resetFooter();
              },
              child: _buildCustomScrollView(context),
            ),
          ),
        ],
      ),
    );
  }
}
