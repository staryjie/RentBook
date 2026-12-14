/// 构建信息 —— 版本号与 commit 短哈希（F44）
///
/// 背景：新旧安装包从「关于」页无法区分，用户多次反馈测的是旧包。
/// commit 哈希不能写进 Android versionCode / iOS CFBundleVersion（只允许整数），
/// 因此改由构建脚本通过 --dart-define 注入，运行时读取展示。
///
/// 两个 define：
/// - COMMIT_HASH：git 短哈希，由 build_release.ps1 自动取 git rev-parse 注入
/// - APP_VERSION：pubspec 里的 version，由脚本解析注入，保证与 pubspec 单一真相源一致
///
/// 未注入时（如 IDE 直接 debug 运行）给出默认值，明确标注 dev 以免误认为发布包。
library;

/// 构建时注入的 commit 短哈希；默认 dev 表示非正式打包。
const String buildCommitHash =
    String.fromEnvironment('COMMIT_HASH', defaultValue: 'dev');

/// 构建时注入的版本号；默认与 pubspec 当前 version 一致。
const String buildAppVersion =
    String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0+1');

/// 「关于」页展示用版本串，如 `RentBook 1.0.0+1 · a940f83`。
String get buildVersionLabel => 'RentBook $buildAppVersion · $buildCommitHash';
