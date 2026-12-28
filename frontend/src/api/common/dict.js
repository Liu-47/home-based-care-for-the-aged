import request from '@/api/request'

export function getDicts() {
  return request.get('/common/dicts')
}

export function getDict(type) {
  return request.get(`/common/dicts/${type}`)
}
