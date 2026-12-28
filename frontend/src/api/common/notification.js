import request from '@/api/request'

export function getMyNotifications(params) {
  return request.get('/common/notifications', { params })
}

export function getUnreadCount() {
  return request.get('/common/notifications/unread-count')
}

export function markNotificationRead(id) {
  return request.put(`/common/notifications/${id}/read`)
}

export function markNotificationDone(id) {
  return request.put(`/common/notifications/${id}/done`)
}
