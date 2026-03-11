<template>
  <AppLayout>
    <div class="space-y-6">
      <div v-if="loading" class="flex justify-center py-12">
        <div
          class="h-8 w-8 animate-spin rounded-full border-2 border-primary-500 border-t-transparent"
        ></div>
      </div>

      <div v-else-if="subscriptions.length === 0" class="card p-12 text-center">
        <div
          class="mx-auto mb-4 flex h-16 w-16 items-center justify-center rounded-full bg-gray-100 dark:bg-dark-700"
        >
          <Icon name="creditCard" size="xl" class="text-gray-400" />
        </div>
        <h3 class="mb-2 text-lg font-semibold text-gray-900 dark:text-white">
          {{ t('userSubscriptions.noActiveSubscriptions') }}
        </h3>
        <p class="text-gray-500 dark:text-dark-400">
          {{ t('userSubscriptions.noActiveSubscriptionsDesc') }}
        </p>
      </div>

      <div v-else class="grid gap-6 xl:grid-cols-2">
        <article
          v-for="subscription in sortedSubscriptions"
          :key="subscription.id"
          class="subscription-card"
        >
          <div class="subscription-card-header">
            <div class="flex items-center gap-4">
              <div class="subscription-icon-wrap">
                <Icon :name="getPlanIcon(subscription)" size="md" class="text-violet-200" />
              </div>
              <div>
                <h3 class="text-xl font-semibold text-white">
                  {{ getSubscriptionTitle(subscription) }}
                </h3>
                <p class="mt-1 text-sm text-slate-400">
                  {{ getSubscriptionSubtitle(subscription) }}
                </p>
              </div>
            </div>

            <span
              class="rounded-full border border-emerald-400/20 bg-emerald-400/10 px-3 py-1 text-sm font-medium text-emerald-300"
            >
              {{ t(`userSubscriptions.status.${subscription.status}`) }}
            </span>
          </div>

          <div class="space-y-5 p-6">
            <div class="flex items-center justify-between gap-4 text-sm">
              <span class="text-slate-400">{{ t('userSubscriptions.expires') }}</span>
              <span :class="getExpirationClass(subscription.expires_at)">
                {{ formatExpirationDate(subscription.expires_at) }}
              </span>
            </div>

            <template v-if="getPrimaryWindow(subscription)">
              <div class="space-y-3">
                <div class="flex items-center justify-between gap-4">
                  <span class="text-lg font-semibold text-white">
                    {{ t(`userSubscriptions.${getPrimaryWindow(subscription)?.labelKey}`) }}
                  </span>
                  <span class="text-base text-slate-300">
                    {{ formatUsd(getPrimaryWindow(subscription)?.used || 0) }} / {{ formatUsd(getPrimaryWindow(subscription)?.limit || 0) }}
                  </span>
                </div>

                <div class="h-3 overflow-hidden rounded-full bg-slate-700/70">
                  <div
                    class="h-full rounded-full bg-gradient-to-r from-amber-400 to-orange-500 transition-all duration-300"
                    :style="{ width: `${getPrimaryWindow(subscription)?.percentage || 0}%` }"
                  ></div>
                </div>

                <p class="text-sm text-slate-400">
                  {{ t('userSubscriptions.resetIn', { time: getPrimaryWindow(subscription)?.resetText || t('userSubscriptions.windowNotActive') }) }}
                </p>
              </div>
            </template>

            <div
              v-else
              class="rounded-2xl border border-emerald-400/20 bg-emerald-400/10 px-4 py-4"
            >
              <div class="flex items-center gap-3">
                <span class="text-3xl leading-none text-emerald-300">∞</span>
                <div>
                  <p class="font-medium text-emerald-200">
                    {{ t('userSubscriptions.unlimited') }}
                  </p>
                  <p class="mt-1 text-sm text-emerald-100/80">
                    {{ t('userSubscriptions.unlimitedDesc') }}
                  </p>
                </div>
              </div>
            </div>
          </div>
        </article>
      </div>
    </div>
  </AppLayout>
</template>

<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useI18n } from 'vue-i18n'
import { useAppStore } from '@/stores/app'
import subscriptionsAPI from '@/api/subscriptions'
import type { UserSubscription } from '@/types'
import AppLayout from '@/components/layout/AppLayout.vue'
import Icon from '@/components/icons/Icon.vue'
import { findPurchasePlanByGroup } from '@/utils/purchase'

type UsageWindowKey = 'daily' | 'weekly' | 'monthly'

interface SubscriptionUsageWindow {
  labelKey: UsageWindowKey
  used: number
  limit: number
  percentage: number
  resetText: string
}

const { t } = useI18n()
const appStore = useAppStore()

const subscriptions = ref<UserSubscription[]>([])
const loading = ref(true)

const sortedSubscriptions = computed(() =>
  [...subscriptions.value].sort((left, right) => {
    const leftExpiresAt = left.expires_at ? new Date(left.expires_at).getTime() : Number.MAX_SAFE_INTEGER
    const rightExpiresAt = right.expires_at ? new Date(right.expires_at).getTime() : Number.MAX_SAFE_INTEGER
    return leftExpiresAt - rightExpiresAt
  })
)

async function loadSubscriptions() {
  try {
    loading.value = true
    subscriptions.value = await subscriptionsAPI.getActiveSubscriptions()
  } catch (error) {
    console.error('Failed to load subscriptions:', error)
    appStore.showError(t('userSubscriptions.failedToLoad'))
  } finally {
    loading.value = false
  }
}

function getSubscriptionTitle(subscription: UserSubscription): string {
  return findPurchasePlanByGroup(subscription.group)?.title
    || subscription.group?.name
    || `Group #${subscription.group_id}`
}

