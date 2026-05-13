# pin-comments

给任意 HTML demo 加「贴 Pin 写评论」的多人协作能力。形态参考 Figma 评论：右下角三个圆 icon 按钮（评论 / 清单 / 隐藏 Pin），鼠标在画布上任意位置点一下就能落 Pin、写评论；所有人实时看到。支持 Figma 风格键盘快捷键。

后端基于 Supabase 免费层，**一个 Supabase 项目可以承载多个 demo**（按 `projectKey` 隔离）。

## 它能做什么

- 在画布任意位置贴 Pin，写文字评论
- 多人实时看到对方的评论（基于 Supabase Realtime）
- Pin 状态：待修改 / 已修改 / 已确认 / 不做
- **项目级评论清单**：抽屉里可在「本页 / 全项目」之间用 dropdown 切换，全项目视图汇总同一 `projectKey` 下所有页面的评论
- **跨页跳转**：点击其他页面的评论项，自动跳转到对应页面并滚动定位、弹出评论卡片
- **键盘快捷键（Figma 风格）**：`C` 评论模式 · `V` 退评论 · `L` 清单 · `H` 隐藏 Pin · `Esc` 逐层退出
- **hover tooltip**：FAB 按钮 hover 自动浮出 macOS 键帽风格的快捷键提示
- 状态筛选 chip：数字为 0 的状态字色变浅但仍可点
- 一键导出 Markdown（按当前视图：本页一份，全项目按页分组一份）
- 暂时隐藏所有 Pin（不影响画布原本交互）
- 草稿机制：点击落 Pin 不会立即上云，写完点发送才落库（避免空评论）

## 它不能做什么（也不打算做）

- 不做账号体系、不做权限：anon key 公开，任何人有链接都能评论/删评论。**只适合评审型 demo**，不要用在生产数据上
- 不做富文本、@提醒、邮件通知：评论体量很大时建议换专业评审工具
- 不做附件、图片粘贴：保持简单

## 安装

根据你用不用 Cursor / Claude Code 选一种：

### 方式 A · Cursor / Claude Code 用户（推荐，零接入成本）

把仓库直接克隆到 Cursor 的 skills 目录：

```bash
git clone https://github.com/djxky/pin-comments.git ~/.cursor/skills/pin-comments
```

然后在 Cursor 里随便打开一个 demo 项目，跟 AI 说：

> 给这个 demo 加上 pin-comments，projectKey 叫 `my-demo`

AI 自动按 `SKILL.md` 流程：
1. 问你三件事（Supabase 配置 / projectKey 名字 / 接哪些页面）
2. 复制 `pin-comments.js` 到你项目
3. 在每个 HTML 页面 `</body>` 前插入接入代码
4. 提示你去 Supabase 跑 SQL、填自己的 `url` + `anonKey`

> Claude Code 用户：把目录放到 `~/.claude/skills/pin-comments` 同样可识别。

### 方式 B · 普通开发者（不用 AI 自动化）

直接克隆仓库到任何位置：

```bash
git clone https://github.com/djxky/pin-comments.git
```

然后按下面的「手动接入」四步走。

---

## 手动接入（不用 Cursor / Claude Code 也行）

### 1. 准备 Supabase

如果你从没用过 Supabase，看 [`SUPABASE_SETUP.md`](./SUPABASE_SETUP.md) 走一遍（注册 → 建项目 → 拿 key → 跑 SQL，全程 5 分钟）。

如果已经用过：
- 在 SQL Editor 跑一次 [`assets/supabase-schema.sql`](./assets/supabase-schema.sql)
- 拿到 `Project URL` 和 `anon public key`

### 2. 复制脚本到项目

把 [`assets/pin-comments.js`](./assets/pin-comments.js) 放到你的 demo 项目里，例如 `your-demo/shared/pin-comments.js`。

### 3. 在 HTML 页面里接入

在每个要加评论的页面 `</body>` 前插入（参考 [`assets/snippet.html`](./assets/snippet.html)）：

```html
<script>
  window.PIN_COMMENTS = {
    url: 'https://YOUR-PROJECT.supabase.co',
    anonKey: 'YOUR_ANON_PUBLIC_KEY',
    projectKey: 'your-project-slug'
  };
</script>
<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>
<script src="./shared/pin-comments.js"></script>
```

**`projectKey` 在同一仓库的所有页面里必须保持一致**，不然评论汇不到一起。

