import { createRouter, createWebHistory } from 'vue-router'
import s1Routes from './modules/s1'
import s2Routes from './modules/s2'
import s3Routes from './modules/s3'

const routes = [
  { path: '/', redirect: '/login' },
  {
    path: '/login',
    name: 'login',
    component: () => import('@/views/Login.vue'),
    meta: { public: true, title: '入口' },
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
 * 占位守卫：按 localStorage 中的 hc_role 分流到对应端；组长接入 JWT 后替换为真实登录态。
 */
router.beforeEach((to) => {
  const role = localStorage.getItem('hc_role')
  if (to.meta.public) {
    return true
  }
  if (!role) {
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
