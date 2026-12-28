const TOKEN_KEY = 'hc_token'
const ROLE_KEY = 'hc_role'
const USER_KEY = 'hc_user'
const PERMISSIONS_KEY = 'hc_permissions'

export function getToken() {
  return localStorage.getItem(TOKEN_KEY)
}

export function getRole() {
  return localStorage.getItem(ROLE_KEY)
}

export function getUser() {
  try {
    const raw = localStorage.getItem(USER_KEY)
    return raw ? JSON.parse(raw) : null
  } catch (e) {
    return null
  }
}

export function getPermissions() {
  try {
    const raw = localStorage.getItem(PERMISSIONS_KEY)
    return raw ? JSON.parse(raw) : []
  } catch (e) {
    return []
  }
}

export function setAuth({ token, user, permissions = [] }) {
  localStorage.setItem(TOKEN_KEY, token)
  localStorage.setItem(ROLE_KEY, user.end || '')
  localStorage.setItem(USER_KEY, JSON.stringify(user))
  localStorage.setItem(PERMISSIONS_KEY, JSON.stringify(permissions))
}

export function clearAuth() {
  localStorage.removeItem(TOKEN_KEY)
  localStorage.removeItem(ROLE_KEY)
  localStorage.removeItem(USER_KEY)
  localStorage.removeItem(PERMISSIONS_KEY)
}

export function hasPermission(required) {
  if (!required) {
    return true
  }
  const permissions = getPermissions()
  if (permissions.includes('*')) {
    return true
  }
  const list = Array.isArray(required) ? required : [required]
  return list.some((item) => permissions.includes(item))
}
