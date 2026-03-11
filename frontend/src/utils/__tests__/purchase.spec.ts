import { describe, expect, it } from 'vitest'
import {
  buildPurchaseCheckoutUrl,
  calculatePurchaseTotal,
  clampPurchaseQuantity,
  createLocalPurchaseOrderNo,
  formatCny,
  purchasePlans
} from '../purchase'

describe('purchase utils', () => {
  it('clamps quantity to supported range', () => {
    expect(clampPurchaseQuantity(0)).toBe(1)
    expect(clampPurchaseQuantity(3.8)).toBe(3)
    expect(clampPurchaseQuantity(120)).toBe(99)
  })

  it('calculates total amount with precision', () => {
    expect(calculatePurchaseTotal(2.9, 3)).toBe(8.7)
    expect(calculatePurchaseTotal(40, 2)).toBe(80)
  })

  it('formats CNY display labels', () => {
    expect(formatCny(40)).toBe('¥40')
    expect(formatCny(2.9)).toBe('¥2.9')
  })

  it('creates deterministic local order numbers', () => {
    const orderNo = createLocalPurchaseOrderNo(new Date(2026, 2, 10, 12, 34, 56, 78))
    expect(orderNo).toBe('PO20260310123456078')
  })

  it('builds checkout url with purchase metadata', () => {
    const url = buildPurchaseCheckoutUrl({
      baseUrl: 'https://example.com/checkout',
      userId: 12,
      authToken: 'token-abc',
      theme: 'dark',
      lang: 'zh-CN',
      plan: purchasePlans[2],
      quantity: 2,
      paymentMethod: 'wechat'
    })

    const parsed = new URL(url)
    expect(parsed.searchParams.get('user_id')).toBe('12')
    expect(parsed.searchParams.get('token')).toBe('token-abc')
    expect(parsed.searchParams.get('theme')).toBe('dark')
    expect(parsed.searchParams.get('lang')).toBe('zh-CN')
    expect(parsed.searchParams.get('ui_mode')).toBe('embedded')
    expect(parsed.searchParams.get('plan_code')).toBe('MONTH_135')
    expect(parsed.searchParams.get('quantity')).toBe('2')
    expect(parsed.searchParams.get('amount_cny')).toBe('120')
    expect(parsed.searchParams.get('payment_method')).toBe('wechat')
  })
})
