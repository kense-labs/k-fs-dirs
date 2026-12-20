# k-fs-dirs

K0107 · 应用目录定位 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

在调用方指定的可信主目录内按 Unix 或 macOS 约定解析并创建应用目录，并新增面向 spf13/afero 的有界内存文件系统（MemFs）与根路径沙箱归一化（BasePathFs 越界拦截）。

## 架构与安装

公开接口与实现位于 [`fs_dirs.k`](fs_dirs.k)。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import fs_dirs;`：

```sh
k add kense-labs/k-fs-dirs --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](fs_dirs.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：保留原 100 项应用目录解析判据，新增 32 项 BasePathFs 路径归一化与越界拦截判据及 32 项 MemFs 读写删容量状态判据，共 164 项。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
