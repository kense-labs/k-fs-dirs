# 有限域契约验证

- 实现提交 `5d3787782bfe62fa6a620df0bae17542fc41b257`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为在调用方指定的可信主目录内按 Unix 或 macOS 约定解析并创建应用目录，并新增面向 spf13/afero 的有界内存文件系统（MemFs）与根路径沙箱归一化（BasePathFs 越界拦截）。
- [独立判据及枚举](model.k) 生成 165 个观察值，期望为真的有 48 个，为假的有 117 个。
- 输入边界为保留原 100 项应用目录解析判据，新增 32 项 BasePathFs 路径归一化与越界拦截判据及 32 项 MemFs 读写删容量状态判据，共 164 项。
- 契约文件 SHA-256 为 `a155906ad15fe89e7954c68258eb63932d0a8f596767ef144deb07eb98d9914a`。

## 结果

```text
states: 329 generated, 165 distinct, 0 left on queue, depth 2
actions (times enabled): Done=164 Evaluate=164
VERDICT: PASS
states: 331 generated, 166 distinct, 0 left on queue, depth 2
actions (times enabled): Done=165 Evaluate=165
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if depth == 0 { return false; }` 改为 `if depth <= 2 { return false; }` 后，第 102 号观察值出现反例。预期 1，实际 0，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
