import { createRouter, createWebHistory } from 'vue-router'
import s1Routes from './modules/s1'
import s2Routes from './modules/s2'
import s3Routes from './modules/s3'
import { clearAuth, getRole, getToken } from '@/utils/auth'

const routes = [
  { path: '/', redirect: '/login' },
  {
    path: '/login',
    name: 'login',
    component: () => import('@/views/Login.vue'),
    meta: { public: true, title: '登录' },
  },
  s1Routes,
  s2Routes,
  s3Routes,
  { path: '/:pathMatch(.*)*', redirect: '/login' },
]

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes,
  scrollBehavior: () => ({ top: 0 }),
})

/**
 * 登录态守卫：需 JWT（hc_token）与所属端（hc_role，由登录接口返回）；未登录跳登录页并携带 redirect，
 * 已登录访问 /login 回到所属端，跨端访问回到本端首页（ADMIN 后端放行三端接口，前端仍按 s3 进入）。
 */
router.beforeEach((to) => {
  const token = getToken()
  const role = getRole()
  if (to.meta.public) {
    if (to.name === 'login' && token && role) {
      return `/${role}`
    }
    return true
  }
  if (!token || !role) {
    clearAuth()
    return { path: '/login', query: { redirect: to.fullPath } }
  }
  if (to.meta.role && to.meta.role !== role) {
    return `/${role}`
  }
  return true
})

router.afterEach((to) => {
  const base = '居家养老管理系统'
  document.title = to.meta.endTitle ? `${to.meta.endTitle} · ${base}` : `${to.meta.title || ''} · ${base}`
})

export default router
