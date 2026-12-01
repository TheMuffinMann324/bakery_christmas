import { useEffect, useState } from 'react'
import { Gift, Hand, Navigation, PackagePlus, PartyPopper, Play, Plus, Star, Trash2, UserRound, Users } from 'lucide-react'
import { cn } from '@/lib/utils'
import { call, nui } from '@/lib/nui'
import { DESIGNS, DESIGN_LABEL, type Cracker, type DebugState, type Design, type LiveData, type Settings } from '@/lib/types'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Switch } from '@/components/ui/switch'
import { Empty, StatTile, toast } from '@/components/common'
import { ago, newId, useAdmin, useDraft } from './store'
import { Cell, Confirm, DefaultsButton, Group, ListCard, ListRow, NoOpen, Pill, Row, SaveBar, Segmented, SelectField, Stepper, TextField, Toolbar, Warning, control } from './fields'

async function run(name: string, args: unknown, close = false) {
  const res = await call<{ ok: boolean; error?: string }>(name, args)
  if (!res?.ok) { toast(res?.error || 'That didn\'t work.', 'error'); return false }
  if (close) await nui('admin:close')
  return true
}

// ---------- live ----------

export function Live() {
  const { data, setLive } = useAdmin()
  const [all, setAll] = useState(false)
  const live = data.live

  useEffect(() => {
    let alive = true
    const poll = async () => {
      const r = await call<LiveData>('admin:live')
      if (alive && r?.stats) setLive(r)
    }
    void poll()
    const t = window.setInterval(poll, 2500)
    return () => { alive = false; window.clearInterval(t) }
  }, [setLive])

  const remove = async (name: string, args?: unknown) => {
    const r = await call<{ ok: boolean; value?: LiveData; error?: string }>(name, args)
    if (!r?.ok) toast(r?.error || 'That didn\'t work.', 'error')
    else if (r.value) setLive(r.value)
  }
  const cols = '40px minmax(0,1.2fr) minmax(0,1.6fr) 90px'
  const pcols = '40px minmax(0,1fr) 110px 170px'

  return (
    <div>
      <div className="mb-5 grid grid-cols-4 gap-3">
        <StatTile label="Pulled" value={live.stats.total} sub="since the restart" icon={<PartyPopper />} />
        <StatTile label="Jackpots" value={live.stats.jackpots} sub="since the restart" icon={<Star />} />
        <StatTile label="On tables" value={live.placed.length} sub={`${live.held} more in hands`} icon={<Gift />} />
        <StatTile label="Right now" value={live.active.length} sub={live.active[0] ? `${live.active[0].a} and ${live.active[0].b}` : 'nobody is pulling'} icon={<Users />} />
      </div>
      <Toolbar text="The latest pulls." />
      {live.recent.length === 0 ? <Empty title="No pulls yet" icon={<PartyPopper />}>They show up here as they happen.</Empty> : (
        <ListCard cols={cols} head={['', 'Winner', 'Inside', 'When']} count={live.recent.length}>
          {live.recent.slice(0, 12).map((r, i) => (
            <ListRow key={i} cols={cols}>
              <Thumb design={r.design} />
              <Cell title={r.winner} sub={`against ${r.loser}`} />
              <div className="flex min-w-0 items-center gap-2"><span className="truncate text-[12.5px] text-white/70">{r.prizes.join(', ') || 'No prize'}</span>{r.jackpot && <Pill tone="warn">Jackpot</Pill>}</div>
              <span className="text-[11.5px] text-white/40">{ago(r.at, live.serverTime)}</span>
            </ListRow>
          ))}
        </ListCard>
      )}
      <div className="h-6" />
      <Toolbar text="Crackers lying on tables and floors. Removed ones are kept for their owner to collect with /crackerclaim.">
        <Button size="sm" variant="secondary" disabled={live.placed.length === 0} onClick={() => setAll(true)}><Trash2 /> Remove all</Button>
      </Toolbar>
      {live.placed.length === 0 ? <Empty title="None placed" icon={<Gift />}>Players put them down with G while holding one.</Empty> : (
        <ListCard cols={pcols} head={['', 'Cracker', 'Status', '']} count={live.placed.length}>
          {live.placed.map((p) => (
            <ListRow key={p.id} cols={pcols}>
              <Thumb design={p.design} />
              <Cell title={p.label} sub={`Placed ${ago(p.at, live.serverTime)}`} />
              <div><Pill tone={p.busy ? 'warn' : 'mute'}>{p.busy ? 'In use' : 'Waiting'}</Pill></div>
              <NoOpen className="flex justify-end gap-1.5">
                <Button size="sm" variant="ghost" onClick={() => nui('admin:teleport', p)}><Navigation /> Go</Button>
                <Button size="sm" variant="secondary" onClick={() => remove('admin:removePlaced', { id: p.id })}><Trash2 /> Remove</Button>
              </NoOpen>
            </ListRow>
          ))}
        </ListCard>
      )}
      <Confirm open={all} onOpenChange={setAll} title="Remove every placed cracker?" text="Ones being pulled are left alone. The rest go back to their owners' claims." confirm="Remove all" onConfirm={() => remove('admin:removeAll')} />
    </div>
  )
}