function getSubscriptionSubtitle(subscription: UserSubscription): string {
  const matchedPlan = findPurchasePlanByGroup(subscription.group)
  if (matchedPlan) return matchedPlan.subtitle
  return subscription.group?.description || t('userSubscriptions.activePlan')
}

function getPlanIcon(subscription: UserSubscription) {
  const matchedPlan = findPurchasePlanByGroup(subscription.group)
  return matchedPlan?.icon || 'creditCard'
}

function formatUsd(value: number): string {
  return `$${(value || 0).toFixed(2)}`
}

function formatSlashDate(value: string | null): string {
  if (!value) return t('userSubscriptions.noExpiration')
  const date = new Date(value)
  if (Number.isNaN(date.getTime())) return t('userSubscriptions.noExpiration')

  const year = date.getFullYear()
  const month = String(date.getMonth() + 1).padStart(2, '0')
  const day = String(date.getDate()).padStart(2, '0')
  return `${year}/${month}/${day}`
}

function startOfDay(date: Date): Date {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate())
}

function getExpirationRelativeLabel(expiresAt: string | null): string {
  if (!expiresAt) return ''
  const now = new Date()
  const expires = new Date(expiresAt)
  if (Number.isNaN(expires.getTime())) return ''

  const diffDays = Math.round(
    (startOfDay(expires).getTime() - startOfDay(now).getTime()) / (1000 * 60 * 60 * 24)
  )

  if (diffDays < 0) return t('userSubscriptions.status.expired')
  if (diffDays === 0) return t('userSubscriptions.today')
  if (diffDays === 1) return t('userSubscriptions.tomorrow')
  return t('userSubscriptions.daysRemainingShort', { days: diffDays })
}

function formatExpirationDate(expiresAt: string | null): string {
  if (!expiresAt) return t('userSubscriptions.noExpiration')

  const dateText = formatSlashDate(expiresAt)
  const relative = getExpirationRelativeLabel(expiresAt)
  return relative ? `${dateText} (${relative})` : dateText
}

function getExpirationClass(expiresAt: string | null): string {
  if (!expiresAt) return 'text-slate-300'
  const now = new Date()
  const expires = new Date(expiresAt)
  if (Number.isNaN(expires.getTime())) return 'text-slate-300'

  const diffDays = Math.round(
    (startOfDay(expires).getTime() - startOfDay(now).getTime()) / (1000 * 60 * 60 * 24)
  )

  if (diffDays <= 1) return 'font-medium text-rose-400'
  if (diffDays <= 3) return 'font-medium text-amber-300'
  return 'font-medium text-slate-200'
}

function formatResetCountdown(windowStart: string | null, labelKey: UsageWindowKey): string {
  if (!windowStart) return t('userSubscriptions.windowNotActive')

  const start = new Date(windowStart)
  if (Number.isNaN(start.getTime())) return t('userSubscriptions.windowNotActive')

  const now = new Date()
  const end = new Date(start.getTime())
  switch (labelKey) {
    case 'daily':
      end.setHours(end.getHours() + 24)
      break
    case 'weekly':
      end.setHours(end.getHours() + 24 * 7)
      break
    case 'monthly':
      end.setDate(end.getDate() + 30)
      break
  }

  const diffMs = end.getTime() - now.getTime()
  if (diffMs <= 0) return t('userSubscriptions.windowNotActive')

  const diffSeconds = Math.floor(diffMs / 1000)
  const days = Math.floor(diffSeconds / 86400)
  const hours = Math.floor((diffSeconds % 86400) / 3600)
  const minutes = Math.floor((diffSeconds % 3600) / 60)

  if (days > 0) return `${days}d ${hours}h`
  if (hours > 0) return `${hours}h ${minutes}m`
  return `${Math.max(minutes, 1)}m`
}

function buildUsageWindow(
  labelKey: UsageWindowKey,
  used: number,
  limit: number | null | undefined,
  windowStart: string | null
): SubscriptionUsageWindow | null {
  if (!limit || limit <= 0) return null

  return {
    labelKey,
    used: used || 0,
    limit,
    percentage: Math.min(((used || 0) / limit) * 100, 100),
    resetText: formatResetCountdown(windowStart, labelKey)
  }
}

function getPrimaryWindow(subscription: UserSubscription): SubscriptionUsageWindow | null {
  return (
    buildUsageWindow(
      'daily',
      subscription.daily_usage_usd,
      subscription.group?.daily_limit_usd,
      subscription.daily_window_start
    )
    || buildUsageWindow(
      'weekly',
      subscription.weekly_usage_usd,
      subscription.group?.weekly_limit_usd,
      subscription.weekly_window_start
    )
    || buildUsageWindow(
      'monthly',
      subscription.monthly_usage_usd,
      subscription.group?.monthly_limit_usd,
      subscription.monthly_window_start
    )
  )
}

onMounted(() => {
  loadSubscriptions()
})
</script>

<style scoped>
.subscription-card {
  @apply overflow-hidden rounded-[1.75rem] border border-slate-700/70;
  @apply bg-[linear-gradient(135deg,#081525_0%,#10223a_55%,#0c1930_100%)];
  @apply shadow-[0_24px_64px_rgba(2,8,23,0.4)];
}

.subscription-card-header {
  @apply flex items-center justify-between gap-4 border-b border-slate-700/70 p-6;
}

.subscription-icon-wrap {
  @apply flex h-12 w-12 items-center justify-center rounded-2xl;
  @apply bg-gradient-to-br from-violet-500/30 to-fuchsia-500/20;
  @apply ring-1 ring-violet-400/20;
}
</style>
