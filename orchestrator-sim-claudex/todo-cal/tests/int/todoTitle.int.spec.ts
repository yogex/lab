import { describe, expect, it } from 'vitest'
import { validateTitle } from '@/lib/todoTitle'

describe('validateTitle', () => {
  it('trims surrounding whitespace while retaining internal spaces', () => {
    expect(validateTitle('  Buy milk \n')).toEqual({ ok: true, value: 'Buy milk' })
    expect(validateTitle('a  b')).toEqual({ ok: true, value: 'a  b' })
  })

  it.each(['', '   ', '\t\n', undefined, null, 42])('requires a title for %j', (input) => {
    expect(validateTitle(input)).toEqual({ ok: false, error: 'Title is required.' })
  })

  it.each(['a', '😀'])('accepts 200 characters after trimming %s', (character) => {
    const title = character.repeat(200)
    expect(validateTitle(title)).toEqual({ ok: true, value: title })
    expect(validateTitle(`  ${title}  `)).toEqual({ ok: true, value: title })
  })

  it.each(['a', '😀'])('rejects 201 characters of %s', (character) => {
    expect(validateTitle(character.repeat(201))).toEqual({
      ok: false,
      error: 'Title must be 200 characters or fewer.',
    })
  })
})
