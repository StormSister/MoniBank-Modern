export default function ReadDetails({ title = 'Complete response (original z/OS field names)', pages = [], children }) {
  if (!pages.length) return null
  return <details className="rounded-xl border border-mb-border bg-mb-surface/75 p-4">
    <summary className="cursor-pointer text-sm font-semibold text-mb-teal">{title}</summary>
    {children && <div className="mt-3 text-xs leading-relaxed text-mb-muted">{children}</div>}
    {pages.map((page, index) => <div key={index} className="mt-3">
      {page.path && <p className="mb-1 break-all font-mono text-xs text-mb-muted">GET {page.path}</p>}
      <pre className="max-h-125 overflow-auto whitespace-pre-wrap break-all rounded-lg border border-mb-border bg-mb-ink/60 p-3 font-mono text-xs text-mb-text">{JSON.stringify(page.response, null, 2)}</pre>
    </div>)}
  </details>
}
