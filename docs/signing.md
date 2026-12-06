# 签名密钥说明

App 的正式版 APK 由 GitHub Actions 用固定的签名密钥签名。安卓要求同一个 App 的新旧版本使用同一个密钥，否则无法覆盖安装（只能卸载重装，数据会丢失）。

- 密钥保存在仓库的 Actions Secrets 中：`KEYSTORE_BASE64`、`KEYSTORE_PASSWORD`、`KEY_ALIAS`。
- 密钥文件和密码**不要**提交到仓库（仓库是公开的），`.gitignore` 已忽略 `*.jks` 和 `key.properties`。
- 请在安全的地方备份 `xiaorizi-release.jks` 和密码。GitHub Secrets 只能写入，不能再查看。
- 没有配置 Secrets 时，CI 用 debug 密钥打包，只上传到 Actions 的构建产物，不发布到 Releases。
