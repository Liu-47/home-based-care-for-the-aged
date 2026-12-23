/**
 * S3 运营与监管端路由（成员C 提需求，组长合并维护）。
 * PC 后台布局：顶栏 + 侧边栏 + 面包屑 + 内容区。
 */
export default {
  path: '/s3',
  component: () => import('@/layouts/PcLayout.vue'),
  meta: {
    role: 's3',
    endTitle: '运营与监管',
  },
  children: [
    {
      path: '',
      name: 's3-sample',
      component: () => import('@/views/s3/SamplePage.vue'),
      meta: { title: '样板页' },
    },
  ],
}
