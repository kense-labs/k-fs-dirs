# k-fs-dirs

K0107 · 应用目录定位 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

在调用方指定的可信主目录内按 Unix 或 macOS 约定解析并创建应用目录，并新增面向 spf13/afero 的有界内存文件系统（MemFs）与根路径沙箱归一化（BasePathFs 越界拦截）。

## 使用与验证

在消费项目运行 `k add kense-labs/k-fs-dirs` 和 `k lock`，然后在源码中使用 `import fs_dirs;`。

[实现](fs_dirs.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

保留原 100 项应用目录解析判据，新增 32 项 BasePathFs 路径归一化与越界拦截判据及 32 项 MemFs 读写删容量状态判据，共 164 项。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
