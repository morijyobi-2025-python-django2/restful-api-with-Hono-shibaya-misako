import { Hono } from 'hono'
import { serve } from '@hono/node-server'

const app = new Hono()

let items = [
  { id: 1, name: 'Sample Item' }
]

app.get('/items', (c) => c.json(items))

app.get('/items/:id', (c) => {
  const id = Number(c.req.param('id'))
  const item = items.find((i) => i.id === id)
  return item ? c.json(item) : c.json({ error: 'Not found' }, 404)
})

app.post('/items', async (c) => {
  const body = await c.req.json()
  const id = items.length ? Math.max(...items.map((i) => i.id)) + 1 : 1
  const item = { id, ...body }
  items.push(item)
  return c.json(item, 201)
})

app.put('/items/:id', async (c) => {
  const id = Number(c.req.param('id'))
  const body = await c.req.json()
  const idx = items.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  items[idx] = { id, ...body }
  return c.json(items[idx])
})

app.delete('/items/:id', (c) => {
  const id = Number(c.req.param('id'))
  const idx = items.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  const deleted = items.splice(idx, 1)[0]
  return c.json(deleted)
})

const port = process.env.PORT || 3000
console.log(`Listening on http://localhost:${port}`)
serve(app.fetch, { port: Number(port) })
