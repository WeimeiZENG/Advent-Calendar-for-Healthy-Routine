# 小日子 · 24 天健康微习惯

一个 24 天习惯打卡 App：睡眠、饮食、运动、戒糖，每天点一下方块完成任务，用日历的颜色看到每天的完成情况。

- 需求文档：[docs/requirements.md](docs/requirements.md)
- 签名密钥说明：[docs/signing.md](docs/signing.md)
- 技术：Flutter（Android，将来可以出 iOS）

## 下载安装

每次推送代码，GitHub Actions 会自动打包，并发布到本仓库的 **Releases** 页面。
用手机浏览器打开 Releases，下载最新的 `xiaorizi-N.apk`，打开安装即可
（第一次安装需要允许「安装未知来源应用」）。

## 开发

```bash
flutter pub get
flutter test
```
