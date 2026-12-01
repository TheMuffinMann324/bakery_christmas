// The snowmen's tabs.
import { useEffect, useState } from 'react'
import { Heart, Lightbulb, Navigation, Snowflake, Trash2 } from 'lucide-react'
import { call, nui } from '@/lib/nui'
import type { SnowLiveData, SnowProp, SnowSettings } from '@/lib/types'
import { WARDROBE } from '@/lib/wardrobe'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Switch } from '@/components/ui/switch'
import { Empty } from '@/components/common'
import { cn } from '@/lib/utils'
import { act } from './prizes'
import { LootPools } from './Advent'
import { ago, snowLive, useAdmin, useDraft } from './store'
import { Cell, Confirm, DefaultsButton, Group, ListCard, ListRow, Row, SaveBar, Segmented, SelectField, Stepper, Toolbar, control } from './fields'

const STAGE = ['', 'Bottom only', 'Needs a head', 'Finished']

export function SnowLive() {
  const { data, patch } = useAdmin()
  const [clear, setClear] = useState(false)
  useEffect(() => {
    let alive = true
    const poll = async () => {
      const r = await call<SnowLiveData>('admin:snowLive')
      if (alive && r?.serverTime) patch({ snow: snowLive(r) })
    }
    void poll()
    const t = window.setInterval(poll, 4000)
    return () => { alive = false; window.clearInterval(t) }
  }, [patch])
  const run = async (name: string, args?: unknown) => { const r = await act<SnowLiveData>(name, args); if (r?.value) patch({ snow: snowLive(r.value) }) }
  const { men, rolling, serverTime } = data.snow
  const cols = 'minmax(0,1fr) 120px 80px 80px 90px 72px'
  return (
    <div>
      <Toolbar text={`${men.length} ${men.length === 1 ? 'snowman' : 'snowmen'}, ${rolling} ${rolling === 1 ? 'snowball' : 'snowballs'} being rolled. The most admired come first.`}>
        {men.length > 0 && <Button size="sm" variant="ghost" className="hover:text-bad" onClick={() => setClear(true)}><Trash2 /> Remove all</Button>}
      </Toolbar>
      {men.length === 0 ? <Empty title="No snowmen yet" icon={<Snowflake />}>Players start one with /snowman.</Empty> : (
        <ListCard cols={cols} head={['Started by', 'Built', 'Wearing', 'Admired', 'When', '']} count={men.length}>
          {men.map((m) => (
            <ListRow key={m.id} cols={cols}>
              <Cell title={m.name} />
              <span className="text-[12px] text-white/65">{STAGE[m.stage]}</span>
              <span className="tnum text-[12.5px]">{m.worn}</span>
              <span className="tnum flex items-center gap-1.5 text-[12.5px] font-bold"><Heart className="size-3.5 text-white/40" />{m.likes}</span>
              <span className="text-[11.5px] text-white/40">{ago(m.at, serverTime)}</span>
              <span className="flex justify-end">
                <Button size="icon-sm" variant="ghost" aria-label="Go there" title="Go there" onClick={() => nui('admin:teleport', m)}><Navigation /></Button>
                <Button size="icon-sm" variant="ghost" aria-label="Remove" title="Remove" className="hover:text-bad" onClick={() => run('admin:snowRemove', { id: m.id })}><Trash2 /></Button>
              </span>
            </ListRow>
          ))}
        </ListCard>
      )}
      <Confirm open={clear} onOpenChange={setClear} title="Remove every snowman?" text="They all go, dressed or not, and can't be brought back." confirm="Remove all" onConfirm={() => run('admin:snowClear')} />
    </div>
  )
}

