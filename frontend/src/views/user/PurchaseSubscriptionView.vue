<template>
  <AppLayout>
    <div class="space-y-6">
      <div v-if="loading" class="card flex min-h-[420px] items-center justify-center">
        <div class="h-10 w-10 animate-spin rounded-full border-2 border-primary-500 border-t-transparent"></div>
      </div>

      <div
        v-else-if="!purchaseEnabled"
        class="card flex min-h-[420px] items-center justify-center p-10 text-center"
      >
        <div class="max-w-md">
          <div
            class="mx-auto mb-4 flex h-14 w-14 items-center justify-center rounded-full bg-gray-100 dark:bg-dark-700"
          >
            <Icon name="creditCard" size="lg" class="text-gray-400" />
          </div>
          <h3 class="text-lg font-semibold text-gray-900 dark:text-white">
            {{ t('purchase.notEnabledTitle') }}
          </h3>
          <p class="mt-2 text-sm text-gray-500 dark:text-dark-400">
            {{ t('purchase.notEnabledDesc') }}
          </p>
        </div>
      </div>

      <template v-else>
        <section class="purchase-hero">
          <div class="purchase-hero-glow purchase-hero-glow-left"></div>
          <div class="purchase-hero-glow purchase-hero-glow-right"></div>

          <div class="relative grid gap-8 lg:grid-cols-[1.4fr_0.9fr]">
            <div class="relative z-10">
              <div class="mb-4 inline-flex items-center gap-2 rounded-full border border-white/15 bg-white/10 px-4 py-1.5 text-xs font-medium text-white/80 backdrop-blur">
                <Icon name="sparkles" size="sm" class="text-primary-200" />
                {{ t('purchase.heroBadge') }}
              </div>

              <h1 class="max-w-3xl text-3xl font-semibold tracking-tight text-white md:text-5xl">
                {{ t('purchase.heroTitle') }}
              </h1>
              <p class="mt-4 max-w-2xl text-sm leading-7 text-slate-300 md:text-base">
                {{ t('purchase.heroDescription') }}
              </p>

              <div class="mt-6 flex flex-wrap gap-3">
                <div
                  v-for="item in heroHighlights"
                  :key="item.key"
                  class="inline-flex items-center gap-2 rounded-2xl border border-white/10 bg-white/10 px-4 py-2 text-sm text-white/85 backdrop-blur"
                >
                  <Icon :name="item.icon" size="sm" class="text-primary-200" />
                  <span>{{ item.label }}</span>
                </div>
              </div>
            </div>

            <div class="relative z-10 purchase-summary-panel">
              <div class="flex items-center justify-between gap-3">
                <div>
                  <p class="text-xs uppercase tracking-[0.24em] text-primary-200/80">
                    {{ t('purchase.summaryLabel') }}
                  </p>
                  <p class="mt-2 text-xl font-semibold text-white">
                    {{ t('purchase.summaryTitle') }}
                  </p>
                </div>
                <div class="rounded-2xl bg-white/10 p-3 text-primary-100">
                  <Icon name="calculator" size="lg" />
                </div>
              </div>

              <div class="mt-5 space-y-3">
                <div class="purchase-summary-row">
                  <span>{{ t('purchase.currentUser') }}</span>
                  <strong>{{ currentUserLabel }}</strong>
                </div>
                <div class="purchase-summary-row">
                  <span>{{ t('purchase.availablePlans') }}</span>
                  <strong>{{ plans.length }} {{ t('purchase.planUnit') }}</strong>
                </div>
                <div class="purchase-summary-row">
                  <span>{{ t('purchase.checkoutStatus') }}</span>
                  <strong>{{ hasExternalCheckout ? t('purchase.checkoutReady') : t('purchase.checkoutNativeMode') }}</strong>
                </div>
              </div>

              <div class="mt-5 rounded-2xl border border-white/10 bg-black/15 p-4 text-sm text-slate-300">
                <p class="font-medium text-white">{{ t('purchase.summaryHintTitle') }}</p>
                <p class="mt-1 leading-6">
                  {{ hasExternalCheckout ? t('purchase.summaryHintConfigured') : t('purchase.summaryHintNative') }}
                </p>
              </div>
            </div>
          </div>
        </section>

        <section class="grid gap-4 xl:grid-cols-5 md:grid-cols-2">
          <article
            v-for="plan in plans"
            :key="plan.id"
            class="purchase-plan-card group"
            :class="{ 'purchase-plan-card-featured': plan.featured }"
          >
            <div class="purchase-plan-header" :class="plan.accent">
              <div class="flex items-start justify-between gap-4">
                <div>
                  <span class="purchase-plan-badge">{{ plan.badge }}</span>
                  <h2 class="mt-3 text-xl font-semibold text-white">
                    {{ plan.title }}
                  </h2>
                  <p class="mt-2 text-sm text-white/80">
                    {{ plan.subtitle }}
                  </p>
                </div>

                <div class="rounded-2xl bg-white/15 p-3 text-white shadow-lg backdrop-blur">
                  <Icon :name="plan.icon" size="lg" />
                </div>
              </div>
            </div>

            <div class="flex flex-1 flex-col p-5">
              <div class="mb-4">
                <div class="flex items-end gap-2">
                  <span class="text-3xl font-semibold text-gray-900 dark:text-white">
                    {{ formatCny(plan.priceCny) }}
                  </span>
                  <span class="pb-1 text-sm text-gray-500 dark:text-dark-400">
                    / {{ plan.validityDays === 1 ? t('purchase.oneDay') : t('purchase.thirtyDays') }}
                  </span>
                </div>
                <p class="mt-2 text-sm text-gray-500 dark:text-dark-400">
                  {{ t('purchase.quotaLabel', { quota: plan.quotaUsd }) }}
                </p>
              </div>

              <div class="mb-5 grid grid-cols-2 gap-3 rounded-2xl bg-gray-50 p-3 dark:bg-dark-900/60">
                <div>
                  <p class="text-xs text-gray-500 dark:text-dark-400">{{ t('purchase.panelValidity') }}</p>
                  <p class="mt-1 text-sm font-semibold text-gray-900 dark:text-white">
                    {{ plan.validityDays }} {{ t('purchase.dayUnit') }}
                  </p>
                </div>
                <div>
                  <p class="text-xs text-gray-500 dark:text-dark-400">{{ t('purchase.panelQuota') }}</p>
                  <p class="mt-1 text-sm font-semibold text-gray-900 dark:text-white">
                    {{ plan.quotaUsd }} USD
                  </p>
                </div>
              </div>

              <ul class="mb-6 space-y-3 text-sm text-gray-600 dark:text-dark-300">
                <li
                  v-for="feature in plan.features"
                  :key="feature"
                  class="flex items-start gap-2"
                >
                  <span class="mt-1 rounded-full bg-emerald-100 p-1 text-emerald-600 dark:bg-emerald-500/15 dark:text-emerald-400">
                    <Icon name="check" size="xs" :stroke-width="2.5" />
                  </span>
                  <span>{{ feature }}</span>
                </li>
              </ul>

              <button class="btn btn-primary mt-auto w-full" @click="openCheckout(plan)">
                <Icon name="creditCard" size="sm" />
                {{ t('purchase.buyNow') }}
              </button>
            </div>
          </article>
        </section>

        <section class="grid gap-4 lg:grid-cols-[1.3fr_0.7fr]">
          <div class="card p-6">
            <div class="flex items-center gap-3">
              <div class="rounded-2xl bg-primary-100 p-3 text-primary-600 dark:bg-primary-500/15 dark:text-primary-300">
                <Icon name="badge" size="lg" />
              </div>
              <div>
                <h3 class="text-lg font-semibold text-gray-900 dark:text-white">
                  {{ t('purchase.processTitle') }}
                </h3>
                <p class="mt-1 text-sm text-gray-500 dark:text-dark-400">
                  {{ t('purchase.processDescription') }}
                </p>
              </div>
            </div>

            <div class="mt-5 grid gap-4 md:grid-cols-3">
              <div
                v-for="step in processSteps"
                :key="step.key"
                class="rounded-2xl border border-gray-100 bg-gray-50/80 p-4 dark:border-dark-700 dark:bg-dark-900/40"
              >
                <div class="mb-3 inline-flex h-9 w-9 items-center justify-center rounded-full bg-white text-sm font-semibold text-primary-600 shadow-sm dark:bg-dark-800 dark:text-primary-300">
                  {{ step.index }}
                </div>
                <h4 class="font-medium text-gray-900 dark:text-white">{{ step.title }}</h4>
                <p class="mt-2 text-sm leading-6 text-gray-500 dark:text-dark-400">
                  {{ step.description }}
                </p>
              </div>
            </div>
          </div>

          <div class="card p-6">
            <h3 class="text-lg font-semibold text-gray-900 dark:text-white">
              {{ t('purchase.tipsTitle') }}
            </h3>
            <ul class="mt-4 space-y-3 text-sm leading-6 text-gray-600 dark:text-dark-300">
              <li
                v-for="tip in purchaseTips"
                :key="tip.key"
                class="flex items-start gap-3"
              >
                <span class="mt-1 rounded-full bg-primary-100 p-1 text-primary-600 dark:bg-primary-500/15 dark:text-primary-300">
                  <Icon name="check" size="xs" :stroke-width="2.5" />
                </span>
                <span>{{ tip.label }}</span>
              </li>
            </ul>

            <a
              v-if="hasExternalCheckout"
              :href="purchaseSubscriptionUrl"
              target="_blank"
              rel="noopener noreferrer"
              class="btn btn-secondary mt-5 w-full"
            >
              <Icon name="externalLink" size="sm" />
              {{ t('purchase.openInNewTab') }}
            </a>
          </div>
        </section>
      </template>
    </div>

    <BaseDialog
      :show="showCheckoutDialog"
      :title="dialogTitle"
      width="wide"
      :close-on-click-outside="true"
      @close="closeCheckout"
    >
      <template v-if="selectedPlan">
        <div v-if="localOrder" class="space-y-5">
          <div class="rounded-3xl bg-gradient-to-br from-emerald-500 via-teal-500 to-cyan-600 p-6 text-white">
            <div class="flex items-center justify-between gap-4">
              <div>
                <p class="text-xs uppercase tracking-[0.24em] text-white/80">
                  {{ t('purchase.orderCreatedTag') }}
                </p>
                <h3 class="mt-2 text-2xl font-semibold">
                  {{ t('purchase.orderCreatedTitle') }}
                </h3>
                <p class="mt-2 text-sm text-white/85">
                  {{ t('purchase.orderCreatedDesc') }}
                </p>
              </div>
              <div class="rounded-2xl bg-white/15 p-4 backdrop-blur">
                <Icon name="check" size="xl" :stroke-width="2.5" />
              </div>
            </div>
          </div>

          <div class="grid gap-4 md:grid-cols-2">
            <div class="rounded-2xl border border-gray-100 bg-gray-50 p-5 dark:border-dark-700 dark:bg-dark-900/50">
              <p class="text-xs uppercase tracking-[0.16em] text-gray-500 dark:text-dark-400">
                {{ t('purchase.orderInfo') }}
              </p>
              <div class="mt-4 space-y-3 text-sm">
                <div class="purchase-order-row">
                  <span>{{ t('purchase.orderNo') }}</span>
                  <strong>{{ localOrder.orderNo }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.selectedPlan') }}</span>
                  <strong>{{ localOrder.plan.title }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.paymentMethod') }}</span>
                  <strong>{{ selectedPaymentMethod?.label }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.totalAmount') }}</span>
                  <strong>{{ formatCny(localOrder.amountCny) }}</strong>
                </div>
              </div>
            </div>

            <div class="rounded-2xl border border-gray-100 bg-gray-50 p-5 dark:border-dark-700 dark:bg-dark-900/50">
              <p class="text-xs uppercase tracking-[0.16em] text-gray-500 dark:text-dark-400">
                {{ t('purchase.deliveryInfo') }}
              </p>
              <div class="mt-4 space-y-3 text-sm">
                <div class="purchase-order-row">
                  <span>{{ t('purchase.currentUser') }}</span>
                  <strong>{{ currentUserLabel }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.panelQuantity') }}</span>
                  <strong>x{{ localOrder.quantity }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.panelQuota') }}</span>
                  <strong>{{ totalQuota }} USD</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('userSubscriptions.expires') }}</span>
                  <strong>{{ formatPurchasedExpiration(localOrder.expiresAt) }}</strong>
                </div>
              </div>
            </div>
          </div>

          <div class="rounded-2xl border border-emerald-200 bg-emerald-50 px-4 py-3 text-sm text-emerald-800 dark:border-emerald-500/20 dark:bg-emerald-500/10 dark:text-emerald-200">
            {{ t('purchase.purchaseSuccessHint') }}
          </div>
        </div>

        <div v-else class="grid gap-5 lg:grid-cols-[1.1fr_0.9fr]">
          <div class="overflow-hidden rounded-3xl border border-gray-100 bg-white dark:border-dark-700 dark:bg-dark-900/50">
            <div class="bg-gradient-to-r p-6 text-white" :class="selectedPlan.accent">
              <div class="flex items-start justify-between gap-4">
                <div>
                  <span class="purchase-plan-badge bg-white/15 text-white">
                    {{ selectedPlan.badge }}
                  </span>
                  <h3 class="mt-3 text-2xl font-semibold">{{ selectedPlan.title }}</h3>
                  <p class="mt-2 text-sm text-white/85">
                    {{ selectedPlan.subtitle }}
                  </p>
                </div>
                <div class="rounded-2xl bg-white/15 p-3 backdrop-blur">
                  <Icon :name="selectedPlan.icon" size="lg" />
                </div>
              </div>

              <div class="mt-5 flex items-end gap-2">
                <span class="text-4xl font-semibold">{{ formatCny(selectedPlan.priceCny) }}</span>
                <span class="pb-1 text-sm text-white/85">
                  / {{ selectedPlan.validityDays }} {{ t('purchase.dayUnit') }}
                </span>
              </div>
            </div>

            <div class="p-6">
              <div class="grid grid-cols-3 gap-3 rounded-2xl bg-gray-50 p-4 text-center dark:bg-dark-950/60">
                <div>
                  <p class="text-xs text-gray-500 dark:text-dark-400">{{ t('purchase.panelQuota') }}</p>
                  <p class="mt-1 text-sm font-semibold text-gray-900 dark:text-white">
                    {{ selectedPlan.quotaUsd }} USD
                  </p>
                </div>
                <div>
                  <p class="text-xs text-gray-500 dark:text-dark-400">{{ t('purchase.panelValidity') }}</p>
                  <p class="mt-1 text-sm font-semibold text-gray-900 dark:text-white">
                    {{ selectedPlan.validityDays }} {{ t('purchase.dayUnit') }}
                  </p>
                </div>
                <div>
                  <p class="text-xs text-gray-500 dark:text-dark-400">{{ t('purchase.panelCode') }}</p>
                  <p class="mt-1 text-sm font-semibold text-gray-900 dark:text-white">
                    {{ selectedPlan.code }}
                  </p>
                </div>
              </div>

              <ul class="mt-5 space-y-3 text-sm text-gray-600 dark:text-dark-300">
                <li
                  v-for="feature in selectedPlan.features"
                  :key="feature"
                  class="flex items-start gap-2"
                >
                  <span class="mt-1 rounded-full bg-emerald-100 p-1 text-emerald-600 dark:bg-emerald-500/15 dark:text-emerald-400">
                    <Icon name="check" size="xs" :stroke-width="2.5" />
                  </span>
                  <span>{{ feature }}</span>
                </li>
              </ul>
            </div>
          </div>

          <div class="space-y-5">
            <div class="rounded-3xl border border-gray-100 bg-gray-50 p-5 dark:border-dark-700 dark:bg-dark-900/40">
              <div class="flex items-center justify-between gap-4">
                <div>
                  <p class="text-xs uppercase tracking-[0.16em] text-gray-500 dark:text-dark-400">
                    {{ t('purchase.paymentPanelTitle') }}
                  </p>
                  <h4 class="mt-2 text-lg font-semibold text-gray-900 dark:text-white">
                    {{ t('purchase.configureOrder') }}
                  </h4>
                </div>
                <div class="rounded-2xl bg-white p-3 text-primary-600 shadow-sm dark:bg-dark-800 dark:text-primary-300">
                  <Icon name="creditCard" size="lg" />
                </div>
              </div>

              <div class="mt-5">
                <label class="input-label">{{ t('purchase.panelQuantity') }}</label>
                <div class="flex items-center gap-3">
                  <button class="purchase-stepper-btn" @click="decreaseQuantity" :disabled="quantity <= 1">
                    <Icon name="minus" size="sm" />
                  </button>
                  <input
                    :value="quantity"
                    type="number"
                    min="1"
                    max="99"
                    class="input text-center text-base font-semibold"
                    @input="handleQuantityInput"
                  />
                  <button class="purchase-stepper-btn" @click="increaseQuantity" :disabled="quantity >= 99">
                    <Icon name="plus" size="sm" />
                  </button>
                </div>

                <div class="mt-3 flex flex-wrap gap-2">
                  <button
                    v-for="quickQuantity in quickQuantities"
                    :key="quickQuantity"
                    class="purchase-quick-quantity"
                    :class="{ 'purchase-quick-quantity-active': quantity === quickQuantity }"
                    @click="setQuantity(quickQuantity)"
                  >
                    x{{ quickQuantity }}
                  </button>
                </div>
              </div>

              <div class="mt-5">
                <label class="input-label">{{ t('purchase.paymentMethod') }}</label>
                <div class="grid gap-3 sm:grid-cols-2">
                  <button
                    v-for="method in paymentMethods"
                    :key="method.id"
                    class="purchase-method-card"
                    :class="{ 'purchase-method-card-active': paymentMethod === method.id }"
                    @click="paymentMethod = method.id"
                  >
                    <div class="flex items-center gap-3">
                      <div
                        class="flex h-11 w-11 items-center justify-center rounded-2xl bg-gradient-to-r text-sm font-semibold text-white shadow-md"
                        :class="method.accent"
                      >
                        {{ method.iconText }}
                      </div>
                      <div class="text-left">
                        <div class="font-medium text-gray-900 dark:text-white">
                          {{ method.label }}
                        </div>
                        <div class="text-xs text-gray-500 dark:text-dark-400">
                          {{ method.description }}
                        </div>
                      </div>
                    </div>
                    <span class="purchase-method-check">
                      <Icon v-if="paymentMethod === method.id" name="check" size="xs" :stroke-width="2.5" />
                    </span>
                  </button>
                </div>
              </div>
            </div>

            <div class="rounded-3xl border border-gray-100 bg-white p-5 dark:border-dark-700 dark:bg-dark-900/40">
              <p class="text-xs uppercase tracking-[0.16em] text-gray-500 dark:text-dark-400">
                {{ t('purchase.orderSummaryTitle') }}
              </p>
              <div class="mt-4 space-y-3 text-sm text-gray-600 dark:text-dark-300">
                <div class="purchase-order-row">
                  <span>{{ t('purchase.selectedPlan') }}</span>
                  <strong>{{ selectedPlan.title }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.panelQuantity') }}</span>
                  <strong>x{{ quantity }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.unitPrice') }}</span>
                  <strong>{{ formatCny(selectedPlan.priceCny) }}</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.panelQuota') }}</span>
                  <strong>{{ totalQuota }} USD</strong>
                </div>
                <div class="purchase-order-row">
                  <span>{{ t('purchase.totalValidity') }}</span>
                  <strong>{{ totalValidityDays }} {{ t('purchase.dayUnit') }}</strong>
                </div>
              </div>

              <div class="mt-4 rounded-2xl bg-gray-50 px-4 py-3 dark:bg-dark-950/60">
                <div class="flex items-center justify-between gap-4">
                  <span class="text-sm text-gray-500 dark:text-dark-400">
                    {{ t('purchase.totalAmount') }}
                  </span>
                  <span class="text-3xl font-semibold text-gray-900 dark:text-white">
                    {{ formatCny(totalAmount) }}
                  </span>
                </div>
              </div>

              <div
                class="mt-4 rounded-2xl px-4 py-3 text-sm"
                :class="hasExternalCheckout
                  ? 'border border-emerald-200 bg-emerald-50 text-emerald-800 dark:border-emerald-500/20 dark:bg-emerald-500/10 dark:text-emerald-200'
                  : 'border border-cyan-200 bg-cyan-50 text-cyan-800 dark:border-cyan-500/20 dark:bg-cyan-500/10 dark:text-cyan-200'"
              >
                {{ hasExternalCheckout ? t('purchase.externalReadyHint') : t('purchase.nativeReadyHint') }}
              </div>
            </div>
          </div>
        </div>
      </template>

      <template #footer>
        <div class="flex w-full items-center justify-between gap-3">
          <template v-if="localOrder">
            <button class="btn btn-secondary" @click="copyOrderDetails">
              <Icon name="copy" size="sm" />
              {{ t('purchase.copyOrder') }}
            </button>
            <div class="flex items-center gap-3">
              <button class="btn btn-secondary" @click="resetCheckout">
                {{ t('purchase.buyAnother') }}
              </button>
              <button class="btn btn-primary" @click="goToSubscriptions">
                {{ t('purchase.viewMySubscriptions') }}
              </button>
            </div>
          </template>

          <template v-else>
            <button class="btn btn-secondary" @click="closeCheckout">
              {{ t('common.cancel') }}
            </button>
            <button class="btn btn-primary" :disabled="submitting || !selectedPlan" @click="submitCheckout">
              <div
                v-if="submitting"
                class="h-4 w-4 animate-spin rounded-full border-2 border-white border-t-transparent"
              ></div>
              <Icon v-else name="creditCard" size="sm" />
              {{ submitting ? t('purchase.processing') : t('purchase.payNow') }}
            </button>
          </template>
        </div>
      </template>
    </BaseDialog>
  </AppLayout>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { useI18n } from 'vue-i18n'
import { useAppStore, useAuthStore } from '@/stores'
import subscriptionsAPI from '@/api/subscriptions'
import AppLayout from '@/components/layout/AppLayout.vue'
import BaseDialog from '@/components/common/BaseDialog.vue'
import Icon from '@/components/icons/Icon.vue'
import { useClipboard } from '@/composables/useClipboard'
import { detectTheme } from '@/utils/embedded-url'
import { formatDateOnly } from '@/utils/format'
import {
  buildPurchaseCheckoutUrl,
  calculatePurchaseTotal,
  clampPurchaseQuantity,
  createLocalPurchaseOrderNo,
  formatCny,
  purchasePaymentMethods,
  purchasePlans,
  type PurchasePaymentMethodId,
  type PurchasePlan,
} from '@/utils/purchase'

interface LocalOrderDraft {
  orderNo: string
  plan: PurchasePlan
  quantity: number
  amountCny: number
  paymentMethod: PurchasePaymentMethodId
  expiresAt: string | null
}

const { t, locale } = useI18n()
const appStore = useAppStore()
const authStore = useAuthStore()
const router = useRouter()
const { copyToClipboard } = useClipboard()

const loading = ref(false)
const showCheckoutDialog = ref(false)
const selectedPlan = ref<PurchasePlan | null>(null)
const quantity = ref(1)
const paymentMethod = ref<PurchasePaymentMethodId>('alipay')
const submitting = ref(false)
const localOrder = ref<LocalOrderDraft | null>(null)

const plans = purchasePlans
const paymentMethods = purchasePaymentMethods
const quickQuantities = [1, 2, 3, 5]

const purchaseEnabled = computed(() => {
  return appStore.cachedPublicSettings?.purchase_subscription_enabled ?? false
})

const purchaseSubscriptionUrl = computed(() => {
  return (appStore.cachedPublicSettings?.purchase_subscription_url || '').trim()
})

const hasExternalCheckout = computed(() => {
  return purchaseSubscriptionUrl.value.startsWith('http://') || purchaseSubscriptionUrl.value.startsWith('https://')
})

const currentUserLabel = computed(() => {
  return authStore.user?.email || authStore.user?.username || `#${authStore.user?.id ?? '--'}`
})

const dialogTitle = computed(() => {
  return selectedPlan.value
    ? t('purchase.checkoutDialogTitle', { plan: selectedPlan.value.title })
    : t('purchase.title')
})

const selectedPaymentMethod = computed(() => {
  return paymentMethods.find((item) => item.id === paymentMethod.value) ?? paymentMethods[0]
})

const totalAmount = computed(() => {
  if (!selectedPlan.value) return 0
  return calculatePurchaseTotal(selectedPlan.value.priceCny, quantity.value)
})

const totalQuota = computed(() => {
  if (!selectedPlan.value) return 0
  return selectedPlan.value.quotaUsd * clampPurchaseQuantity(quantity.value)
})

const totalValidityDays = computed(() => {
  if (!selectedPlan.value) return 0
  return selectedPlan.value.validityDays * clampPurchaseQuantity(quantity.value)
})

const heroHighlights = computed(() => [
  { key: 'dedicated-key', icon: 'sparkles' as const, label: t('purchase.highlightDedicatedKey') },
  { key: 'instant-open', icon: 'bolt' as const, label: t('purchase.highlightInstant') },
  { key: 'quantity-support', icon: 'calculator' as const, label: t('purchase.highlightQuantity') },
])

const processSteps = computed(() => [
  {
    key: 'choose',
    index: '01',
    title: t('purchase.processChooseTitle'),
    description: t('purchase.processChooseDesc')
  },
  {
    key: 'checkout',
    index: '02',
    title: t('purchase.processCheckoutTitle'),
    description: t('purchase.processCheckoutDesc')
  },
  {
    key: 'deliver',
    index: '03',
    title: t('purchase.processDeliverTitle'),
    description: t('purchase.processDeliverDesc')
  }
])

const purchaseTips = computed(() => [
  { key: 'tip-1', label: t('purchase.tipDedicated') },
  { key: 'tip-2', label: t('purchase.tipQuantity') },
  { key: 'tip-3', label: t('purchase.tipSupport') }
])

function setQuantity(value: number) {
  quantity.value = clampPurchaseQuantity(value)
}

function openCheckout(plan: PurchasePlan) {
  selectedPlan.value = plan
  quantity.value = 1
  paymentMethod.value = 'alipay'
  localOrder.value = null
  showCheckoutDialog.value = true
}

function closeCheckout() {
  if (submitting.value) return
  showCheckoutDialog.value = false
}

function resetCheckout() {
  localOrder.value = null
  quantity.value = 1
  paymentMethod.value = 'alipay'
}

function decreaseQuantity() {
  setQuantity(quantity.value - 1)
}

function increaseQuantity() {
  setQuantity(quantity.value + 1)
}

function handleQuantityInput(event: Event) {
  const nextValue = Number((event.target as HTMLInputElement).value)
  setQuantity(nextValue)
}

function buildCheckoutUrl() {
  if (!selectedPlan.value || !hasExternalCheckout.value) return ''
  return buildPurchaseCheckoutUrl({
    baseUrl: purchaseSubscriptionUrl.value,
    userId: authStore.user?.id,
    authToken: authStore.token,
    theme: detectTheme(),
    lang: locale.value,
    plan: selectedPlan.value,
    quantity: quantity.value,
    paymentMethod: paymentMethod.value
  })
}

function formatPurchasedExpiration(expiresAt: string | null): string {
  if (!expiresAt) return t('userSubscriptions.noExpiration')
  return formatDateOnly(expiresAt)
}

async function submitCheckout() {
  if (!selectedPlan.value) return

  submitting.value = true
  try {
    await new Promise((resolve) => setTimeout(resolve, 450))

    if (hasExternalCheckout.value) {
      const checkoutUrl = buildCheckoutUrl()
      if (!checkoutUrl) {
        throw new Error(t('purchase.checkoutUrlBuildFailed'))
      }

      const popup = window.open(checkoutUrl, '_blank', 'noopener,noreferrer')
      if (!popup) {
        window.location.href = checkoutUrl
      }
      appStore.showSuccess(t('purchase.redirectedToCheckout'))
      showCheckoutDialog.value = false
      return
    }

    const orderNo = createLocalPurchaseOrderNo()
    const result = await subscriptionsAPI.purchaseSubscription({
      plan_code: selectedPlan.value.code,
      quantity: clampPurchaseQuantity(quantity.value),
      payment_method: paymentMethod.value,
      client_order_no: orderNo
    })

    localOrder.value = {
      orderNo: result.order_no || orderNo,
      plan: selectedPlan.value,
      quantity: result.quantity,
      amountCny: result.total_amount_cny,
      paymentMethod: result.payment_method,
      expiresAt: result.subscription?.expires_at || null
    }
    appStore.showSuccess(t('purchase.purchaseSuccess'))
  } catch (error) {
    appStore.showError((error as Error)?.message || t('purchase.submitFailed'))
  } finally {
    submitting.value = false
  }
}

async function copyOrderDetails() {
  if (!localOrder.value) return

  const detailText = [
    `${t('purchase.orderNo')}: ${localOrder.value.orderNo}`,
    `${t('purchase.selectedPlan')}: ${localOrder.value.plan.title}`,
    `${t('purchase.panelQuantity')}: x${localOrder.value.quantity}`,
    `${t('purchase.paymentMethod')}: ${selectedPaymentMethod.value.label}`,
    `${t('purchase.totalAmount')}: ${formatCny(localOrder.value.amountCny)}`,
    `${t('userSubscriptions.expires')}: ${formatPurchasedExpiration(localOrder.value.expiresAt)}`
  ].join('\n')

  await copyToClipboard(detailText, t('purchase.orderCopied'))
}

async function goToSubscriptions() {
  showCheckoutDialog.value = false
  await router.push('/subscriptions')
}

onMounted(async () => {
  if (appStore.publicSettingsLoaded) return
  loading.value = true
  try {
    await appStore.fetchPublicSettings()
  } finally {
    loading.value = false
  }
})
</script>

<style scoped>
.purchase-hero {
  @apply relative overflow-hidden rounded-[2rem] p-6 md:p-8;
  @apply bg-gradient-to-br from-slate-950 via-slate-900 to-primary-950;
  @apply shadow-[0_30px_80px_rgba(15,23,42,0.38)];
}

.purchase-hero-glow {
  @apply absolute rounded-full blur-3xl;
}

.purchase-hero-glow-left {
  @apply -left-12 top-8 h-40 w-40 bg-primary-500/20;
}

.purchase-hero-glow-right {
  @apply -right-10 bottom-0 h-56 w-56 bg-cyan-400/15;
}

.purchase-summary-panel {
  @apply rounded-[1.75rem] border border-white/10 bg-white/10 p-6;
  @apply backdrop-blur-xl shadow-[0_18px_40px_rgba(15,23,42,0.18)];
}

.purchase-summary-row,
.purchase-order-row {
  @apply flex items-center justify-between gap-4;
}

.purchase-summary-row span {
  @apply text-slate-300 dark:text-dark-300;
}

.purchase-summary-row strong {
  @apply text-right font-medium text-white dark:text-white;
}

.purchase-order-row span {
  @apply text-gray-500 dark:text-dark-400;
}

.purchase-order-row strong {
  @apply text-right font-medium text-gray-900 dark:text-white;
}

.purchase-plan-card {
  @apply card flex h-full flex-col overflow-hidden border-gray-100;
  @apply hover:-translate-y-1 hover:border-primary-200 hover:shadow-card-hover;
}

.purchase-plan-card-featured {
  @apply ring-2 ring-primary-500/20;
}

.purchase-plan-header {
  @apply p-5;
}

.purchase-plan-badge {
  @apply inline-flex items-center rounded-full px-2.5 py-1 text-xs font-medium;
  @apply bg-white/90 text-slate-900 shadow-sm;
}

.purchase-stepper-btn {
  @apply btn btn-secondary btn-icon h-11 w-11 flex-shrink-0;
}

.purchase-quick-quantity {
  @apply rounded-xl border border-gray-200 bg-white px-3 py-1.5 text-sm font-medium text-gray-600 transition;
  @apply hover:border-primary-300 hover:text-primary-600 dark:border-dark-600 dark:bg-dark-800 dark:text-dark-300 dark:hover:border-primary-500 dark:hover:text-primary-300;
}

.purchase-quick-quantity-active {
  @apply border-primary-500 bg-primary-50 text-primary-600 dark:bg-primary-500/15 dark:text-primary-300;
}

.purchase-method-card {
  @apply flex items-center justify-between gap-3 rounded-2xl border border-gray-200 bg-white p-4 text-left transition;
  @apply hover:border-primary-300 hover:bg-primary-50/60 dark:border-dark-600 dark:bg-dark-800 dark:hover:border-primary-500 dark:hover:bg-primary-500/10;
}

.purchase-method-card-active {
  @apply border-primary-500 bg-primary-50 dark:bg-primary-500/10;
  box-shadow: 0 0 0 4px rgba(20, 184, 166, 0.08);
}

.purchase-method-check {
  @apply flex h-6 w-6 items-center justify-center rounded-full border border-gray-200 text-primary-600 dark:border-dark-500 dark:text-primary-300;
}
</style>
