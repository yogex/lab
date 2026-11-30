import { randomUUID } from 'node:crypto'
import { expect, test } from '@playwright/test'
import { getPayload } from 'payload'
import config from '../../src/payload.config.js'
import { resetAccounts, userA } from '../helpers/accounts'

test('a newly registered account cannot create, update or delete media', async ({ request }) => {
  await resetAccounts()
  const payload = await getPayload({ config })
  const runId = randomUUID()
  const fixtureName = `media-fixture-${runId}.txt`
  const uploadName = `media-upload-${runId}.txt`
  const content = Buffer.from('Media fixture')
  const file = { name: fixtureName, mimetype: 'text/plain', data: content, size: content.length }

  try {
    const media = await payload.create({
      collection: 'media', file, data: { alt: 'Existing media' }, overrideAccess: true,
    })
    const path = `/api/media/${media.id}`
    expect((await request.get(path)).status()).toBe(200)

    expect((await request.post('/api/users', { data: userA })).status()).toBe(201)
    expect((await request.post('/api/users/login', { data: userA })).status()).toBe(200)

    const create = await request.post('/api/media', {
      multipart: {
        _payload: JSON.stringify({ alt: 'New media' }),
        file: { name: uploadName, mimeType: file.mimetype, buffer: file.data },
      },
    })
    expect.soft(create.status(), 'create media').toBe(403)
    expect.soft((await request.patch(path, { data: { alt: 'Changed media' } })).status(), 'update media').toBe(403)
    expect.soft((await request.delete(path)).status(), 'delete media').toBe(403)

    const existing = await request.get(path)
    expect(existing.status()).toBe(200)
    expect((await existing.json()).alt).toBe('Existing media')
  } finally {
    await payload.delete({
      collection: 'media', where: { filename: { in: [fixtureName, uploadName] } }, overrideAccess: true,
    })
  }
})
