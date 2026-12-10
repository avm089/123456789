# U盘视频播放器

简洁的 Android USB 视频浏览与播放应用。选择 U 盘目录并授予系统文件访问权限后，应用递归扫描常见视频格式，按一级文件夹展示视频数量与容量；进入文件夹后以列表展示文件名和大小，点击即可使用内置 Media3/ExoPlayer 播放。

## 当前实现
- Android Storage Access Framework（SAF）授权访问 U 盘，不申请整盘存储权限。
- 递归读取 MP4、MKV、MOV、AVI、WMV、FLV、WebM、M4V、3GP、TS。
- 文件夹网格、视频列表、文件数量和容量统计。
- 内置 ExoPlayer 播放器。

## 构建
Android Studio 打开本目录，使用 JDK 17、Gradle 8.9、Android Gradle Plugin 8.7.3 构建。
GitHub Actions 工作流位于 `.github/workflows/build-apk.yml`。


Build workflow: `.github/workflows/build-usb-video-player.yml` (repository root).

Build fix checkpoint: Kotlin compile errors from the previous run have been corrected in MainActivity.kt.

Rebuild after correcting literal escaped newlines in Kotlin source.

Build rerun after replacing all literal newline escape sequences in Kotlin source.
