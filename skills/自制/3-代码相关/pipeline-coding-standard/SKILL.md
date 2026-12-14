---
name: pipeline-coding-standard
description: 生物信息学流程管线构建。
---

# Pipeline Coding Standard

## 1. 开工

1. 项目不在 git 中则 `git init` 并提交当前状态作为基线；已在 git 中则先 `git status`，确认未提交改动的归属。
2. 先读现有 `pipe/`、`conf/`、README，在原实现上修改。禁止新建 `v2`、`new`、`final`、`_fixed` 等平行版本；旧版本由 git 保留。
3. 新项目：`bash <skill>/scripts/init_pipeline_layout.sh <target_dir>`。

## 2. 目录

所有目录直接位于项目根：

```text
conf/  pipe/  script/          # 配置 / 总控 / shell 辅助
python/  R/  src/              # 模块
meta/ data/  input/            # 原始数据，只读
output/result/<N>-<name>/      # 正式结果
output/figure/<N>-<name>/      # 正式图
temp/<N>-<name>/               # 中间文件、探索脚本
cache/<N>-<name>/              # 缓存
remote<N>-<name>/              # 远程脚本
log/
```

## 3. 步骤与配置

1. **名称规范**：同一步骤编号和名称一致：`pipe/N-name.sh`、`conf/N-name.toml`、`output/*/N-name/`、`temp/N-name/`。
2. **缓存管理**：只缓存重算成本高的中间结果，放在 `cache/<N>-<name>/`。
3. **模块精简**：**能由一个模块完成的不拆成多个文件**，不写只被调用一次的封装层。
4. **变量管理**：所有变量都应通过配置文件管理，避免在代码中硬编码；**pipe 不写任何路径字面量**；输入、输出、缓存及业务模块路径全部来自同名conf。pipe 经 `script/load_config.sh` 加载后以命名 CLI 参数传给模块。模块不读 conf，不硬编码路径、软件、环境和线程数。
5. **语言规范**；shell 中不嵌入 Python/R 片段。

## 4. 输出

1. `output/result/`：用TSV(大文件可压缩为`.tsv.gz`)，完整精度。
2. `output/figure/`：每张图输出`PDF+PNG`。
3. 输出先写入`temp/`，成功后再移入 `output/`，避免残留半成品。
4. 重复运行覆盖同名文件，**不追加日期、版本后缀**；**不再产生的旧输出必须删除**。

## 5. 探索隔离

1. 调试、试运行、候选方案、临时脚本只放 `temp/<N>-<name>/`，不用`/tmp`、`$HOME`、Agent scratchpad。
2. `pipe/`、`conf/` 和业务模块不得引用 `temp/` 中的探索文件。
3. 结论确认后，把采用的方案并入正式代码；未采用的方案删除，不留注释代码或开关。

## 6. 缓存

1. 只缓存重算成本高的中间结果，放在 `cache/<N>-<name>/`。
2. 由 `runtime.overwrite` 控制：`false` 时复用已存在的缓存，`true` 时重算。
3. 输入、参数或代码变化即视为失效，必须以 `overwrite = true` 重算。
4. **缓存清理**：错误结果、废弃方案的产物不是缓存，立即删除。

## 7. 收敛与验收（结束前强制）

逐项完成，未完成不得报告任务完成：

1. **收敛**：合并重复代码，删除死代码、未用参数、未用 conf 键和废弃文件（仅限本任务产生且确认无依赖者）。
2. **清理**：`cache/` 只保留有效缓存。不删用户原有文件、原始数据、不可再生数据。
3. **一致性**：`grep` 确认无对已删文件的引用；conf 键与 pipe 用到的变量一一对应；README 与实际步骤、输出路径一致。
4. **提交**：`git status` 干净，正式代码、conf、README 已提交。
