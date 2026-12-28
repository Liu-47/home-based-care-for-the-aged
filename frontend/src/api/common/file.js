import request from '@/api/request'

export function uploadFile(file) {
  const formData = new FormData()
  formData.append('file', file)
  return request.post('/common/files/upload', formData, {
    headers: { 'Content-Type': 'multipart/form-data' },
  })
}
