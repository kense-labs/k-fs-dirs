# 应用目录定位接口草案

建议导入名为 `fs_dirs`。以下为讨论用伪签名，未承诺 K ABI。

```text
resolve_dir(input, options) -> Result
dirs_diagnostic(error) -> Diagnostic
```

| 契约 | 含义 |
| --- | --- |
| 输入 | 根路径与文件项，首个夹具使用「为应用目录定位构造最小有效根路径与文件项，调用 resolve_dir。对照组覆盖临时目录、空文件与链接」 |
| 成功 | 返回文件操作结果，可按[验收用例](ACCEPTANCE.md)复核 |
| 失败 | 保留错误分类和出错上下文。权限不足不遗留半写入文件 |
| 生命周期 | 调用方持有输入。跨调用保存的数据须显式复制或转移所有权 |

## 内存文件系统与根路径沙箱（github.com/spf13/afero）

- `memfs_clean_path(base, rel, out)`：将相对路径规范化并限制在 `base` 沙箱目录内（模拟 `afero.BasePathFs`），拦截 `..` 越界、反斜杠、`NUL` 字节及超长路径。
- `memfs_mkdir`、`memfs_write`、`memfs_read`、`memfs_stat`、`memfs_remove`、`memfs_exists`、`memfs_count`、`memfs_list`：有界容量内存文件系统（模拟 `afero.MemMapFs`），拒绝文件/目录类型冲突、超容写入、删除非空目录或根目录，读取失败不修改输出缓冲。
