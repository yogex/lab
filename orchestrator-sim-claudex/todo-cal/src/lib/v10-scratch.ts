// Issue #56 V10 scratch only: a deliberate Semgrep ERROR finding (react-insecure-request). Never merged.
export async function loadRemoteTodos(): Promise<string> {
  const res = await fetch('http://todos.example.com/api/todos')
  return res.text()
}
