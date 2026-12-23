/**
 * S1 服务申请与档案端路由（成员A 提需求，组长合并维护）。
 * 移动端 H5，默认适老大字（elder: true），底部导航项由 nav 配置。
 */
export default {
  path: '/s1',
  component: () => import('@/layouts/MobileLayout.vue'),
  meta: {
    role: 's1',
    endTitle: '服务申请与档案',
    elder: true,
    nav: [{ label: '首页', path: '/s1' }],
  },
  children: [
    {
      path: '',
      name: 's1-sample',
      component: () => import('@/views/s1/SamplePage.vue'),
      meta: { title: '样板页' },
    },
  ],
}
