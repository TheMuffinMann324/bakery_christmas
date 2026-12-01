import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react'
import { call } from '@/lib/nui'
import { list, type AdminData, type AdventDoor, type AdventPool, type LiveData, type Pool, type Recent, type RewardSet, type SnowLiveData, type TreeGoal, type TreeLiveData, type TreeSettings } from '@/lib/types'
import { toast } from '@/components/common'

type Section = 'settings' | 'crackers' | 'pools' | 'jokes' | 'adventSettings' | 'adventDoors' | 'adventPools' | 'treeSettings' | 'treeGoals' | 'treeDonations' | 'treePools' | 'snowSettings' | 'snowPools' | 'snowProps'

interface Ctx {
  data: AdminData
  save: <K extends Section>(section: K, value: AdminData[K]) => Promise<AdminData[K] | null>
  reset: (section: Section) => Promise<boolean>
  setLive: (live: LiveData) => void
  patch: (p: Partial<AdminData>) => void
}

const AdminCtx = createContext<Ctx | null>(null)

function live(l: LiveData): LiveData {
  return { ...l, placed: list(l?.placed), active: list(l?.active), recent: list<Recent>(l?.recent).map((r) => ({ ...r, prizes: list(r.prizes) })) }
}

function reward(r: RewardSet | undefined): RewardSet {
  return { type: r?.type ?? 'prizes', pool: r?.pool ?? '', draws: r?.draws ?? 1, prizes: list(r?.prizes) }
}

export function treeLive(t: TreeLiveData | undefined): TreeLiveData {
  return { ...(t as TreeLiveData), top: list(t?.top), recent: list(t?.recent) }
}

export function snowLive(s: SnowLiveData | undefined): SnowLiveData {
  return { rolling: s?.rolling ?? 0, serverTime: s?.serverTime ?? 0, men: list(s?.men) }
}

function normalise(d: AdminData): AdminData {
  return {
    ...d, live: live(d.live), crackers: list(d.crackers), jokes: list(d.jokes),
    adventDoors: list<AdventDoor>(d.adventDoors).map((x) => ({ ...x, prizes: list(x.prizes) })),
    adventPools: list<AdventPool>(d.adventPools).map((x) => ({ ...x, rewards: list(x.rewards) })),
    pools: list<Pool>(d.pools).map((p) => ({ ...p, rewards: list(p.rewards) })),
    treeGoals: list<TreeGoal>(d.treeGoals).map((g) => ({ ...g, reward: reward(g.reward) })),
    treeDonations: list(d.treeDonations),
    treePools: list<AdventPool>(d.treePools).map((x) => ({ ...x, rewards: list(x.rewards) })),
    treeSettings: d.treeSettings ? { ...d.treeSettings, top: reward(d.treeSettings.top) } : (undefined as unknown as TreeSettings),
    tree: treeLive(d.tree),
    snowPools: list<AdventPool>(d.snowPools).map((x) => ({ ...x, rewards: list(x.rewards) })),
    snowProps: list(d.snowProps),
    snow: snowLive(d.snow),
  }
}

export function AdminProvider({ children, onDebug }: { children: ReactNode; onDebug: (allowed: boolean) => void }) {
  const [data, setData] = useState<AdminData | null>(null)

  useEffect(() => {
    void call<AdminData>('admin:getData').then((d) => {
      if (d && d.settings) {
        setData(normalise(d))
        onDebug(d.debugAllowed === true)
      } else toast((d as any)?.error || 'Could not load the admin data.', 'error')
    })
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  const save = useCallback(async <K extends Section>(section: K, value: AdminData[K]) => {
    const res = await call<{ ok: boolean; value?: AdminData[K]; error?: string }>('admin:save', { section, value })
    if (!res?.ok) { toast(res?.error || 'Save failed.', 'error'); return null }
    const clean = normalise({ crackers: [], pools: [], jokes: [], live: {}, [section]: res.value ?? value } as unknown as AdminData)[section]
    setData((d) => (d ? { ...d, [section]: clean } : d))
    toast('Saved.', 'success')
    return clean
  }, [])

  const reset = useCallback(async (section: Section) => {
    const res = await call<{ ok: boolean; value?: unknown; error?: string }>('admin:reset', { section })
    if (!res?.ok) { toast(res?.error || 'Reset failed.', 'error'); return false }
    setData((d) => (d ? normalise({ ...d, [section]: res.value } as AdminData) : d))
    toast('Restored defaults from config.lua.', 'success')
    return true
  }, [])

  const setLive = useCallback((l: LiveData) => setData((d) => (d ? { ...d, live: live(l) } : d)), [])
  const patch = useCallback((p: Partial<AdminData>) => setData((d) => (d ? { ...d, ...p } : d)), [])

  const value = useMemo<Ctx | null>(() => data && { data, save, reset, setLive, patch }, [data, save, reset, setLive, patch])
  if (!value) return <div className="flex h-full items-center justify-center text-[11px] font-extrabold tracking-[0.14em] text-white/40 uppercase">Loading...</div>
  return <AdminCtx.Provider value={value}>{children}</AdminCtx.Provider>
}

export function useAdmin() {
  const c = useContext(AdminCtx)
  if (!c) throw new Error('useAdmin outside provider')
  return c
}

/** Local draft of a value with dirty tracking. */
export function useDraft<T>(source: T) {
  const [draft, setDraft] = useState<T>(() => structuredClone(source))
  const [dirty, setDirty] = useState(false)
  useEffect(() => { setDraft(structuredClone(source)); setDirty(false) }, [source])
  const update = (fn: (d: T) => T | void) => {
    setDraft((d) => {
      const copy = structuredClone(d)
      return (fn(copy) ?? copy) as T
    })
    setDirty(true)
  }
  return { draft, dirty, update, discard: () => { setDraft(structuredClone(source)); setDirty(false) } }
}

export function newId(prefix: string) {
  return `${prefix}_${Math.random().toString(36).slice(2, 10)}`
}

export function ago(at: number, now: number) {
  const s = Math.max(0, now - at)
  return s < 60 ? `${s}s ago` : s < 3600 ? `${Math.floor(s / 60)}m ago` : s < 86400 ? `${Math.floor(s / 3600)}h ago` : `${Math.floor(s / 86400)}d ago`
}
