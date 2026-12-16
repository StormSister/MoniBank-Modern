import { useEffect, useState } from 'react'

// Local data state and bounded refresh: never issue requests while integration
// is disabled, never overlap polls, never apply a response for a previous date.
export default function useDashboardRead({ enabled, load, requestKey, refresh, interval = 0 }) {
  const [state, setState] = useState({ key: '', data: null, loading: false, error: '', updatedAt: null })
  useEffect(() => {
    if (!enabled) {
      setState({ key: '', data: null, loading: false, error: '', updatedAt: null })
      return
    }
    let pending = false
    const controller = new AbortController()
    async function run() {
      if (pending || controller.signal.aborted) return
      pending = true
      setState(old => old.key === requestKey
        ? { ...old, loading: true, error: '' }
        : { key: requestKey, data: null, loading: true, error: '', updatedAt: null })
      try {
        const data = await load(controller.signal)
        if (!controller.signal.aborted) setState({ key: requestKey, data, loading: false, error: '', updatedAt: new Date() })
      } catch (error) {
        if (!controller.signal.aborted && error?.name !== 'AbortError') {
          setState(old => ({ ...old, key: requestKey, loading: false, error: error?.message || 'Could not load mainframe data.' }))
        }
      } finally {
        pending = false
      }
    }
    run()
    const timer = interval > 0 ? setInterval(() => {
      if (document.visibilityState === 'visible') run()
    }, interval) : null
    return () => { controller.abort(); if (timer !== null) clearInterval(timer) }
  }, [enabled, load, requestKey, refresh, interval])
  if (!enabled) return { data: null, loading: false, error: '', updatedAt: null }
  if (state.key !== requestKey) return { data: null, loading: true, error: '', updatedAt: null }
  return state
}
