---
name: terminal-progress
description: 为命令行添加终端进度条；适用于长时间计算任务。
---

# Terminal Progress

## 默认行为

- 用户指定风格时遵循其要求；否则普通批处理默认使用 Rich 风格（蓝色 `#28a5fd`、灰色轨道、`━`），根据任务结构选择显示方式。
- Bash 优先使用内建功能、ANSI 控制序列及常见系统命令，不为进度条引入第三方依赖。
- 输出百分比、已完成数量、总量、速率、用时及 ETA（仅在可估计时）；明确计量单位（样本、文件、字节、迭代）。
- 所有进度必须来自实际处理结果或真实运行指标。并行任务由父进程统一汇总，禁止多个 worker 同时重绘终端。失败、跳过与成功应分别统计；不能把失败伪装成成功。
- 单行原地刷新，尽量适配终端宽度；刷新频率通常限制为每秒 5–10 次，并强制刷新最终状态。热循环中不得为显示进度开子 shell、重复扫描大规模输入或引入不必要的计算开销。
- 进度默认输出到 stderr，避免污染 stdout 数据流。非 TTY、TERM=dumb 或重定向时使用低频普通文本或仅输出最终状态；尊重 NO_COLOR（非空时禁用颜色），非 UTF-8 环境使用 ASCII。
- 处理空任务、未知总量、零速率、错误、Ctrl+C 与终端尺寸变化；退出时清理显示状态（未结束的进度行、颜色、自动换行、光标、滚动区域），不覆盖原有退出码或错误处理。显示函数本身不得因参数异常而中断 `set -e` 脚本。不要在已有脚本中无条件替换 trap，应把清理加入原有清理函数。


## 选择风格及参考实现

以下均为本 Skill 自带的 Bash 示例，可直接用 `bash assets/文件名.sh` 执行，也可读取并将适用函数复制到目标脚本。示例的 `sleep` 与演示任务只用于展示效果，实际代码必须使用真实任务事件。

| 类型 | 字符及用途 | 示例 |
|---|---|---|
| 单行进度条（7 种风格） | `parallel` `█░`、`ascii` `=>`、`tqdm` `█▉▊▋▌▍▎▏`、`unicode` `▓▒`、`dots` `●○`、`squares` `■□`、`rich` `━`（默认） | [01-bar-styles.sh](assets/01-bar-styles.sh)，`bash assets/01-bar-styles.sh tqdm` 只看一种 |
| 多任务进度 | 多个独立任务行，父进程经 FIFO 汇总 | [02-multi-progress.sh](assets/02-multi-progress.sh) |
| 分层进度 | 总体进度及各阶段 | [03-hierarchical.sh](assets/03-hierarchical.sh) |
| Spinner | 未知总量，显示真实用时 | [04-spinner.sh](assets/04-spinner.sh) |
| 固定底部 | 上方滚动日志、底部显示进度；不支持时降级为 `progress_log` | [05-persistent.sh](assets/05-persistent.sh) |
| 实时仪表盘 | 迭代、吞吐率、用时及真实统计指标 | [06-live-dashboard.sh](assets/06-live-dashboard.sh) |

共享函数库：[progress-lib.sh](assets/progress-lib.sh)。`bash assets/preview-all.sh` 依次展示全部示例。环境变量：`PROGRESS_DELAY=0.01` 加快示例；`PROGRESS_WIDTH=30` 条宽；`PROGRESS_INTERVAL_MS=100` 刷新间隔。

