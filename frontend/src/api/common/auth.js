import request from '@/api/request'

export function sendCode(phone) {
  return request.post('/common/auth/code', { phone })
}

export function login(data) {
  return request.post('/common/auth/login', data)
}

export function getMe() {
  return request.get('/common/auth/me')
}

export function logout() {
  return request.post('/common/auth/logout')
}

export function refreshToken() {
  return request.post('/common/auth/refresh')
}
