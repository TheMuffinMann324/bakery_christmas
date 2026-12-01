import { useEffect, useRef, useState, type ReactNode } from 'react'
import { CalendarDays, PartyPopper, Snowflake, TreePine, X } from 'lucide-react'
import { cn } from '@/lib/utils'
import { isNui, nui } from '@/lib/nui'
import { Button } from '@/components/ui/button'
import { Logo, Toaster } from '@/components/common'
import { AdminProvider } from './store'
import { AdventDebug, AdventDoors, AdventLive, AdventPools, AdventSettingsTab } from './Advent'
import Pools from './Pools'
import { TreeDebug, TreeDonations, TreeGivers, TreeGoals, TreeLive, TreePools, TreeSettingsTab } from './Tree'
import { SnowLive, SnowPools, SnowSettingsTab, SnowWardrobe } from './Snow'
import { Crackers, DebugSection, Jokes, Live, SettingsSection } from './Sections'

// Every activity is a button in the sidebar, with its own tabs inside the card. debug tabs need Config.Debug.
interface Tab { id: string; label: string; view: () => ReactNode; debug?: boolean }
interface Activity { id: string; label: string; icon: typeof X; tabs: Tab[] }

const ACTIVITIES: Activity[] = [
  { id: 'crackers', label: 'Christmas crackers', icon: PartyPopper, tabs: [
    { id: 'live', label: 'Live', view: () => <Live /> },
    { id: 'crackers', label: 'Crackers', view: () => <Crackers /> },
    { id: 'pools', label: 'Loot pools', view: () => <Pools /> },
    { id: 'jokes', label: 'Jokes', view: () => <Jokes /> },
    { id: 'settings', label: 'Settings', view: () => <SettingsSection /> },
    { id: 'debug', label: 'Debug', view: () => <DebugSection />, debug: true },
  ] },
  { id: 'advent', label: 'Advent calendar', icon: CalendarDays, tabs: [
    { id: 'live', label: 'Live', view: () => <AdventLive /> },
    { id: 'doors', label: 'Doors', view: () => <AdventDoors /> },
    { id: 'pools', label: 'Loot pools', view: () => <AdventPools /> },
    { id: 'settings', label: 'Settings', view: () => <AdventSettingsTab /> },
    { id: 'debug', label: 'Debug', view: () => <AdventDebug />, debug: true },
  ] },
  { id: 'tree', label: 'Christmas tree', icon: TreePine, tabs: [
    { id: 'live', label: 'Overview', view: () => <TreeLive /> },
    { id: 'givers', label: 'Givers', view: () => <TreeGivers /> },
    { id: 'goals', label: 'Goals', view: () => <TreeGoals /> },
    { id: 'donations', label: 'Donations', view: () => <TreeDonations /> },
    { id: 'pools', label: 'Loot pools', view: () => <TreePools /> },
    { id: 'settings', label: 'Settings', view: () => <TreeSettingsTab /> },
    { id: 'debug', label: 'Debug', view: () => <TreeDebug />, debug: true },
  ] },
  { id: 'snow', label: 'Snowmen', icon: Snowflake, tabs: [
    { id: 'live', label: 'Live', view: () => <SnowLive /> },
    { id: 'wardrobe', label: 'Wardrobe', view: () => <SnowWardrobe /> },
    { id: 'pools', label: 'Loot pools', view: () => <SnowPools /> },
    { id: 'settings', label: 'Settings', view: () => <SnowSettingsTab /> },
  ] },
]