export function SnowWardrobe() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.snowProps)
  const [slot, setSlot] = useState(WARDROBE[0].id)
  const current = WARDROBE.find((s) => s.id === slot)!
  const of = (id: string): SnowProp => draft.find((p) => p.id === id) ?? { id, off: false, item: '' }
  const set = (id: string, v: Partial<SnowProp>) => update((d) => {
    const i = d.findIndex((p) => p.id === id)
    if (i < 0) d.push({ id, off: false, item: '', ...v })
    else d[i] = { ...d[i], ...v }
  })
  return (
    <div>
      <Toolbar text="What snowmen can be dressed with. Everything is free unless you name an item, which is used up when it's put on."><DefaultsButton what="wardrobe changes" onReset={() => reset('snowProps')} /></Toolbar>
      <div className="mb-4 overflow-x-auto"><Segmented value={slot} onChange={setSlot} options={WARDROBE.map((s) => ({ value: s.id, label: s.label }))} /></div>
      <div className="divide-y divide-white/[0.04] overflow-hidden rounded-lg border border-white/[0.06] bg-white/[0.025]">
        {current.props.map((p) => {
          const id = `${slot}_${p.id}`
          const o = of(id)
          return (
            <div key={id} className="flex items-center gap-3 px-3 py-2">
              <span className="grid size-11 shrink-0 place-items-center rounded-md bg-[#b9c4d2]"><img src={`props/snow/${id}.webp`} alt="" className="size-9 object-contain" /></span>
              <span className={cn('min-w-0 flex-1 truncate text-[13px] font-bold', o.off && 'text-white/35')}>{p.label}{p.lit && <Lightbulb className="ml-2 inline size-3.5 text-warn" aria-label="Lights up" />}</span>
              <Input className={cn(control, 'w-[180px] px-2 font-mono text-[11.5px] font-medium')} value={o.item} placeholder="free" aria-label={`Item for ${p.label}`} onChange={(e) => set(id, { item: e.target.value.trim() })} />
              <Switch checked={!o.off} aria-label={`Allow ${p.label}`} onCheckedChange={(v) => set(id, { off: !v })} />
            </div>
          )
        })}
      </div>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('snowProps', draft)} />
    </div>
  )
}

export function SnowPools() {
  const { data } = useAdmin()
  return <LootPools section="snowPools" usedBy={(id) => (data.snowSettings.pool === id ? ['finished snowmen'] : [])} what="snowman loot pools" text="Everyone who placed a ball gets one draw when a snowman is finished." empty="No pools. Finishing a snowman gives nothing." />
}

export function SnowSettingsTab() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.snowSettings)
  const set = <K extends keyof SnowSettings>(k: K, v: SnowSettings[K]) => update((d) => { d[k] = v })
  const num = (k: 'metres' | 'maxEach' | 'maxTotal' | 'meltHours' | 'rewards' | 'crashSpeed', lo: number, hi: number, step = 1, unit?: string) =>
    <Stepper value={draft[k]} onChange={(v) => set(k, Math.round(v))} step={step} min={lo} max={hi} unit={unit} />
  return (
    <div>
      <Toolbar text="Changes apply to everyone as soon as you save."><DefaultsButton what="snowman settings" onReset={() => reset('snowSettings')} /></Toolbar>
      <Group title="Building">
        <Row title="Snowmen" text="Turn the activity on or off. Off, they aren't shown at all"><Switch checked={draft.enabled} onCheckedChange={(v) => set('enabled', v)} /></Row>
        <Row title="Only in the snow" text="Snowballs can only be started in XMAS weather"><Switch checked={draft.snowOnly} onCheckedChange={(v) => set('snowOnly', v)} /></Row>
        <Row title="Rolling distance" text="Metres walked to make the bottom ball. The others need less">{num('metres', 10, 500, 5)}</Row>
        <Row title="Each player" text="Snowmen one character can have standing">{num('maxEach', 1, 20)}</Row>
        <Row title="Altogether" text="Most snowmen on the server">{num('maxTotal', 1, 100, 5)}</Row>
        <Row title="Melt after" text="Hours (0 = never). Unfinished ones go after half an hour">{num('meltHours', 0, 720, 6)}</Row>
        <Row title="Who can dress one" wide><Segmented value={draft.dress} onChange={(v) => set('dress', v)} options={[{ value: 'builders', label: 'Its builders' }, { value: 'anyone', label: 'Anyone' }]} /></Row>
      </Group>
      <Group title="Removing">
        <Row title="Admins can remove them" text="Adds a target option on every snowman, for admins only. The Live tab can always remove them"><Switch checked={draft.adminRemove} onCheckedChange={(v) => set('adminRemove', v)} /></Row>
        <Row title="Vehicles destroy them" text="Driving into a snowman knocks it to pieces"><Switch checked={draft.crash} onCheckedChange={(v) => set('crash', v)} /></Row>
        {draft.crash && <Row title="Slowest crash" text="Slower than this, the vehicle just bumps into it">{num('crashSpeed', 5, 200, 5, 'km/h')}</Row>}
      </Group>
      <Group title="Rewards">
        <Row title="Loot pool" text="One draw for everyone who placed a ball" wide><SelectField value={draft.pool} options={data.snowPools.map((p) => ({ value: p.id, label: p.label }))} onChange={(v) => set('pool', v)} /></Row>
        <Row title="Daily limit" text="Rewards one character can get a day (0 = none)">{num('rewards', 0, 20)}</Row>
      </Group>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('snowSettings', draft)} />
    </div>
  )
}
