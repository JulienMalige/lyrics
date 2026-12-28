#!/usr/bin/env node
/**
 * The Apple side of signing, by API; safe to run again. Registers the two bundle ids (the app, its widget extension)
 * with the App Groups capability, and makes an App Store profile for each on the team's distribution certificate,
 * kept in ~/.config/lyrics/ (folder 700, files 600; never in the repository).
 *
 *   node scripts/apple-setup.mjs            registers what is missing, makes a profile where none is active
 *   node scripts/apple-setup.mjs --renew    makes both profiles again, under the next number
 *
 * Changing an App ID in the portal (a capability, an App Group) turns its profile INVALID: run it again, then update
 * the two DIST_*PROFILE_BASE64 secrets (README.md, "Build and release"). The App Group itself and the App Store
 * Connect record have no API: Julien makes them by hand.
 */
import { chmodSync, mkdirSync, writeFileSync } from 'node:fs'
import { homedir } from 'node:os'
import { join } from 'node:path'
import { asc } from './asc.mjs'

const DIR = join(homedir(), '.config/lyrics')
const TARGETS = [
  { identifier: 'com.julienmalige.lyrics', name: 'Lyrics', profile: 'Lyrics iOS App Store', file: 'app' },
  { identifier: 'com.julienmalige.lyrics.widgets', name: 'Lyrics Widgets', profile: 'Lyrics Widgets iOS App Store', file: 'widgets' }
]
const CAPABILITIES = ['APP_GROUPS']
const renew = process.argv.includes('--renew')

const post = (path, data) => asc(path, { method: 'POST', body: JSON.stringify({ data }) })

/** The filter also matches longer identifiers (`…lyrics` finds `…lyrics.widgets`), hence the second look. */
async function bundleId ({ identifier, name }) {
  const { data } = await asc(`/v1/bundleIds?filter[identifier]=${identifier}&limit=200`)
  const found = data.find((b) => b.attributes.identifier === identifier)
  if (found) return found
  const made = await post('/v1/bundleIds', { type: 'bundleIds', attributes: { identifier, name, platform: 'IOS' } })
  console.log(`registered ${identifier} (${made.data.id})`)
  return made.data
}

async function capabilities (bundle) {
  const { data } = await asc(`/v1/bundleIds/${bundle.id}/bundleIdCapabilities`)
  const on = data.map((c) => c.attributes.capabilityType)
  for (const capabilityType of CAPABILITIES.filter((c) => !on.includes(c))) {
    await post('/v1/bundleIdCapabilities', {
      type: 'bundleIdCapabilities',
      attributes: { capabilityType },
      relationships: { bundleId: { data: { type: 'bundleIds', id: bundle.id } } }
    })
    console.log(`${bundle.attributes.identifier}: ${capabilityType} on`)
  }
}

/** The certificate whose private key is dist.p12 is the team's only DISTRIBUTION one; the longest-lived if it is renewed. */
async function certificate () {
  const { data } = await asc('/v1/certificates?filter[certificateType]=DISTRIBUTION&limit=50')
  const [newest] = data.sort((a, b) => b.attributes.expirationDate.localeCompare(a.attributes.expirationDate))
  if (!newest) throw new Error('no distribution certificate (TV Scores docs/release.md says how to make one)')
  return newest
}

async function profile (target, bundle, cert) {
  const { data } = await asc('/v1/profiles?filter[profileType]=IOS_APP_STORE&limit=200')
  const mine = data.filter((p) => p.attributes.name.replace(/ \d+$/, '') === target.profile)
  const active = mine.find((p) => p.attributes.profileState === 'ACTIVE')
  if (active && !renew) return active
  const name = mine.length ? `${target.profile} ${mine.length + 1}` : target.profile
  const made = await post('/v1/profiles', {
    type: 'profiles',
    attributes: { name, profileType: 'IOS_APP_STORE' },
    relationships: {
      bundleId: { data: { type: 'bundleIds', id: bundle.id } },
      certificates: { data: [{ type: 'certificates', id: cert.id }] }
    }
  })
  return made.data
}

/** The App Groups a profile allows, read from the plist inside its signature: what no API call reports. */
function appGroups (content) {
  const text = Buffer.from(content, 'base64').toString('latin1')
  const list = text.match(/<key>com\.apple\.security\.application-groups<\/key>\s*<array>([\s\S]*?)<\/array>/)
  return [...(list?.[1] ?? '').matchAll(/<string>(.*?)<\/string>/g)].map((m) => m[1])
}

try {
  mkdirSync(DIR, { recursive: true, mode: 0o700 })
  chmodSync(DIR, 0o700)
  const cert = await certificate()
  for (const target of TARGETS) {
    const bundle = await bundleId(target)
    await capabilities(bundle)
    const made = await profile(target, bundle, cert)
    const { name, expirationDate, profileContent } = made.attributes
    for (const [ext, body] of [['mobileprovision', Buffer.from(profileContent, 'base64')], ['profile.b64', profileContent]]) {
      const path = join(DIR, `${target.file}.${ext}`)
      writeFileSync(path, body, { mode: 0o600 })
      chmodSync(path, 0o600)
    }
    const groups = appGroups(profileContent)
    console.log(`${target.identifier} (${bundle.id}): profile "${name}" (${made.id}), until ${expirationDate.slice(0, 10)}, ` +
      `App Groups: ${groups.join(', ') || 'none yet'}`)
  }
} catch (err) {
  console.error(err.message)
  process.exit(1)
}