export default function Panel() {
  const [activity, setActivity] = useState(ACTIVITIES[0].id)
  // each activity remembers the tab it was on
  const [tabs, setTabs] = useState<Record<string, string>>({})
  const [drag, setDrag] = useState({ x: 0, y: 0 })
  const [dragStart, setDragStart] = useState<{ x: number; y: number } | null>(null)
  const [debug, setDebug] = useState(false)
  const workspace = useRef<HTMLDivElement>(null)

  useEffect(() => {
    if (!dragStart) return
    const move = (e: MouseEvent) => setDrag({ x: e.clientX - dragStart.x, y: e.clientY - dragStart.y })
    const up = () => setDragStart(null)
    window.addEventListener('mousemove', move)
    window.addEventListener('mouseup', up)
    return () => { window.removeEventListener('mousemove', move); window.removeEventListener('mouseup', up) }
  }, [dragStart])

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key !== 'Escape') return
      if (document.querySelector('[role="dialog"]')) return
      if (isNui) nui('admin:close')
    }
    window.addEventListener('keydown', onKey)
    return () => window.removeEventListener('keydown', onKey)
  }, [])

  const current = ACTIVITIES.find((a) => a.id === activity)!
  const shown = current.tabs.filter((t) => !t.debug || debug)
  const tab = shown.find((t) => t.id === tabs[activity]) ?? shown[0]

  return (
    <div className="fixed inset-0 z-40 flex items-center justify-center p-3 sm:p-6">
      <div
        className="fade-up grain relative grid h-full max-h-[780px] w-full max-w-[1240px] grid-cols-[48px_minmax(0,1fr)] grid-rows-[64px_minmax(0,1fr)] overflow-hidden rounded-xl border border-white/[0.09] bg-panel shadow-[0_24px_64px_rgba(0,0,0,0.85)] motion-reduce:animate-none sm:grid-cols-[64px_minmax(0,1fr)] sm:grid-rows-[68px_minmax(0,1fr)]"
        style={{ translate: `${drag.x}px ${drag.y}px` }}
      >
        <div className="col-start-1 row-start-1 grid place-items-center">
          <Logo className="size-8 sm:size-9" />
        </div>
        <header
          onMouseDown={(e) => {
            if (e.button === 0) setDragStart({ x: e.clientX - drag.x, y: e.clientY - drag.y })
          }}
          className={cn('col-start-2 row-start-1 flex min-w-0 items-center justify-between gap-4 pr-3 pl-3 sm:pr-4 sm:pl-4', dragStart ? 'cursor-grabbing' : 'cursor-grab')}
        >
          <div className="min-w-0">
            <p className="text-[10px] leading-tight font-extrabold tracking-[0.17em] text-white/50 uppercase">Christmas</p>
            <h1 id="admin-title" className="mt-1 text-[20px] leading-none font-black tracking-tight text-white uppercase">{current.label}</h1>
          </div>
          <Button
            variant="ghost"
            size="icon"
            className="size-9 shrink-0 text-white/55 hover:text-white"
            aria-label="Close admin panel"
            onMouseDown={(e) => e.stopPropagation()}
            onClick={() => {
              if (isNui) nui('admin:close')
            }}
          ><X aria-hidden="true" /></Button>
        </header>
        <nav aria-label="Activities" className="relative z-10 col-start-1 row-start-2 flex min-h-0 flex-col items-center gap-1.5 pt-1.5">
          {ACTIVITIES.map((a) => (
            <NavButton key={a.id} active={activity === a.id} label={a.label} onClick={() => {
              if (activity === a.id) return
              workspace.current?.scrollTo(0, 0)
              setActivity(a.id)
            }}><a.icon aria-hidden="true" /></NavButton>
          ))}
        </nav>
        <main aria-labelledby="admin-title" className="col-start-2 row-start-2 mr-2.5 mb-2.5 flex min-h-0 min-w-0 flex-col overflow-hidden rounded-lg border border-white/[0.06] bg-panel-2 shadow-[inset_0_1px_2px_rgba(0,0,0,0.22)] sm:mr-3 sm:mb-3">
          <div role="tablist" aria-label={`${current.label} tabs`} className="flex shrink-0 gap-1 overflow-x-auto border-b border-white/[0.06] px-3 sm:px-4">
            {shown.map((t) => (
              <button key={t.id} type="button" role="tab" aria-selected={t.id === tab.id}
                onClick={() => { workspace.current?.scrollTo(0, 0); setTabs((all) => ({ ...all, [activity]: t.id })) }}
                className={cn('relative h-11 px-3 text-[11px] font-extrabold tracking-[0.07em] whitespace-nowrap uppercase transition-colors focus-visible:text-white focus-visible:outline-none',
                  t.id === tab.id ? 'text-white after:absolute after:inset-x-3 after:bottom-0 after:h-[2px] after:bg-white' : 'text-white/40 hover:text-white/80')}>
                {t.label}
              </button>
            ))}
          </div>
          <div ref={workspace} className="min-h-0 flex-1 overflow-auto p-3 [scrollbar-gutter:stable] sm:p-4">
            <AdminProvider onDebug={setDebug}>
              <div key={`${activity}:${tab.id}`} className="fade-up min-w-0 motion-reduce:animate-none">{tab.view()}</div>
            </AdminProvider>
          </div>
        </main>
        <Toaster />
      </div>
    </div>
  )
}

function NavButton({ active, label, onClick, children }: { active: boolean; label: string; onClick: () => void; children: ReactNode }) {
  return (
    <button
      type="button"
      aria-label={label}
      aria-current={active ? 'page' : undefined}
      onClick={onClick}
      className={cn(
        'group relative flex size-8 shrink-0 items-center justify-center rounded-md transition-colors duration-150 focus-visible:ring-2 focus-visible:ring-white/65 focus-visible:ring-offset-2 focus-visible:ring-offset-panel focus-visible:outline-none sm:size-9 [&_svg]:size-[17px]',
        active ? 'bg-white text-ink' : 'text-white/45 hover:bg-white/[0.07] hover:text-white',
      )}
    >
      {children}
      <span aria-hidden="true" className="pointer-events-none absolute left-full ml-3 rounded-[5px] bg-white px-2 py-1 text-[10.5px] font-extrabold tracking-[0.07em] whitespace-nowrap text-ink uppercase opacity-0 shadow-lg transition-opacity group-focus-visible:opacity-100 group-hover:opacity-100">
        {label}
      </span>
    </button>
  )
}
