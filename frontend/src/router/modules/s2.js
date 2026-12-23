/**
 * S2 服务履约端路由（成员B 提需求，组长合并维护）。
 * 移动端 H5，护工工作台样式（大字、大按钮），底部导航项由 nav 配置。
 */
export default {
  path: '/s2',
  component: () => import('@/layouts/MobileLayout.vue'),
  meta: {
    role: 's2',
    endTitle: '服务履约',
    elder: false,
    nav: [{ label: '工单', path: '/s2' }],
  },
  children: [
    {
      path: '',
      name: 's2-sample',
      component: () => import('@/views/s2/SamplePage.vue'),
      meta: { title: '样板页' },
    },
  ],
}
