import request from '@/api/request'

export function getOrderStatusLogs(orderNo) {
  return request.get(`/common/orders/${orderNo}/status-logs`)
}
