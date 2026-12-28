<script setup>
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { logout } from '@/api/common/auth'
import { clearAuth, getUser } from '@/utils/auth'

const route = useRoute()
const router = useRouter()
const endTitle = computed(() => route.meta.endTitle || '运营与监管')
const pageTitle = computed(() => route.meta.title || '')
const user = getUser()

// 侧边栏菜单由组长按 S3 子路由统一补充；成员C 新增页面后提需求合并
const menus = [{ path: '/s3', title: '工作台' }]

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
  <div class="hc-pc-layout">
    <header class="hc-pc-header">
      <div class="hc-pc-header__brand">
        居家养老管理系统
        <span class="hc-pc-header__end">运营与监管端</span>
      </div>
      <div class="hc-pc-header__right">
        <span v-if="user" class="hc-pc-header__user">{{ user.name }}（{{ user.roleName }}）</span>
        <button type="button" class="hc-pc-header__link" @click="handleLogout">退出登录</button>
      </div>
    </header>

    <div class="hc-pc-body">
      <aside class="hc-pc-sider">
        <div class="hc-pc-sider__title">{{ endTitle }}</div>
        <el-menu :default-active="route.path" router class="hc-pc-menu">
          <el-menu-item v-for="item in menus" :key="item.path" :index="item.path">
            {{ item.title }}
          </el-menu-item>
        </el-menu>
      </aside>

      <section class="hc-pc-main">
        <el-breadcrumb class="hc-pc-breadcrumb" separator="/">
          <el-breadcrumb-item>{{ endTitle }}</el-breadcrumb-item>
          <el-breadcrumb-item v-if="pageTitle">{{ pageTitle }}</el-breadcrumb-item>
        </el-breadcrumb>
        <div class="hc-pc-content">
          <router-view />
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.hc-pc-layout {
  display: flex;
  flex-direction: column;
  min-width: 1280px;
  min-height: 100vh;
  background: var(--hc-color-bg-page);
}

.hc-pc-header {
  position: sticky;
  top: 0;
  z-index: 10;
  display: flex;
  align-items: center;
  justify-content: space-between;
  height: var(--hc-header-height);
  padding: 0 var(--hc-space-5);
  background: var(--hc-color-bg-header);
  box-shadow: var(--hc-shadow-header);
}

.hc-pc-header__brand {
  display: flex;
  align-items: center;
  gap: var(--hc-space-3);
  font-size: var(--hc-font-size-lg);
  font-weight: 600;
  color: var(--hc-color-text-primary);
}

.hc-pc-header__end {
  padding: 2px 10px;
  border-radius: var(--hc-radius-pill);
  background: var(--hc-color-primary-soft);
  color: var(--hc-color-primary);
  font-size: var(--hc-font-size-xs);
  font-weight: 500;
}

.hc-pc-header__right {
  display: flex;
  align-items: center;
  gap: var(--hc-space-4);
}

.hc-pc-header__user {
  font-size: var(--hc-font-size-sm);
  color: var(--hc-color-text-secondary);
}

.hc-pc-header__link {
  padding: 0;
  border: none;
  background: none;
  font-family: inherit;
  font-size: var(--hc-font-size-sm);
  color: var(--hc-color-text-secondary);
  cursor: pointer;
}

.hc-pc-header__link:hover {
  color: var(--hc-color-primary);
}

.hc-pc-body {
  display: flex;
  flex: 1;
  min-height: 0;
}

.hc-pc-sider {
  flex: none;
  width: var(--hc-sider-width);
  padding: var(--hc-space-4) var(--hc-space-3);
  background: var(--hc-color-bg-sider);
  color: var(--hc-color-text-inverse);
}

.hc-pc-sider__title {
  padding: 0 var(--hc-space-3) var(--hc-space-3);
  font-size: var(--hc-font-size-base);
  font-weight: 600;
  opacity: 0.9;
}

.hc-pc-menu {
  border-right: none;
  --el-menu-bg-color: transparent;
  --el-menu-text-color: rgba(255, 255, 255, 0.75);
  --el-menu-active-color: var(--hc-color-text-inverse);
  --el-menu-hover-bg-color: rgba(255, 255, 255, 0.08);
}

.hc-pc-menu :deep(.el-menu-item) {
  height: 44px;
  margin-bottom: var(--hc-space-1);
  border-radius: var(--hc-radius-md);
  line-height: 44px;
}

.hc-pc-menu :deep(.el-menu-item.is-active) {
  background: var(--hc-color-primary);
}

.hc-pc-main {
  display: flex;
  flex: 1;
  flex-direction: column;
  gap: var(--hc-space-4);
  min-width: 0;
  padding: var(--hc-space-5);
}

.hc-pc-content {
  flex: 1;
}
</style>