另外**强烈建议每个 HTML 的 `<title>` 写得清楚易读**（如「教师工作台」「Wiki 详情页」），跨页清单会用 `document.title` 作为页面名，title 是 "Document" 这种会让评论清单不可读。

### 4. 验证

- 打开页面，右下角应有 3 个白底圆 icon 按钮（💬 评论 / ☰ 清单 / 👁 隐藏 Pin）
- hover 任一按钮 ~250ms，左侧浮出黑底 tooltip 带 kbd 键帽样式的快捷键
- 按 **C** 进评论模式（💬 变蓝、icon 变箭头），画布上点一下，写一条评论
- 用另一个浏览器（或无痕窗口）打开同一页面，应能看到刚才的评论
- 打开抽屉，标题行右侧能看到视图 dropdown「全项目 N ▾」，默认停在「全项目」
- 跨页测试：A 页留评论，跳到 B 页打开抽屉，全项目视图能看到 A 的那条；点它会跳回 A 页并自动定位

## 配置项

| 字段 | 必填 | 说明 |
|---|---|---|
| `url` | ✅ | Supabase Project URL |
| `anonKey` | ✅ | Supabase anon public key（不是 service_role key！） |
| `projectKey` | ✅ | 项目隔离键，建议 kebab-case，如 `feixiang-ai` |
| `pageKey` | ❌ | 页面隔离键，**默认取 URL 文件名**（v0.4 起，如 `02-wiki-home.html`，不带路径前缀）。这样本地 dev / GitHub Pages 子路径 / file:// 三种环境下同一页面 `pageKey` 一致，评论不分裂、跨页跳转用相对解析也不会 404 |
| `pageTitle` | ❌ | 页面可读名（v0.4），默认 `document.title`，写入数据库用于跨页清单展示 |

## 安全 / 数据 / 配额

| 维度 | 现状 |
|---|---|
| 谁能评论 | 任何拿到 anon key 的人（前端必须暴露） |
| 谁能删评论 | 同上。**任何人都能删任何人的评论** |
| anon key 公开了会被攻击吗 | anon key 设计上就是给前端用的，不算泄露。真正敏感的是 `service_role` key |
| 配额 | 免费层 500MB DB / 200 万 Realtime 消息每月。多个评审型 demo 共享通常远远够用 |
| 数据保留 | 永久保留直到你手动删 |

如果担心被恶意删评论，看 [`SUPABASE_SETUP.md`](./SUPABASE_SETUP.md) 里「加固方案」一节。

## 文件结构

```
pin-comments/
├── SKILL.md                      # Cursor / Claude Code 的 skill 定义
├── README.md                     # 本文档
├── SUPABASE_SETUP.md             # Supabase 注册和初始化引导
└── assets/
    ├── pin-comments.js           # 评论脚本本体（v0.4）
    ├── supabase-schema.sql       # 首次接入跑这个（含 project_key + page_title）
    ├── migrate-add-project-key.sql  # v0.2 → v0.4 全量重建（会清空旧数据）
    ├── migrate-v0.3-to-v0.4.sql     # v0.3 → v0.4 增量迁移（保留数据，加列 + 归一 page_key + 改 RLS，幂等）
    └── snippet.html              # HTML 接入模板
```

## 版本变更

- **v0.4**（当前）：
  - **项目级清单**：抽屉视图切换（dropdown「本页 / 全项目」），全项目视图汇总同一 projectKey 下所有页面评论；点跨页项可跳转
  - **跨环境健壮**：跨页跳转用 `new URL(pageKey, location.href)` 相对解析，本地 dev / GitHub Pages 子路径 / file:// 三种环境都 work；`page_key` 默认值改为「文件名」避免跨环境分裂；新增 `page_title` 字段
  - **FAB 重构**：从 pill+mini 三件套改为统一 38px 圆 icon 按钮（lucide SVG），💬 进评论模式时变蓝 + icon 切箭头；徽章只显示本页待修改数（0 时隐藏）
  - **键盘快捷键**：Figma 风格 C / V / L / H / Esc，input/textarea/contenteditable 内自动禁用防误触
  - **hover tooltip**：FAB 按钮 hover 250ms 浮出黑底气泡 + macOS kbd 键帽 chip 显示快捷键
  - **抽屉头部精简**：标题 + 视图 dropdown + 关闭同一行，状态 chip 第二行（0 数字隐藏 + 字色变浅），头部高度省 50%
- **v0.3**：引入 `projectKey`，一个 Supabase 项目可承载多个 demo。
- **v0.2**：草稿机制，写完点发送才落库。

## License

MIT
