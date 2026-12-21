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

- 1 总览：每个账户的 5 小时和每周额度，读自客户端本地记录，不联网。
- 2 模型：登记账户、查看环境变量、Skills 与 MCP 矩阵。按 `a` 新增账户。
- 3 成员：修改模型、账户和权限。按 `a` 新增成员。
- 4 团队：运行与任务依赖链。按 Enter 打开只读监控。

所有写入都先预览差异，按 `y` 才执行，并可用 `sciencepool models rollback` 回滚。账户、环境变量和 Skills/MCP 同步的写法见 `config-example/models.example.toml`。
