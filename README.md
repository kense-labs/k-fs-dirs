# k-fs-dirs

K0107 · 应用目录定位 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

在调用方指定的可信主目录内，按 Unix 默认目录或 macOS 约定解析配置、数据、缓存和状态目录，可逐级创建。拒绝链接和非目录项，失败时尝试逆序清理新建空目录。假设单写入者，未处理目录并发替换、环境变量覆盖或硬中断恢复。

## 使用与验证

在消费项目运行 `k add kense-labs/k-fs-dirs` 和 `k lock`，然后在源码中使用 `import fs_dirs;`。

[实现](fs_dirs.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

两种布局、十个应用名及五个目录种类，与独立的完整后缀表核对绝对路径、非法输入、输出不变和只解析时目录仍为空。端到端另测真实创建、重复调用、链接、空文件和非 root 只读目录。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
