import { hasPermission } from '@/utils/auth'

/**
 * 按钮级权限指令（组长维护）：v-permission="'order:create'" 或 v-permission="['order:create', 'order:confirm']"
 * （满足任一权限点即可）。无权限时直接移除元素；ADMIN 的权限为 ['*']，恒放行。
 * 权限点由登录接口 /api/common/auth/login 返回并存入 localStorage。
 */
export const permission = {
  mounted(el, binding) {
    if (!binding.value) {
      return
    }
    if (!hasPermission(binding.value)) {
      el.parentNode && el.parentNode.removeChild(el)
    }
  },
}

export default permission
