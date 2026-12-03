// Issue #56 V10 scratch only: the deliberate finding fixed (https). Never merged.
export async function loadRemoteTodos(): Promise<string> {
  const res = await fetch('https://todos.example.com/api/todos')
  return res.text()
}
