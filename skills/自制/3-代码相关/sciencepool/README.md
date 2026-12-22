# SciencePool 技能包

- `SKILL.md`、`agents/`：技能本体，只在显式调用 `/sciencepool`（Claude Code）或 `$sciencepool`（Codex）时启用。
- `bin/sciencepool`：配套的 Linux x86_64 命令行程序（v0.0.1）。
- `config-example/`：成员、本机入口和账户（models）配置示例。

## 安装

```bash
install -m 755 bin/sciencepool ~/.local/bin/
mkdir -p ~/.config/sciencepool
cp -r config-example/profiles ~/.config/sciencepool/
cp config-example/members.example.toml ~/.config/sciencepool/members.toml
cp config-example/local.example.toml ~/.config/sciencepool/local.toml   # 按文件内说明修改入口和权限
sciencepool members check                                               # 检查入口和绑定
```

示例配置的权限全部为 standard，是否给某位成员 full 由使用者自行决定。

## 管理界面

在终端运行 `sciencepool`，进入管理界面：

- 1 总览：每个账户的 5 小时和每周额度。agy 与 Codex 在打开界面、按 `r` 和每 5 分钟时用客户端自带的只读命令实时查询（`agy usage --json`、Codex app-server），不消耗对话额度；Claude Code 没有这类命令，读它的本地缓存，在该账户会话中输入 `/usage` 后按 `r` 即更新。
- 2 模型：登记账户、查看环境变量、Skills 与 MCP 矩阵。按 `a` 新增账户。
- 3 对话：正在运行的 Claude Code、Codex 对话及详情（按 `a` 列出全部，不推荐）。按 Enter 打开对话浏览，退出后回到这里。
- 4 成员：修改模型、账户和权限。按 `a` 新增成员。
- 5 团队：运行与任务依赖链。按 Enter 打开只读监控。

所有写入都先预览差异，按 `y` 才执行（Esc 取消；预览后配置被别处改动会拒绝写入），并可用 `sciencepool models rollback` 回滚。按 `?` 查看按键。账户、环境变量和 Skills/MCP 同步的写法见 `config-example/models.example.toml`。

## 只读监控

`sciencepool watch` 查看本项目运行：先显示最新记录，向上滚动时分批加载更早内容，`End` 回到底部继续跟随，`H` 切换历史任务，`?` 查看按键。退出监控不影响任务。

## 本机对话浏览

在任意目录执行 `sciencepool chats`，只读浏览本机 Claude Code、Codex 对话（例如在 `~/` 查看 `/mnt/c/项目1/` 里正在进行的会话）。只读取 models.toml 已登记账户的记录，默认只列正在运行的对话；按 `a` 或加 `--all` 列出全部对话（不推荐）。只显示用户输入、公开回复和工具活动，隐藏推理、内部指令和疑似凭据。终端外或加 `--json` 时输出列表。Codex 子代理线程不单独列出。

`sciencepool -h` 按用途分组列出常用命令和示例，`sciencepool -h --more` 列出全部命令、选项和退出码。