function Thumb({ design, className }: { design: Design; className?: string }) {
  return <img src={`./props/${design}.webp`} alt="" className={cn('size-8 object-contain', className)} />
}

// ---------- crackers ----------

export function Crackers() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.crackers)
  const cols = '44px minmax(0,1.2fr) minmax(0,1fr) 150px 150px 44px 204px'
  const set = (i: number, fn: (c: Cracker) => void) => update((d) => fn(d[i]))
  const saved = (c: Cracker) => !dirty && data.crackers.some((x) => x.id === c.id)
  const names = draft.map((c) => c.item)
  const bad = draft.filter((c) => !c.item || names.filter((n) => n === c.item).length > 1).length

  return (
    <div>
      <Toolbar text="Each type is an inventory item with a look and a loot pool. Test pulls one against an NPC straight away, without using it up.">
        <DefaultsButton what="crackers" onReset={() => reset('crackers')} />
        <Button size="sm" onClick={() => update((d) => { d.push({ id: newId('cracker'), label: 'New cracker', item: '', design: 'red', pool: data.pools[0]?.id ?? '', enabled: true }) })}><Plus /> New cracker</Button>
      </Toolbar>
      {bad > 0 && <Warning>Every cracker needs its own item name. Ones without, or with a name that's already taken, won't be saved.</Warning>}
      <ListCard cols={cols} head={['', 'Name', 'Item', 'Looks like', 'Loot pool', 'On', '']} count={draft.length} empty="No crackers yet.">
        {draft.map((c, i) => (
          <ListRow key={c.id} cols={cols}>
            <Thumb design={c.design} className={cn('size-10', !c.enabled && 'opacity-40')} />
            <Input className={control} value={c.label} maxLength={48} aria-label="Name" onChange={(e) => set(i, (x) => { x.label = e.target.value })} />
            <Input className={cn(control, 'font-mono text-[12px] font-medium')} value={c.item} placeholder="item_name" aria-label="Item" onChange={(e) => set(i, (x) => { x.item = e.target.value.trim() })} />
            <SelectField value={c.design} onChange={(v) => set(i, (x) => { x.design = v as Design })}
              options={DESIGNS.map((d) => ({ value: d, label: <span className="flex items-center gap-1.5"><img src={`./props/${d}.webp`} alt="" className="size-5 object-contain" />{DESIGN_LABEL[d]}</span> }))} />
            <SelectField value={data.pools.some((p) => p.id === c.pool) ? c.pool : data.pools[0]?.id ?? ''} onChange={(v) => set(i, (x) => { x.pool = v })} options={data.pools.map((p) => ({ value: p.id, label: p.label }))} />
            <Switch checked={c.enabled} onCheckedChange={(v) => set(i, (x) => { x.enabled = v })} aria-label="Enabled" />
            <div className="flex justify-end gap-1">
              <Button size="sm" variant="secondary" disabled={!saved(c)} title={saved(c) ? undefined : 'Save first'} onClick={() => run('admin:test', { id: c.id }, true)}><Play /> Test</Button>
              <Button size="sm" variant="ghost" disabled={!saved(c)} title="Puts 5 in your inventory" onClick={async () => { if (await run('admin:give', { id: c.id })) toast('5 added to your inventory.', 'success') }}><PackagePlus /> Give</Button>
              <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove" onClick={() => update((d) => { d.splice(i, 1) })}><Trash2 /></Button>
            </div>
          </ListRow>
        ))}
      </ListCard>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('crackers', draft)} />
    </div>
  )
}

