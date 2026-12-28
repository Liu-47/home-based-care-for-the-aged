<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { logout } from '@/api/common/auth'
import { clearAuth } from '@/utils/auth'

const route = useRoute()
const router = useRouter()
const endTitle = computed(() => route.meta.endTitle || '居家养老')
const nav = computed(() => route.meta.nav || [])
const elder = computed(() => Boolean(route.meta.elder))
const elderXl = ref(false)

watch(
  () => route.meta.role,
  () => {
    elderXl.value = false
  },
)

const shellClass = computed(() => ({
  'hc-elder': elder.value && !elderXl.value,
  'hc-elder-xl': elder.value && elderXl.value,
}))

async function handleLogout() {
  try {
    await logout()
  } catch (e) {
    // 网络异常不阻塞退出，仍清除本地登录态
  }
  clearAuth()
  router.replace('/login')
}
</script>

<template>
  <div class="hc-mobile-shell" :class="shellClass">
    <header class="hc-mobile-header">
      <div class="hc-mobile-header__title">{{ endTitle }}</div>
      <div class="hc-mobile-header__actions">
        <button v-if="elder" type="button" class="hc-mobile-header__btn" @click="elderXl = !elderXl">
          {{ elderXl ? '恢复大字' : '超大字体' }}
        </button>
        <button type="button" class="hc-mobile-header__btn" @click="handleLogout">退出登录</button>
      </div>
    </header>

    <main class="hc-mobile-content">
      <router-view />
    </main>

    <nav v-if="nav.length" class="hc-mobile-tabbar">
      <router-link v-for="item in nav" :key="item.path" :to="item.path" class="hc-mobile-tabbar__item">
        {{ item.label }}
      </router-link>
    </nav>
  </div>
</template>

<style scoped>
.hc-mobile-shell {
  position: relative;
  display: flex;
  flex-direction: column;
  width: 100%;
  max-width: 480px;
  min-height: 100vh;
  min-height: 100dvh;
  margin: 0 auto;
  background: var(--hc-color-bg-page);
  color: var(--hc-color-text-primary);
  font-size: var(--hc-font-size-base);
}

.hc-mobile-header {
  position: sticky;
  top: 0;
  z-index: 10;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: var(--hc-space-2);
  min-height: var(--hc-header-height);
  padding: var(--hc-space-2) var(--hc-space-4);
  background: var(--hc-color-bg-header);
  box-shadow: var(--hc-shadow-header);
}

.hc-mobile-header__title {
  min-width: 0;
  overflow: hidden;
  font-size: var(--hc-font-size-base);
  font-weight: 600;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.hc-mobile-header__actions {
  display: flex;
  flex: none;
  align-items: center;
  gap: var(--hc-space-2);
}

.hc-mobile-header__btn {
  display: inline-flex;
  align-items: center;
  min-height: var(--hc-touch-min);
  padding: 0 10px;
  border: 1px solid var(--hc-color-border);
  border-radius: var(--hc-radius-pill);
  background: var(--hc-color-bg-card);
  color: var(--hc-color-text-secondary);
  font-family: inherit;
  font-size: var(--hc-font-size-sm);
  line-height: 1;
  cursor: pointer;
  white-space: nowrap;
}

.hc-mobile-content {
  flex: 1;
  padding: var(--hc-space-4);
  padding-bottom: calc(var(--hc-tabbar-height) + var(--hc-space-5));
}

.hc-mobile-tabbar {
  position: fixed;
  bottom: 0;
  left: 50%;
  z-index: 10;
  display: flex;
  width: 100%;
  max-width: 480px;
  height: var(--hc-tabbar-height);
  padding-bottom: env(safe-area-inset-bottom);
  transform: translateX(-50%);
  background: var(--hc-color-bg-card);
  box-shadow: 0 -1px 4px rgba(31, 42, 55, 0.08);
}

.hc-mobile-tabbar__item {
  display: flex;
  flex: 1;
  align-items: center;
  justify-content: center;
  color: var(--hc-color-text-secondary);
  font-size: var(--hc-font-size-base);
}

.hc-mobile-tabbar__item.router-link-active {
  color: var(--hc-color-primary);
  font-weight: 600;
}
</style>
