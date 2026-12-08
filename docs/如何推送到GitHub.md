# 如何把本项目推送到 GitHub

> 本地仓库已按 16 次提交完成初始化，作者信息已配置为你的 GitHub 账号：
> `1556451067-a11y <366519226+1556451067-a11y@users.noreply.github.com>`。
> 目标仓库：<https://github.com/1556451067-a11y/wangqi>（当前为空仓库，默认分支 `main`）。

## 1. 配置远程并推送

在本目录（`D:\WQNZ`）打开终端：

```powershell
git remote add origin https://github.com/1556451067-a11y/wangqi.git
git branch -M main
git push -u origin main
```

首次推送会要求登录：推荐使用 **Personal Access Token**（GitHub → Settings → Developer settings → Personal access tokens → Fine-grained tokens，勾选该仓库的 `Contents: Read and write`），
在弹窗中用户名填 `1556451067-a11y`、密码填 Token；也可以使用 Git Credential Manager 浏览器授权。

## 2. 核验推送结果

```powershell
git log --oneline --graph --decorate -16
git remote -v
```

浏览器打开 <https://github.com/1556451067-a11y/wangqi>，确认：

- 首页显示 README（栖居 QIJU 项目主页）与 14 张运行截图；
- `docs/` 下有需求说明书、期末报告（docx/pdf）、架构图、测试证据与演示视频；
- `entry/src/main/ets/` 下源码目录与报告 4.1 节引用一致；
- 提交作者为 `1556451067-a11y`，提交信息与本报告表 4.1 对应。

## 3. 交付清单

| 交付件 | 位置 |
|---|---|
| 期末大作业个人报告（Word，42 页） | `大作业大四/鸿蒙高级应用开发工程师认证-20230313208-刘保罗-期末大作业报告.docx` |
| 报告 PDF 预览版 | `docs/期末大作业报告-20230313208-刘保罗.pdf` |
| 软件需求说明书 | `docs/需求说明书-栖居-智能宿舍联动实验室.docx` |
| 运行演示视频 | `docs/demo/qiju-demo.mp4` |
| 运行截图（14 张） | `docs/screenshots/` |
| 单元测试原始日志（13/13 通过） | `docs/evidence/test_run.log` |
| 源码工程 | `entry/`、`AppScope/` 等 |

> 学习通提交时，请在**作业答案处同时填写** GitHub 仓库链接与 GitHub 账号名，否则按课程评分标准整体计 0 分。
