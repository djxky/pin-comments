# Supabase 初始化引导

从零开始用 Supabase 撑起 pin-comments 的多人评论。**全程不超过 5 分钟**，永久免费。

## Step 1 · 注册 Supabase

打开 https://supabase.com → 右上角 `Sign up` → 用 GitHub 账号登录最快（一键授权）。

## Step 2 · 新建项目

登录后进 Dashboard：

1. 点 `New project`
2. 选个 Organization（首次注册会自动建一个，直接用）
3. 填项目名，例如 `pin-comments`（随便填，自己看的）
4. **Database Password** 随便设一个强密码，**不要丢**（一般用不到，但万一找回数据要用）
5. **Region** 选离你和评审同事最近的：
   - 中国大陆 → 选 `Singapore` 或 `Tokyo`
   - 港澳台/东南亚 → `Singapore`
   - 欧美 → `US East` 或 `EU West`
6. **Pricing Plan** 选 `Free`，足够用
7. 点 `Create new project`，等待 1～2 分钟初始化

## Step 3 · 跑 SQL 建表

项目就绪后：

1. 左侧栏点 `SQL Editor`（图标像个 `>_`）
2. 点 `+ New query`
3. 打开本仓库 [`assets/supabase-schema.sql`](./assets/supabase-schema.sql)，**全选复制**
4. 粘到 SQL Editor 里
5. 点右下角 `Run`（或 ⌘+Enter / Ctrl+Enter）
6. 看到 `Success. No rows returned` 就是好了

如果报错说 `extension pgcrypto already exists`，没事忽略，照样成功。

## Step 4 · 拿 URL 和 anon key

1. 左侧栏点 `Project Settings`（齿轮图标，最下面）
2. 进到 `API` 标签页
3. 复制两个值：
   - **Project URL**：形如 `https://xxxxx.supabase.co`
   - **`anon` `public` API Key**：长字符串，以 `eyJ...` 或 `sb_publishable_...` 开头

> ⚠️ 注意：同页面下面还有 `service_role` `secret` key，**千万不要复制那个**，那是后端管理员密钥，泄露会出大事。我们只用 `anon public`。

## Step 5 · 填到你的 demo 里

按 [README.md](./README.md) 第 3 步把这两个值填进 `window.PIN_COMMENTS`：

```html
<script>
  window.PIN_COMMENTS = {
    url: 'https://xxxxx.supabase.co',           // ← Project URL 粘这里
    anonKey: 'eyJhbGc...或 sb_publishable_...',  // ← anon public key 粘这里
    projectKey: 'my-demo'                        // ← 自己起一个名字
  };
</script>
```

## Step 6 · 验证

- 浏览器打开你的 demo 页面
- 按 F12 看 Console，**没有红色 `[pin-comments]` 报错**就 OK
- 右下角应该有「💬 评论」按钮
- 试着点一下，落个 Pin，写个评论，发送
- 换个浏览器（或开无痕）打开同一页面，应能看到刚才的 Pin

如果验证不通过，看[「常见问题」](#常见问题)。

---

## 后续维护

### 给新 demo 接入（共用同一个 Supabase 项目）

后续做新 demo，**不需要再建 Supabase 项目、不需要再跑 SQL**。直接：

1. 复制 `pin-comments.js` 到新项目
2. 在 HTML 里加 snippet，**保持 `url` 和 `anonKey` 不变**，只改 `projectKey`：

   ```js
   window.PIN_COMMENTS = {
     url: 'https://xxxxx.supabase.co',     // ← 同一个
     anonKey: 'eyJ...',                     // ← 同一个
     projectKey: 'another-demo'             // ← 改成新的
   };
   ```

不同 `projectKey` 的评论数据完全隔离，不会窜。

### 清空某个 projectKey 的所有评论

Supabase SQL Editor 里跑：

```sql
delete from comment_pins where project_key = 'my-demo';
-- comment_messages 会因为 on delete cascade 自动清掉
```

### 看现在有多少条评论 / 占多少空间

- `Database > Tables > comment_pins` / `comment_messages`：看条目数
- `Settings > Usage`：看总占用、Realtime 消息量

免费层限额 500MB DB / 200 万 Realtime 消息每月。一条评论约 200 字节，能存 200 万条。

---

## 加固方案（如果你担心被恶意删评论）

当前 RLS 配置允许任何人删评论，简单粗暴。如果你的评审范围比较敏感、或担心同事乱按 delete，可以选一个：

### 方案 A：禁止匿名删除（推荐）

在 SQL Editor 跑：

```sql
drop policy "anon can delete comment pins" on public.comment_pins;
drop policy "anon can delete comment messages" on public.comment_messages;
```

跑完后任何人都不能删评论了。需要清理评论时你自己进 Supabase Dashboard 手动操作。

### 方案 B：只允许作者删（需要前端配合改造）

需要把 `created_by` 当作认证身份，并配合 Supabase Auth。属于复杂改造，超出本 skill 范围。

### 方案 C：限制 anon key 来源域名

Supabase 不直接支持。可以加一层 Cloudflare Worker / 边缘函数代理，但这又是另一个故事。

---

## 常见问题

### Q: Console 报 `Failed to fetch` 或 `CORS`

通常是 `url` 写错了（带了多余的 `/` 或路径）。`url` 应该正好是 `https://xxxxx.supabase.co`，**不要**带 `/rest/v1` 这类后缀。

### Q: 右下角没有按钮

打开 Console 看：
- 没有 `[pin-comments] 缺少 projectKey` 警告 → JS 没加载，检查 `<script src>` 路径
- 有这个警告 → 你的 `window.PIN_COMMENTS` 配置漏了 `projectKey`

### Q: 评论能落库但实时同步不工作

去 Supabase Dashboard → `Database > Replication`，确认 `comment_pins` 和 `comment_messages` 都启用了 Realtime（应该已经被 SQL 自动启用）。如果没有，手动开一下。

### Q: 我的 anon key 不小心提交到 GitHub 了

不算泄露，anon key 设计上就是给前端的（前端必须能访问到才能用 Supabase）。担心的话，可以在 Dashboard `Project Settings > API` 重新生成一对新 key，旧的会立刻失效。

### Q: 我可以同时用多个 Supabase 项目吗

可以。比如把演示给客户的 demo 放一个独立项目，内部 demo 共享一个项目。每个 demo 用对应的 `url` + `anonKey` 即可。

### Q: 不想用 Supabase，能用别的后端吗

`pin-comments.js` 跟 Supabase 是耦合的。如果想换 Firebase / 自建后端，需要改 `fetchPins / insertPin / setupRealtime` 等几个函数。改造量小但不在本 skill 默认能力内。
