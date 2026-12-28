#!/usr/bin/env node
/**
 * Apple refuses a build whose App Intents use certain words, only after the upload and by e-mail (90626, "Invalid Siri
 * Support. App Intent description … cannot contain "apple""; it cost the first widget build, 1.0 (6)). This reads
 * every intent's title and description from the sources and fails on those words before anything is built.
 *
 *   node scripts/check-intents.mjs
 */
import { readdirSync, readFileSync } from 'node:fs'
import { dirname, join, relative } from 'node:path'
import { fileURLToPath } from 'node:url'

const ROOT = join(dirname(fileURLToPath(import.meta.url)), '..')
const REFUSED = /apple/i

const files = ['DriveVerse', 'DriveVerseWidgets'].flatMap((dir) =>
  readdirSync(join(ROOT, dir), { recursive: true }).filter((f) => f.endsWith('.swift')).map((f) => join(ROOT, dir, f)))

let read = 0
const bad = []
for (const file of files) {
  const source = readFileSync(file, 'utf8')
  const strings = [
    ...source.matchAll(/IntentDescription\(\s*"((?:[^"\\]|\\.)*)"/g),
    ...source.matchAll(/\btitle\s*:\s*LocalizedStringResource\s*=\s*"((?:[^"\\]|\\.)*)"/g)
  ]
  for (const m of strings) {
    read += 1
    if (REFUSED.test(m[1])) bad.push(`${relative(ROOT, file)}:${source.slice(0, m.index).split('\n').length}: "${m[1]}"`)
  }
}
if (read === 0) bad.push('no App Intent found: has the way they are written changed?')
if (bad.length) {
  console.error(`Apple would refuse the build for these App Intent texts:\n  ${bad.join('\n  ')}`)
  process.exit(1)
}
console.log(`${read} App Intent titles and descriptions: none with a word Apple refuses`)
