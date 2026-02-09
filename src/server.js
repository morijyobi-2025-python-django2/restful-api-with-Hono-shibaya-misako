import { Hono } from 'hono'
import http from 'http'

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

// Syllabi endpoints (for test_api.sh compatibility)
let syllabi = [
  { id: 1, subject_name: 'Sample Syllabus', instructor: 'Sample Instructor', class_schedule: [] }
]

app.get('/syllabi', (c) => c.json(syllabi))

app.get('/syllabi/', (c) => c.json(syllabi))

app.get('/syllabi/:id', (c) => {
  const id = Number(c.req.param('id'))
  const item = syllabi.find((i) => i.id === id)
  return item ? c.json(item) : c.json({ error: 'Not found' }, 404)
})

app.get('/syllabi/:id/', (c) => {
  const id = Number(c.req.param('id'))
  const item = syllabi.find((i) => i.id === id)
  return item ? c.json(item) : c.json({ error: 'Not found' }, 404)
})

app.post('/syllabi', async (c) => {
  const body = await c.req.json()
  // require basic fields: subject_name, academic_year, instructor
  if (!body || !body.subject_name || !body.academic_year || !body.instructor) {
    return c.json({ error: 'Bad Request' }, 400)
  }
  const id = syllabi.length ? Math.max(...syllabi.map((i) => i.id)) + 1 : 1
  const item = { id, ...body }
  syllabi.push(item)
  return c.json(item, 201)
})

app.post('/syllabi/', async (c) => {
  const body = await c.req.json()
  if (!body || !body.subject_name || !body.academic_year || !body.instructor) {
    return c.json({ error: 'Bad Request' }, 400)
  }
  const id = syllabi.length ? Math.max(...syllabi.map((i) => i.id)) + 1 : 1
  const item = { id, ...body }
  syllabi.push(item)
  return c.json(item, 201)
})

app.put('/syllabi/:id', async (c) => {
  const id = Number(c.req.param('id'))
  const body = await c.req.json()
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi[idx] = { id, ...body }
  return c.json(syllabi[idx])
})

app.put('/syllabi/:id/', async (c) => {
  const id = Number(c.req.param('id'))
  const body = await c.req.json()
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi[idx] = { id, ...body }
  return c.json(syllabi[idx])
})

app.patch('/syllabi/:id', async (c) => {
  const id = Number(c.req.param('id'))
  const body = await c.req.json()
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi[idx] = { ...syllabi[idx], ...body }
  return c.json(syllabi[idx])
})

app.patch('/syllabi/:id/', async (c) => {
  const id = Number(c.req.param('id'))
  const body = await c.req.json()
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi[idx] = { ...syllabi[idx], ...body }
  return c.json(syllabi[idx])
})

app.delete('/syllabi/:id', (c) => {
  const id = Number(c.req.param('id'))
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi.splice(idx, 1)
  return new Response(null, { status: 204 })
})

app.delete('/syllabi/:id/', (c) => {
  const id = Number(c.req.param('id'))
  const idx = syllabi.findIndex((i) => i.id === id)
  if (idx === -1) return c.json({ error: 'Not found' }, 404)
  syllabi.splice(idx, 1)
  return new Response(null, { status: 204 })
})

const port = process.env.PORT || 8000

const server = http.createServer(async (req, res) => {
  const url = new URL(req.url, `http://${req.headers.host}`)
  const requestInit = {
    method: req.method,
    headers: req.headers
  }
  // When forwarding request body, Node 18+ undici requires duplex: 'half'
  if (!(req.method === 'GET' || req.method === 'HEAD')) {
    requestInit.body = req
    requestInit.duplex = 'half'
  }
  const request = new Request(url, requestInit)

  const response = await app.fetch(request)
  res.writeHead(response.status, Object.fromEntries(response.headers))
  const arrayBuffer = await response.arrayBuffer()
  res.end(Buffer.from(arrayBuffer))
})

server.listen(port, () => console.log(`Listening on http://localhost:${port}`))
