const greetingWords = new Map([
  ['fr', 'Bonjur'],
  ['en', 'Hello'],
])

export function greet(name, lang) {
  const word = greetingWords.get(lang) ?? 'Hello'
  return `${word}, ${name}!`
}