// ---------- jokes ----------

export function Jokes() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.jokes)
  const [search, setSearch] = useState('')
  const cols = '30px minmax(0,1.5fr) minmax(0,1fr) 32px'
  const shown = draft.map((j, i) => ({ j, i })).filter(({ j }) => !search || `${j.q} ${j.a}`.toLowerCase().includes(search.toLowerCase()))
  return (
    <div>
      <Toolbar text="Both players get the same slip of paper. The answer appears a few seconds after the question.">
        <Input className={cn(control, 'w-[170px]')} placeholder="Search" value={search} onChange={(e) => setSearch(e.target.value)} />
        <DefaultsButton what="jokes" onReset={() => reset('jokes')} />
        <Button size="sm" onClick={() => { setSearch(''); update((d) => { d.unshift({ q: '', a: '' }) }) }}><Plus /> New joke</Button>
      </Toolbar>
      <ListCard cols={cols} head={['#', 'Question', 'Answer', '']} count={shown.length} empty={search ? 'Nothing matches.' : 'No jokes, so no slips of paper.'}>
        {shown.map(({ j, i }) => (
          <div key={i} className="grid items-center gap-3 border-b border-white/[0.04] px-4 py-1.5 last:border-0" style={{ gridTemplateColumns: cols }}>
            <span className="tnum text-[11px] text-white/30">{i + 1}</span>
            <Input className={control} value={j.q} maxLength={160} placeholder="Why did..." onChange={(e) => update((d) => { d[i].q = e.target.value })} />
            <Input className={control} value={j.a} maxLength={160} placeholder="Because..." onChange={(e) => update((d) => { d[i].a = e.target.value })} />
            <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove" onClick={() => update((d) => { d.splice(i, 1) })}><Trash2 /></Button>
          </div>
        ))}
      </ListCard>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('jokes', draft)} />
    </div>
  )
}

// ---------- settings ----------

export function SettingsSection() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.settings)
  const set = <K extends keyof Settings>(k: K, v: Settings[K]) => update((d) => { d[k] = v })
  const num = (k: keyof Settings, unit: string, step: number, min: number, max: number) => <Stepper value={draft[k] as number} onChange={(v) => set(k, v as never)} step={step} min={min} max={max} unit={unit} />
  const secs = (k: 'pullMin' | 'pullMax') => <Stepper value={draft[k] / 1000} step={0.5} min={1.5} max={20} unit="sec" onChange={(v) => update((d) => {
    d[k] = Math.round(v * 1000)
    if (k === 'pullMin') d.pullMax = Math.max(d.pullMin, d.pullMax)
    else d.pullMin = Math.min(d.pullMin, d.pullMax)
  })} />
  const toggle = (k: keyof Settings) => <Switch checked={draft[k] as boolean} onCheckedChange={(v) => set(k, v as never)} />
  return (
    <div>
      <Toolbar text="Changes apply to everyone as soon as you save."><DefaultsButton what="settings" onReset={() => reset('settings')} /></Toolbar>
      <Group title="Pulling" text="What happens between two players taking an end and the bang.">
        <Row title="Crackers" text="Turn the whole script on or off">{toggle('enabled')}</Row>
        <Row title="How the winner is decided" text={draft.mode === 'tug' ? 'Tapping the key pulls the odds your way' : 'A straight coin flip'} wide>
          <Segmented value={draft.mode} onChange={(v) => set('mode', v)} options={[{ value: 'tug', label: 'Tug of war' }, { value: 'luck', label: 'Pure luck' }]} />
        </Row>
        {draft.mode === 'tug' && <Row title="Tug strength" text="How much of the outcome the tug decides. The rest is luck">{num('tugWeight', '%', 5, 0, 100)}</Row>}
        <Row title="Shortest pull" text="It snaps at a random moment between these two">{secs('pullMin')}</Row>
        <Row title="Longest pull">{secs('pullMax')}</Row>
        <Row title="Wait between pulls" text="Per player">{num('cooldown', 'sec', 5, 0, 3600)}</Row>
        <Row title="Interaction distance">{num('reach', 'm', 0.1, 1, 3)}</Row>
      </Group>
      <Group title="Tables" text="Crackers left on tables, counters and floors for anyone to pull.">
        <Row title="Allow placing" text="Off means crackers only work held out to another player">{toggle('allowPlacing')}</Row>
        <Row title="Who can pick one back up" wide>
          <Segmented value={draft.pickup} onChange={(v) => set('pickup', v)} options={[{ value: 'owner', label: 'Who placed it' }, { value: 'anyone', label: 'Anyone' }]} />
        </Row>
        <Row title="Most per player">{num('maxPlaced', '', 1, 1, 100)}</Row>
        <Row title="Most on the server">{num('maxPlacedTotal', '', 10, 1, 1000)}</Row>
        <Row title="Returned to the owner after" text="0 leaves them there for good">{num('expireMinutes', 'min', 15, 0, 10080)}</Row>
      </Group>
      <Group title="Crowns and prizes">
        <Row title="Crowns stay on for" text="0 means until they're taken off with /crown">{num('crownMinutes', 'min', 5, 0, 1440)}</Row>
        <Row title="Crown item" text="Also given with every crown, usable to put one back on. Empty for none" wide><TextField value={draft.crownItem} onChange={(v) => set('crownItem', v.trim())} mono placeholder="paper_crown" /></Row>
        <Row title="Announce jackpots" text="Everyone gets a notification">{toggle('announceJackpot')}</Row>
      </Group>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('settings', draft)} />
    </div>
  )
}

