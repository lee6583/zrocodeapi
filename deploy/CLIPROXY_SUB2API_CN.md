# Sub2API × CLIProxyAPI 接入说明

这个方案里，`Sub2API` 负责：

- 用户注册 / 登录
- 套餐对应的订阅分组
- 给每个用户签发自己的子 API Key
- 让用户在自己的 Codex / OpenAI Compatible 客户端里只填写你的网关地址 + 自己的子 Key

`CLIProxyAPI` 负责：

- 作为真正的上游 OpenAI Compatible 服务
- 用你的上游地址 `https://cliproxyapi-hbg5.onrender.com`
- 用你的上游 Key `lyfzsx2005`

## 已预置的套餐映射

初始化脚本会创建 4 个订阅分组，对应你本地 `cliproxy-reseller-mvp` 里的套餐：

- `DAY_90` → `CLIProxy 天卡 90 刀额度`
- `MONTH_90` → `CLIProxy 月卡 90 刀额度`
- `MONTH_135` → `CLIProxy 月卡 135 刀额度`
- `MONTH_200` → `CLIProxy 月卡 200 刀额度`
- `MONTH_300` → `CLIProxy 月卡 300 刀额度`

这些分组都挂到同一个 OpenAI API Key 上游账号，统一转发到 `CLIProxyAPI`。

## 一键启动

在仓库根目录运行：

```bash
bash /Users/lee6583/Desktop/sub2api/deploy/start_cliproxy_sub2api.sh
```

启动完成后会生成两个本地文件：

- `/Users/lee6583/Desktop/sub2api/deploy/.env`
- `/Users/lee6583/Desktop/sub2api/deploy/.cliproxy-sub2api.env`

默认会保留你现有的 `Sub2API` 首页和后台入口，不再强制把站点首页改成 `CLIProxy` 欢迎页。
如果你确实需要那套欢迎页文案，再显式设置：

```bash
APPLY_SITE_BRANDING=true bash /Users/lee6583/Desktop/sub2api/deploy/start_cliproxy_sub2api.sh
```

如果你要直接启用站内原生“充值 / 订阅”页（即使还没配置外部收银台 URL），可以这样启动：

```bash
PURCHASE_SUBSCRIPTION_ENABLED=true bash /Users/lee6583/Desktop/sub2api/deploy/start_cliproxy_sub2api.sh
```

第二个文件里会保存：

- 管理员登录信息
- Admin API Key
- 套餐分组 ID
- 演示用户账号
- 演示子 Key

## 用户实际使用方式

用户购买成功后，需要先获得某个订阅分组，然后用户自己进入 Sub2API 后台创建子 Key。

客户端配置时，填写：

- `base_url`: `http://你的主机:8084/v1`
- `api_key`: 用户自己的子 API Key

也可以用：

- `Authorization: Bearer <用户子 Key>`

## 支付回调应该怎么接

Sub2API 已经有现成的 Admin API 可接支付成功回调。

推荐两种方式：

- 直接分配订阅：`POST /api/v1/admin/subscriptions/assign`
- 或通过兑换码体系：`POST /api/v1/admin/redeem-codes/create-and-redeem`

如果你后面要把 `cliproxy-reseller-mvp` 改成真正给 `Sub2API` 发放套餐，核心就是在“支付成功”后调用这两个接口之一，而不是继续让 `cliproxy-reseller-mvp` 自己签发子 Key。

## 手动发放套餐示例

假设你已经拿到：

- `user_id=123`
- `Admin API Key`
- `MONTH_90` 对应的分组 ID

可以直接调用：

```bash
curl -X POST "http://127.0.0.1:8084/api/v1/admin/subscriptions/assign" \
  -H "x-api-key: 你的Admin API Key" \
  -H "Content-Type: application/json" \
  -d '{
    "user_id": 123,
    "group_id": 这里填MONTH_90分组ID,
    "validity_days": 30,
    "notes": "payment success"
  }'
```

也可以直接用我加好的脚本：

```bash
bash /Users/lee6583/Desktop/sub2api/deploy/grant_cliproxy_package.sh 123 MONTH_90 "payment success"
```

## 你当前这套结构的推荐架构

- `Sub2API`：对外卖套餐、管用户、管子 Key
- `CLIProxyAPI`：作为真实上游
- 你的支付站：支付成功后调用 `Sub2API Admin API`

这样最终对用户暴露的只有：

- 你的 `Sub2API` 地址
- 用户自己的子 Key

而不是你的上游大 Key。
