import { buildEmbeddedUrl } from './embedded-url'
import type { Group } from '@/types'

export type PurchasePlanCode = 'DAY_90' | 'MONTH_90' | 'MONTH_135' | 'MONTH_200' | 'MONTH_300'
export type PurchasePaymentMethodId = 'alipay' | 'wechat'

export interface PurchasePlan {
  id: string
  code: PurchasePlanCode
  title: string
  subtitle: string
  badge: string
  priceCny: number
  quotaUsd: number
  validityDays: number
  accent: string
  icon: 'bolt' | 'sparkles' | 'brain' | 'badge' | 'fire'
  featured?: boolean
  features: string[]
}

export interface PurchasePaymentMethod {
  id: PurchasePaymentMethodId
  label: string
  description: string
  iconText: string
  accent: string
}

export interface PurchaseCheckoutUrlOptions {
  baseUrl: string
  userId?: number
  authToken?: string | null
  theme?: 'light' | 'dark'
  lang?: string
  plan: PurchasePlan
  quantity: number
  paymentMethod: PurchasePaymentMethodId
}

export const purchasePlans: PurchasePlan[] = [
  {
    id: 'codex-90-day',
    code: 'DAY_90',
    title: '2.9元codex90刀体验天卡',
    subtitle: '1 天有效 / 90 USD 额度',
    badge: '新人体验',
    priceCny: 2.9,
    quotaUsd: 90,
    validityDays: 1,
    accent: 'from-cyan-500 via-sky-500 to-blue-600',
    icon: 'bolt',
    features: [
      '适合快速体验 Codex / OpenAI Compatible 客户端',
      '个人专属子 Key，不与管理员上游 Key 混用',
      '1 天有效期，90 美元额度'
    ]
  },
  {
    id: 'codex-90-month',
    code: 'MONTH_90',
    title: '40元codex90刀月卡',
    subtitle: '30 天有效 / 90 USD 额度',
    badge: '经典月卡',
    priceCny: 40,
    quotaUsd: 90,
    validityDays: 30,
    accent: 'from-emerald-500 via-teal-500 to-cyan-600',
    icon: 'sparkles',
    features: [
      '适合轻中度日常使用',
      '支持数量叠加购买，统一在支付面板结算',
      '30 天有效期，90 美元额度'
    ]
  },
  {
    id: 'codex-135-month',
    code: 'MONTH_135',
    title: '60元codex135刀月卡',
    subtitle: '30 天有效 / 135 USD 额度',
    badge: '热门推荐',
    priceCny: 60,
    quotaUsd: 135,
    validityDays: 30,
    accent: 'from-violet-500 via-fuchsia-500 to-pink-600',
    icon: 'brain',
    featured: true,
    features: [
      '性价比均衡，适合稳定高频使用',
      '单次购买即可满足大部分日常开发需求',
      '30 天有效期，135 美元额度'
    ]
  },
  {
    id: 'codex-200-month',
    code: 'MONTH_200',
    title: '80元codex200刀月卡',
    subtitle: '30 天有效 / 200 USD 额度',
    badge: '爆款首选',
    priceCny: 80,
    quotaUsd: 200,
    validityDays: 30,
    accent: 'from-amber-500 via-orange-500 to-rose-500',
    icon: 'badge',
    features: [
      '更适合团队主力账号或长时编码任务',
      '额度更充裕，适合多模型并行调试',
      '30 天有效期，200 美元额度'
    ]
  },
  {
    id: 'codex-300-month',
    code: 'MONTH_300',
    title: '160元codex300刀月卡',
    subtitle: '30 天有效 / 300 USD 额度',
    badge: '旗舰档位',
    priceCny: 160,
    quotaUsd: 300,
    validityDays: 30,
    accent: 'from-slate-700 via-slate-800 to-black',
    icon: 'fire',
    features: [
      '适合高并发重度使用场景',
      '更适合长上下文、多轮 Agent 编码工作流',
      '30 天有效期，300 美元额度'
    ]
  }
]

export const purchasePaymentMethods: PurchasePaymentMethod[] = [
  {
    id: 'alipay',
    label: '支付宝',
    description: '推荐桌面端扫码支付',
    iconText: '支',
    accent: 'from-sky-500 to-blue-600'
  },
  {
    id: 'wechat',
    label: '微信支付',
    description: '推荐手机端快速完成支付',
    iconText: '微',
    accent: 'from-emerald-500 to-green-600'
  }
]

export function clampPurchaseQuantity(value: number): number {
  if (!Number.isFinite(value)) return 1
  return Math.min(99, Math.max(1, Math.floor(value)))
}

export function findPurchasePlanByCode(code: PurchasePlanCode): PurchasePlan | undefined {
  return purchasePlans.find((item) => item.code === code)
}

export function findPurchasePlanByGroup(group?: Pick<Group, 'daily_limit_usd' | 'weekly_limit_usd' | 'monthly_limit_usd'> | null): PurchasePlan | null {
  if (!group) return null

  if (group.daily_limit_usd === 90 && !group.weekly_limit_usd && !group.monthly_limit_usd) {
    return findPurchasePlanByCode('DAY_90') ?? null
  }

  if (!group.daily_limit_usd && !group.weekly_limit_usd) {
    switch (group.monthly_limit_usd) {
      case 90:
        return findPurchasePlanByCode('MONTH_90') ?? null
      case 135:
        return findPurchasePlanByCode('MONTH_135') ?? null
      case 200:
        return findPurchasePlanByCode('MONTH_200') ?? null
      case 300:
        return findPurchasePlanByCode('MONTH_300') ?? null
      default:
        return null
    }
  }

  return null
}

export function calculatePurchaseTotal(priceCny: number, quantity: number): number {
  return Number((priceCny * clampPurchaseQuantity(quantity)).toFixed(2))
}

export function formatCny(amount: number): string {
  return `¥${Number.isInteger(amount) ? amount : amount.toFixed(1)}`
}

export function createLocalPurchaseOrderNo(now: Date = new Date()): string {
  const year = now.getFullYear()
  const month = String(now.getMonth() + 1).padStart(2, '0')
  const day = String(now.getDate()).padStart(2, '0')
  const hours = String(now.getHours()).padStart(2, '0')
  const minutes = String(now.getMinutes()).padStart(2, '0')
  const seconds = String(now.getSeconds()).padStart(2, '0')
  const millis = String(now.getMilliseconds()).padStart(3, '0')
  return `PO${year}${month}${day}${hours}${minutes}${seconds}${millis}`
}

export function buildPurchaseCheckoutUrl(options: PurchaseCheckoutUrlOptions): string {
  const {
    baseUrl,
    userId,
    authToken,
    theme = 'light',
    lang,
    plan,
    quantity,
    paymentMethod
  } = options

  const urlString = buildEmbeddedUrl(baseUrl, userId, authToken, theme, lang)
  if (!urlString) return ''

  try {
    const url = new URL(urlString)
    url.searchParams.set('plan_id', plan.id)
    url.searchParams.set('plan_code', plan.code)
    url.searchParams.set('plan_name', plan.title)
    url.searchParams.set('quantity', String(clampPurchaseQuantity(quantity)))
    url.searchParams.set('amount_cny', String(calculatePurchaseTotal(plan.priceCny, quantity)))
    url.searchParams.set('payment_method', paymentMethod)
    return url.toString()
  } catch {
    return urlString
  }
}
