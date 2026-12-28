#!/usr/bin/env node
/**
 * After the CI upload: waits for Apple to process the build, then gives it the top section of CHANGELOG.md as its
 * TestFlight "What to Test" note. A build Apple refuses never shows up, though its upload succeeded: this says why (else
 * only an e-mail does). The "Internal" group has every build, so no group is touched. Run on the VPS (no macOS minutes
 * spent waiting):
 *
 *   node scripts/testflight.mjs <build number>
 */
import { readFileSync } from 'node:fs'
import { dirname, join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { asc } from './asc.mjs'

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..')
const BUNDLE_ID = 'com.julienmalige.lyrics'
const LOCALE = 'en-US'

function note () {
  const lines = readFileSync(join(ROOT, 'CHANGELOG.md'), 'utf8').split('\n')
  const start = lines.findIndex((l) => /^## /.test(l))
  if (start === -1) return ''
  const rest = lines.slice(start + 1)
  const end = rest.findIndex((l) => /^## /.test(l))
  return (end === -1 ? rest : rest.slice(0, end)).join('\n').trim().slice(0, 4000)
}

const pause = (seconds) => new Promise((resolve) => setTimeout(resolve, seconds * 1000))

/** The API answers 401 now and then to a good token (2026-12-28, 22 minutes into a wait): ask again before giving up. */
async function get (path) {
  for (let attempt = 1; ; attempt++) {
    try {
      return await asc(path)
    } catch (err) {
      if (attempt === 4) throw err
      await pause(5 * attempt)
    }
  }
}

/** Looked up by bundle id: the filter also matches longer identifiers, hence the second look. */
async function appId () {
  const { data } = await get(`/v1/apps?filter[bundleId]=${BUNDLE_ID}`)
  const app = data.find((a) => a.attributes.bundleId === BUNDLE_ID)
  if (!app) throw new Error(`no app record for ${BUNDLE_ID} in App Store Connect yet`)
  return app.id
}

/** What Apple found wrong with an upload, if it refused it. */
async function refusal (app, version) {
  const { data } = await get(`/v1/apps/${app}/buildUploads?filter[cfBundleVersion]=${version}&limit=10`)
  const upload = data.find((u) => u.attributes.cfBundleVersion === String(version))
  if (upload?.attributes.state?.state !== 'FAILED') return null
  return upload.attributes.state.errors.map((e) => `  ${e.code}: ${e.description}`).join('\n')
}

async function waitForBuild (version, minutes = 30) {
  const app = await appId()
  const deadline = Date.now() + minutes * 60e3
  while (Date.now() < deadline) {
    const { data } = await get(`/v1/builds?filter[app]=${app}&sort=-uploadedDate&limit=20`)
    const build = data.find((b) => b.attributes.version === String(version))
    const state = build?.attributes.processingState
    if (state === 'VALID') return build
    const refused = await refusal(app, version)
    if (refused !== null || state === 'FAILED' || state === 'INVALID') {
      throw new Error(`Apple refused build ${version}:\n${refused ?? `  ${state}`}`)
    }
    console.log(`build ${version}: ${state ?? 'not in TestFlight yet'}`)
    await pause(30)
  }
  throw new Error(`build ${version} was not processed within ${minutes} minutes`)
}

async function setNote (build, text) {
  const { data } = await asc(`/v1/builds/${build.id}/betaBuildLocalizations`)
  const existing = data.find((l) => l.attributes.locale === LOCALE)
  if (existing) {
    await asc(`/v1/betaBuildLocalizations/${existing.id}`, {
      method: 'PATCH',
      body: JSON.stringify({ data: { type: 'betaBuildLocalizations', id: existing.id, attributes: { whatsNew: text } } })
    })
  } else {
    await asc('/v1/betaBuildLocalizations', {
      method: 'POST',
      body: JSON.stringify({
        data: {
          type: 'betaBuildLocalizations',
          attributes: { locale: LOCALE, whatsNew: text },
          relationships: { build: { data: { type: 'builds', id: build.id } } }
        }
      })
    })
  }
}

const version = process.argv[2]
if (!version) {
  console.error('usage: node scripts/testflight.mjs <build number>')
  process.exit(2)
}
try {
  const build = await waitForBuild(version)
  const text = note()
  if (text) await setNote(build, text)
  console.log(`build ${version} is ready in TestFlight${text ? ', with its note' : ''}`)
} catch (err) {
  console.error(err.message)
  process.exit(1)
}
