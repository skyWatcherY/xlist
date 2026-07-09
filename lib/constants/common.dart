import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import 'package:xlist/helper/index.dart';

/// 页面来源
class PageSource {
  static const HOMEPAGE = 'homepage';
  static const DETAIL = 'detail';
  static const DIRECTORY = 'directory';
}

/// 服务器类型
class ServerType {
  static const ALIST = 0;
  static const FTP = 1;
  static const SFTP = 2;
  static const SMB = 3;
}

/// 排序类型
class SortType {
  static const TIME_DESC = 0;
  static const TIME_ASC = 1;
  static const NAME_DESC = 2;
  static const NAME_ASC = 3;
}

/// 播放模式
class PlayMode {
  static const LIST_LOOP = 0;
  static const SINGLE_LOOP = 1;
  static const PLAY_PAUSE = 2;
  static const SHUFFLE = 3;

  static const playModeIcons = {
    PlayMode.LIST_LOOP: CupertinoIcons.repeat,
    PlayMode.SINGLE_LOOP: CupertinoIcons.repeat_1,
    PlayMode.PLAY_PAUSE: CupertinoIcons.stop_circle,
    PlayMode.SHUFFLE: CupertinoIcons.shuffle
  };

  static getIcon(int mode) {
    return playModeIcons[mode];
  }
}

/// 布局方式
class LayoutType {
  static const UNKNOWN = 0;
  static const LIST = 1;
  static const GRID = 2;

  static String getText(int type) {
    switch (type) {
      case LIST:
        return 'pull_down_list';
      case GRID:
        return 'pull_down_grid';
      default:
        return 'pull_down_list';
    }
  }
}

/// 文件类型
class FileType {
  static const UNKNOWN = 0;
  static const FOLDER = 1;
  static const VIDEO = 2;
  static const AUDIO = 3;
  static const TEXT = 4;
  static const IMAGE = 5;

  static String _extensionOf(String name) =>
      name.contains('.') ? name.split('.').last.toLowerCase() : '';

  static String getVisualKey(int type, String name) {
    final extension = _extensionOf(name);

    if (type == FileType.FOLDER) return 'folder';
    if (PreviewHelper.isImage(name)) return 'image';
    if (PreviewHelper.isVideo(name)) return 'video';
    if (PreviewHelper.isAudio(name)) return 'audio';

    switch (extension) {
      case 'pdf':
        return 'pdf';
      case 'doc':
      case 'docx':
      case 'pages':
      case 'rtf':
        return 'word';
      case 'xls':
      case 'xlsx':
      case 'csv':
      case 'numbers':
        return 'excel';
      case 'ppt':
      case 'pptx':
      case 'key':
        return 'powerpoint';
      case 'txt':
      case 'md':
      case 'log':
      case 'json':
      case 'yaml':
      case 'yml':
      case 'xml':
      case 'toml':
      case 'ini':
      case 'conf':
        return 'text';
      case 'py':
      case 'js':
      case 'ts':
      case 'tsx':
      case 'jsx':
      case 'java':
      case 'kt':
      case 'kts':
      case 'dart':
      case 'go':
      case 'rs':
      case 'c':
      case 'cpp':
      case 'cc':
      case 'h':
      case 'hpp':
      case 'php':
      case 'sh':
      case 'bat':
      case 'ps1':
      case 'sql':
      case 'swift':
      case 'rb':
        return 'code';
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
      case 'bz2':
      case 'xz':
        return 'archive';
      case 'apk':
      case 'exe':
      case 'msi':
      case 'dmg':
      case 'deb':
        return 'app';
      default:
        return PreviewHelper.isDocument(name) ? 'document' : 'file';
    }
  }

  /// 获取文件类型图标
  /// [type] 文件类型
  static IconData getIcon(int type, String name) {
    final extension = _extensionOf(name);
    final visualKey = getVisualKey(type, name);

    switch (visualKey) {
      case 'folder':
        return Icons.folder;
      case 'image':
        return Icons.image;
      case 'audio':
        return Icons.audio_file;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'word':
        return Icons.article;
      case 'excel':
        return Icons.table_chart;
      case 'powerpoint':
        return Icons.slideshow;
      case 'text':
        return Icons.notes;
      case 'code':
        return Icons.code;
      case 'archive':
        return Icons.folder_zip;
      case 'app':
        return Icons.app_registration;
      case 'document':
        return Icons.description;
    }

    if (visualKey == 'video') {
      if (extension == 'mov' || extension == 'mkv' || extension == 'avi') {
        return Icons.movie_creation;
      }
      return Icons.video_file;
    }

    return FileTypeIcons[type];
  }

  static FaIconData getFaIcon(int type, String name) {
    final extension = _extensionOf(name);
    final visualKey = getVisualKey(type, name);

    switch (visualKey) {
      case 'folder':
        return FontAwesomeIcons.folderClosed;
      case 'image':
        return FontAwesomeIcons.image;
      case 'audio':
        return FontAwesomeIcons.fileAudio;
      case 'pdf':
        return FontAwesomeIcons.filePdf;
      case 'word':
        return FontAwesomeIcons.fileWord;
      case 'excel':
        return FontAwesomeIcons.fileExcel;
      case 'powerpoint':
        return FontAwesomeIcons.filePowerpoint;
      case 'text':
        return FontAwesomeIcons.fileLines;
      case 'code':
        return FontAwesomeIcons.fileCode;
      case 'archive':
        return FontAwesomeIcons.fileZipper;
      case 'app':
        return FontAwesomeIcons.mobileScreenButton;
      case 'document':
        return FontAwesomeIcons.file;
    }

    if (visualKey == 'video') {
      if (extension == 'mov' || extension == 'mkv' || extension == 'avi') {
        return FontAwesomeIcons.film;
      }
      return FontAwesomeIcons.fileVideo;
    }

    return FaFileTypeIcons[type];
  }
}

/// 文件类型图标
const FileTypeIcons = [
  Icons.insert_drive_file,
  Icons.folder,
  Icons.video_file,
  Icons.audio_file,
  Icons.description,
  Icons.image,
];

const FaFileTypeIcons = [
  FontAwesomeIcons.file,
  FontAwesomeIcons.folderClosed,
  FontAwesomeIcons.fileVideo,
  FontAwesomeIcons.fileAudio,
  FontAwesomeIcons.fileLines,
  FontAwesomeIcons.image,
];

const ThemeModeMap = {
  'system': ThemeMode.system,
  'light': ThemeMode.light,
  'dark': ThemeMode.dark,
};

const ThemeModeTextMap = {
  'system': '跟随系统',
  'light': '明亮',
  'dark': '深邃',
};

class Provider {
  static const String ALIYUN_DRIVE = 'Aliyundrive';
  static const String BAIDU = 'Baidu';
  static const String Cloud115 = '115';
}

class IjkPlayerTrackType {
  static const int VIDEO = 1;
  static const int AUDIO = 2;
  static const int TIMEDTEXT = 3;
}
