import axios from 'axios'
import { ElMessage } from 'element-plus'
import { clearAuth, getToken } from '@/utils/auth'

/**
 * 统一请求封装（组长维护）：baseURL 为 /api，各端接口模块写 /common、/s1、/s2、/s3 前缀。
 * 请求自动携带 Authorization: Bearer <token>；统一解包 Result：code === 200 返回 data，
 * 401 清除登录态并回登录页，其余弹出 message 并 reject。
 */
const request = axios.create({
  baseURL: import.meta.env.VITE_API_BASE_URL || '/api',
  timeout: 15000,
})

request.interceptors.request.use((config) => {
  const token = getToken()
  if (token) {
    config.headers.Authorization = `Bearer ${token}`
  }
  return config
})

request.interceptors.response.use(
  (response) => {
    const body = response.data
    if (!body || typeof body.code !== 'number') {
      return body
    }
    if (body.code === 200) {
      return body.data
    }
    if (body.code === 401) {
      clearAuth()
      if (window.location.pathname !== '/login') {
        window.location.href = '/login'
      }
    }
    ElMessage.error(body.message || '请求失败')
    return Promise.reject(new Error(body.message || '请求失败'))
  },
  (error) => {
    ElMessage.error(error?.response?.data?.message || '网络异常，请稍后重试')
    return Promise.reject(error)
  },
)

export default request