// ---------- debug ----------

export function DebugSection() {
  const { data, patch } = useAdmin()
  const d = data.debug
  const [cracker, setCracker] = useState(data.crackers[0]?.id ?? '')
  const set = async (v: Partial<DebugState>) => {
    const res = await call<{ ok: boolean; value?: DebugState; error?: string }>('admin:debugSet', { ...d, ...v })
    if (res?.ok && res.value) patch({ debug: res.value })
    else toast(res?.error || 'That didn\'t work.', 'error')
  }
  return (
    <div>
      <Toolbar text="Test everything on your own. A local NPC plays the other player through the same steps a real one takes. Only you can see the NPC and use debug crackers." />
      <Group title="Debug mode" text="Also shows a live readout on screen: state, hand distance, tension and tug.">
        <Row title="Debug mode">
          <Switch checked={d.on} onCheckedChange={(v) => set({ on: v })} />
        </Row>
        <Row title="Outcome" wide><Segmented value={d.outcome} onChange={(v) => set({ outcome: v })} options={[{ value: 'random', label: 'Random' }, { value: 'win', label: 'I win' }, { value: 'lose', label: 'NPC wins' }]} /></Row>
        <Row title="NPC strength" text="How hard it pulls back" wide><Segmented value={d.npc} onChange={(v) => set({ npc: v })} options={[{ value: 'easy', label: 'Easy' }, { value: 'normal', label: 'Normal' }, { value: 'hard', label: 'Hard' }]} /></Row>
        <Row title="Force a jackpot" text="Draws from the pool's jackpot prizes"><Switch checked={d.jackpot} onCheckedChange={(v) => set({ jackpot: v })} /></Row>
        <Row title="Real prizes" text="Hand over the items, money and crown that come out"><Switch checked={d.pay} onCheckedChange={(v) => set({ pay: v })} /></Row>
      </Group>
      <Group title="Try it" text="The panel closes and you're holding or facing a cracker. No item needed.">
        <Row title="Cracker" wide><SelectField value={cracker} onChange={setCracker} options={data.crackers.map((c) => ({ value: c.id, label: c.label }))} /></Row>
        <Row title="Hold one out, or put it on a table" text="Stand still and the NPC takes the other end. Place it, take an end, and it comes to the other side" wide>
          <Button size="sm" onClick={() => run('admin:debugRun', { what: 'hold', id: cracker }, true)}><Hand /> Give me one</Button>
        </Row>
        <Row title="Take one from the NPC" text="It holds one out to you, so you're the second player" wide>
          <Button size="sm" onClick={() => run('admin:debugRun', { what: 'offer', id: cracker }, true)}><UserRound /> NPC offers</Button>
        </Row>
        <Row title="Skip to the pull" text="No walking up, straight to the tug" wide>
          <Button size="sm" variant="secondary" onClick={() => run('admin:test', { id: cracker }, true)}><Play /> Pull now</Button>
        </Row>
      </Group>
    </div>
  )
}
