import { test } from 'node:test'
import assert from 'node:assert/strict'
import { greet } from '../../src/greet.mjs'

test('greet says hello', () => {
  assert.equal(greet('Ada'), 'Hello, Ada!')
})

test('greet says bonjour in French', () => {
  assert.equal(greet('Ada', 'fr'), 'Bonjour, Ada!')
})

test('greet defaults to English without lang', () => {
  assert.equal(greet('Ada'), 'Hello, Ada!')
  assert.equal(greet('Ada', null), 'Hello, Ada!')
})

test('greet falls back to English for unknown lang', () => {
  for (const lang of ['xx', '', 'FR', ' fr', 'en']) {
    assert.equal(greet('Ada', lang), 'Hello, Ada!', `lang=${JSON.stringify(lang)}`)
  }
})

test('greet ignores inherited object keys as lang', () => {
  for (const lang of ['constructor', '__proto__', 'toString', 'hasOwnProperty']) {
    assert.equal(greet('Ada', lang), 'Hello, Ada!', `lang=${lang}`)
  }
})
