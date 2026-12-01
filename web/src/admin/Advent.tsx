// The advent calendar's tabs.
import { useEffect, useState, type ReactNode } from 'react'
import { CalendarDays, DoorOpen, Eye, Gift, PackagePlus, Plus, RotateCcw, Trash2, Trophy, Users } from 'lucide-react'
import { cn } from '@/lib/utils'
import { call } from '@/lib/nui'
import { type AdventDoor, type AdventLiveData, type AdventPool, type AdventPrize, type AdventSettings, type PoolReward, type RewardSet, type RewardType } from '@/lib/types'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Switch } from '@/components/ui/switch'
import { StatTile, clock, toast } from '@/components/common'
import ItemImage from '@/components/ItemImage'
import { TYPES, act, changeType, counted, odds, placeholder, totalWeight, unnamed } from './prizes'
import { newId, useAdmin, useDraft } from './store'
import { Cell, DefaultsButton, EditorHeader, Group, ListCard, ListRow, NumberInput, OpenChevron, Row, SaveBar, Segmented, SelectField, Stepper, TextField, Toolbar, Warning, control } from './fields'

// ---------- live ----------

export function AdventLive() {
  const { data, patch } = useAdmin()
  const a = data.advent
  useEffect(() => {
    let alive = true
    const poll = async () => {
      const r = await call<AdventLiveData>('admin:adventLive')
      if (alive && r?.doors) patch({ advent: r })
    }
    void poll()
    const t = window.setInterval(poll, 4000)
    return () => { alive = false; window.clearInterval(t) }
  }, [patch])
  const most = Math.max(1, ...a.doors)
  return (
    <div>
      <div className="mb-5 grid grid-cols-2 gap-3 lg:grid-cols-4">
        <StatTile label="Today" value={a.day === 0 ? '-' : `${a.day} Dec`} sub={a.debugDay != null ? 'pretending, for you only' : a.day === 0 ? 'opens on 1 December' : `next door in ${clock(a.left)}`} icon={<CalendarDays />} />
        <StatTile label="Opened today" value={a.today} sub={`${a.open} looking at theirs now`} icon={<DoorOpen />} />
        <StatTile label="Taking part" value={a.players} sub="characters this year" icon={<Users />} />
        <StatTile label="Every door" value={a.finished} sub="got the bonus" icon={<Trophy />} />
      </div>
      <Toolbar text="How many characters have opened each door this year." />
      <div className="rounded-lg border border-white/[0.06] bg-white/[0.025] px-4 pt-5 pb-3">
        <div className="flex h-[190px] items-end gap-1.5">
          {a.doors.map((n, i) => (
            <div key={i} className="flex h-full min-w-0 flex-1 flex-col items-center justify-end gap-1.5" title={`Door ${i + 1}: ${n} opened`}>
              <span className="tnum text-[10.5px] font-bold text-white/60">{n || ''}</span>
              <div className={cn('w-full rounded-t-[3px]', i + 1 === a.day ? 'bg-white' : 'bg-white/25')} style={{ height: `${Math.max(n ? 3 : 1, (n / most) * 80)}%`, opacity: n ? 1 : 0.3 }} />
              <span className={cn('tnum text-[10.5px]', i + 1 === a.day ? 'font-black text-white' : 'text-white/35')}>{i + 1}</span>
            </div>
          ))}
        </div>
      </div>
      <div className="mt-5 flex gap-2">
        <Button size="sm" onClick={() => act('admin:adventTry', undefined, true)}><Eye /> Hold mine up</Button>
        <Button size="sm" variant="secondary" onClick={async () => { if (await act('admin:adventGive')) toast('A calendar was added to your inventory.', 'success') }}><PackagePlus /> Give me one</Button>
      </div>
    </div>
  )
}

// ---------- doors ----------

function summary(d: AdventDoor, pools: AdventPool[]) {
  if (d.type === 'pool') {
    const p = pools.find((x) => x.id === d.pool)
    return p ? `${d.draws} from ${p.label}` : 'Pool missing'
  }
  return d.prizes.length ? d.prizes.map((p) => p.label || p.item).join(', ') : 'Empty'
}

export function AdventDoors() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.adventDoors)
  const [open, setOpen] = useState<number | null>(null)
  const current = draft.find((d) => d.day === open)
  const bad = (d: AdventDoor) => (d.type === 'pool' ? !data.adventPools.some((p) => p.id === d.pool) : d.prizes.length === 0)
  const bar = <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('adventDoors', draft)} />

  if (current) {
    return (
      <div>
        <DoorEditor door={current} pools={data.adventPools} onBack={() => setOpen(null)} onStep={(n) => setOpen(Math.min(25, Math.max(1, current.day + n)))}
          onChange={(fn) => update((all) => { const d = all.find((x) => x.day === current.day); if (d) fn(d) })}
          onCopy={() => { update((all) => { for (const d of all) if (d.day > current.day && d.day <= 24) Object.assign(d, structuredClone({ ...current, day: d.day })) }); toast(`Copied to every door after ${current.day}.`, 'info') }} />
        {bar}
      </div>
    )
  }
  return (
    <div>
      <Toolbar text="Click a door to choose what's behind it. The bonus goes to everyone who opens all 24.">
        <DefaultsButton what="doors" onReset={() => reset('adventDoors')} />
      </Toolbar>
      <div className="grid grid-cols-3 gap-2 sm:grid-cols-4 lg:grid-cols-6">
        {draft.map((d) => (
          <button key={d.day} onClick={() => setOpen(d.day)} className={cn(
            'group flex min-h-[92px] min-w-0 flex-col rounded-lg border border-white/[0.06] bg-white/[0.025] p-3 text-left transition hover:bg-white/[0.06] focus-visible:ring-2 focus-visible:ring-white/65 focus-visible:outline-none',
            d.day === 25 && 'col-span-full min-h-0', d.day === data.advent.day && 'border-white/40',
          )}>
            <span className="flex items-center justify-between">
              <span className="text-[19px] leading-none font-black tracking-tight">{d.day === 25 ? 'Bonus for every door' : d.day}</span>
              {bad(d) ? <span className="text-[9.5px] font-extrabold tracking-[0.1em] text-warn uppercase">{d.type === 'pool' ? 'No pool' : 'Empty'}</span>
                : d.day === data.advent.day && <span className="text-[9.5px] font-extrabold tracking-[0.1em] text-white/60 uppercase">Today</span>}
            </span>
            {d.type === 'prizes' && d.prizes.length > 0 && <span className="mt-2 flex gap-1">{d.prizes.slice(0, 4).map((p, i) => <ItemImage key={i} item={p.item} type={p.type} label={p.label} className="size-6" />)}</span>}
            <span className="mt-auto line-clamp-2 pt-2 text-[11.5px] leading-snug text-white/50 group-hover:text-white/75">{summary(d, data.adventPools)}</span>
          </button>
        ))}
      </div>
      {bar}
    </div>
  )
}

function DoorEditor({ door, pools, onBack, onStep, onChange, onCopy }: {
  door: AdventDoor; pools: AdventPool[]; onBack: () => void; onStep: (n: number) => void; onChange: (fn: (d: AdventDoor) => void) => void; onCopy: () => void
}) {
  const bonus = door.day === 25
  return (
    <div>
      <EditorHeader back="All doors" onBack={onBack} title={bonus ? 'Bonus for every door' : `Door ${door.day}`} meta={bonus ? 'Paid once, on top of the last door' : `${door.day} December`}
        badge={<span className="flex size-10 items-center justify-center rounded-md bg-white/[0.06] text-[17px] font-black">{bonus ? <Trophy className="size-5 text-white/60" /> : door.day}</span>}>
        <Button size="sm" variant="ghost" disabled={door.day <= 1} onClick={() => onStep(-1)}>Previous</Button>
        <Button size="sm" variant="ghost" disabled={door.day >= 25} onClick={() => onStep(1)}>Next</Button>
        {!bonus && door.day < 24 && <Button size="sm" variant="secondary" onClick={onCopy}>Copy to later doors</Button>}
      </EditorHeader>
      <RewardFields reward={door} pools={pools} onChange={onChange}
        extra={<Row title="Message" text="Shown on the prize card" wide><TextField value={door.note} maxLength={120} placeholder="Optional" onChange={(v) => onChange((d) => { d.note = v })} /></Row>} />
    </div>
  )
}

/** What something gives: a list of set prizes, or draws from a loot pool. Used by calendar doors and the tree's rewards. */
export function RewardFields<R extends RewardSet>({ reward, pools, onChange, extra, empty }: {
  reward: R; pools: AdventPool[]; onChange: (fn: (r: R) => void) => void; extra?: ReactNode; empty?: string
}) {
  const cols = '36px 100px minmax(0,1fr) minmax(0,1fr) 90px 32px'
  const set = (i: number, fn: (p: AdventPrize) => void) => onChange((d) => fn(d.prizes[i]))
  const missing = reward.type === 'prizes' ? unnamed(reward.prizes) : 0
  return (
    <>
      <div className="mb-5 divide-y divide-white/[0.04] overflow-hidden rounded-lg border border-white/[0.06] bg-white/[0.025]">
        <Row title="Gives" text={reward.type === 'prizes' ? 'Everything in the list below, the same for everyone' : 'Random prizes from a loot pool'} wide>
          <Segmented value={reward.type} onChange={(v) => onChange((d) => { d.type = v; if (v === 'pool' && !d.pool) d.pool = pools[0]?.id ?? '' })} options={[{ value: 'prizes', label: 'Set prizes' }, { value: 'pool', label: 'Loot pool' }]} />
        </Row>
        {reward.type === 'pool' && <Row title="Loot pool" wide>{pools.length ? <SelectField value={pools.some((p) => p.id === reward.pool) ? reward.pool : ''} onChange={(v) => onChange((d) => { d.pool = v })} options={pools.map((p) => ({ value: p.id, label: p.label }))} /> : <span className="text-[12px] text-warn">Make a pool first</span>}</Row>}
        {reward.type === 'pool' && <Row title="Prizes drawn" text="Always different ones"><Stepper value={reward.draws} onChange={(v) => onChange((d) => { d.draws = v })} step={1} min={1} max={5} /></Row>}
        {extra}
      </div>
      {missing > 0 && <Warning>{missing} {missing === 1 ? 'prize has' : 'prizes have'} no name yet and won't be saved.</Warning>}
      {reward.type === 'prizes' && (
        <>
          <div className="overflow-x-auto rounded-lg border border-white/[0.06] bg-black/20"><div className="min-w-[720px]">
            <div className="grid items-center gap-2 border-b border-white/[0.06] px-3 py-2 text-[9.5px] font-extrabold tracking-[0.12em] text-white/35 uppercase" style={{ gridTemplateColumns: cols }}><span /><span>Gives</span><span>Name</span><span>Label</span><span>Amount</span><span /></div>
            {reward.prizes.length === 0 && <div className="px-4 py-6 text-center text-[11.5px] text-white/35">{empty ?? 'Nothing yet. They\'d only find the chocolate.'}</div>}
            {reward.prizes.map((p, i) => (
              <div key={i} className="grid items-center gap-2 border-b border-white/[0.04] px-3 py-2 last:border-0" style={{ gridTemplateColumns: cols }}>
                <ItemImage item={p.item} type={p.type} label={p.label} className="size-9" />
                <SelectField value={p.type} options={TYPES} onChange={(v) => set(i, (x) => changeType(x, v as RewardType))} />
                <Input className={cn(control, 'px-2 font-mono text-[11.5px] font-medium')} value={p.item} disabled={p.type === 'nothing'} placeholder={placeholder(p.type)} onChange={(e) => set(i, (x) => { x.item = e.target.value.trim() })} />
                <Input className={cn(control, 'px-2')} value={p.label} maxLength={48} onChange={(e) => set(i, (x) => { x.label = e.target.value })} />
                <NumberInput className={cn(control, 'px-1 text-center', !counted(p.type) && 'invisible')} min={1} value={p.amount} onChange={(v) => set(i, (x) => { x.amount = Math.max(1, Math.round(v)) })} />
                <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove prize" onClick={() => onChange((d) => { d.prizes.splice(i, 1) })}><Trash2 /></Button>
              </div>
            ))}
          </div></div>
          <Button size="sm" variant="secondary" className="mt-3" disabled={reward.prizes.length >= 8} onClick={() => onChange((d) => { d.prizes.push({ type: 'item', item: '', label: 'New prize', amount: 1 }) })}><Plus /> Add prize</Button>
        </>
      )}
    </>
  )
}

// ---------- loot pools ----------

export function AdventPools() {
  const { data } = useAdmin()
  const usedBy = (id: string) => data.adventDoors.filter((d) => d.type === 'pool' && d.pool === id).map((d) => (d.day === 25 ? 'bonus' : `door ${d.day}`))
  return <LootPools section="adventPools" usedBy={usedBy} what="calendar loot pools" text="For doors that give something random. These belong to the calendar; crackers have their own." empty="No pools. Doors can still have set prizes." />
}

/** An activity's own loot pools (calendar, tree). usedBy: what draws from a pool, for the list and the warning. */
export function LootPools({ section, usedBy, text, what, empty }: {
  section: 'adventPools' | 'treePools' | 'snowPools'; usedBy: (id: string) => string[]; text: string; what: string; empty: string
}) {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data[section])
  const [open, setOpen] = useState<string | null>(null)
  const current = draft.find((p) => p.id === open)
  const cols = 'minmax(0,1fr) 90px minmax(0,1.4fr) 20px'
  const bar = <SaveBar dirty={dirty} onDiscard={() => { if (open && !data[section].some((p) => p.id === open)) setOpen(null); discard() }} onSave={() => save(section, draft)} />
  if (current) {
    const used = usedBy(current.id)
    return (
      <div>
        <EditorHeader back="All pools" onBack={() => setOpen(null)} title={current.label} meta={used.length ? `Used by ${used.join(', ')}` : 'Not used yet'}
          onDelete={() => { setOpen(null); update((d) => d.filter((p) => p.id !== current.id)) }} deleteText={used.length ? 'What uses it would give nothing until you pick another pool.' : undefined}
          badge={<span className="flex size-10 items-center justify-center rounded-md bg-white/[0.06] text-white/60"><Gift className="size-5" /></span>}>
          <Input className={cn(control, 'w-[200px]')} value={current.label} maxLength={48} aria-label="Pool name" onChange={(e) => update((d) => { const p = d.find((x) => x.id === current.id); if (p) p.label = e.target.value })} />
        </EditorHeader>
        <PoolRewards pool={current} onChange={(fn) => update((d) => { const p = d.find((x) => x.id === current.id); if (p) fn(p) })} />
        {bar}
      </div>
    )
  }
  return (
    <div>
      <Toolbar text={text}>
        <DefaultsButton what={what} onReset={() => reset(section)} />
        <Button size="sm" onClick={() => { const id = newId('pool'); update((d) => { d.push({ id, label: 'New pool', rewards: [] }) }); setOpen(id) }}><Plus /> New pool</Button>
      </Toolbar>
      <ListCard cols={cols} head={['Pool', 'Prizes', 'Used by', '']} count={draft.length} empty={empty}>
        {draft.map((p) => (
          <ListRow key={p.id} cols={cols} onOpen={() => setOpen(p.id)}>
            <Cell title={p.label} />
            <span className="tnum text-[13px] font-bold">{p.rewards.length}</span>
            <span className="truncate text-[12px] text-white/45">{usedBy(p.id).join(', ') || 'Nothing'}</span>
            <OpenChevron />
          </ListRow>
        ))}
      </ListCard>
      {bar}
    </div>
  )
}

function PoolRewards({ pool, onChange }: { pool: AdventPool; onChange: (fn: (p: AdventPool) => void) => void }) {
  const total = totalWeight(pool.rewards)
  const set = (i: number, fn: (r: PoolReward) => void) => onChange((p) => fn(p.rewards[i]))
  const cols = '36px 100px minmax(0,1fr) minmax(0,1fr) 72px 72px 72px 52px 32px'
  const missing = unnamed(pool.rewards)
  return (
    <div>
      {missing > 0 && <Warning>{missing} {missing === 1 ? 'prize has' : 'prizes have'} no name yet and won't be saved.</Warning>}
      {pool.rewards.length > 0 && total === 0 && <Warning>Every weight is 0, so nothing can be drawn.</Warning>}
      <div className="overflow-x-auto rounded-lg border border-white/[0.06] bg-black/20"><div className="min-w-[860px]">
        <div className="grid items-center gap-2 border-b border-white/[0.06] px-3 py-2 text-[9.5px] font-extrabold tracking-[0.12em] text-white/35 uppercase" style={{ gridTemplateColumns: cols }}><span /><span>Gives</span><span>Name</span><span>Label</span><span>Min</span><span>Max</span><span>Weight</span><span>Odds</span><span /></div>
        {pool.rewards.length === 0 && <div className="px-4 py-6 text-center text-[11.5px] text-white/35">No prizes yet.</div>}
        {pool.rewards.map((r, i) => {
          return (
            <div key={i} className="grid items-center gap-2 border-b border-white/[0.04] px-3 py-2 last:border-0" style={{ gridTemplateColumns: cols }}>
              <ItemImage item={r.item} type={r.type} label={r.label} className="size-9" />
              <SelectField value={r.type} options={TYPES} onChange={(v) => set(i, (x) => changeType(x, v as RewardType))} />
              <Input className={cn(control, 'px-2 font-mono text-[11.5px] font-medium')} value={r.item} disabled={r.type === 'nothing'} placeholder={placeholder(r.type)} onChange={(e) => set(i, (x) => { x.item = e.target.value.trim() })} />
              <Input className={cn(control, 'px-2')} value={r.label} maxLength={48} onChange={(e) => set(i, (x) => { x.label = e.target.value })} />
              <NumberInput className={cn(control, 'px-1 text-center', !counted(r.type) && 'invisible')} min={1} value={r.min} onChange={(v) => set(i, (x) => { x.min = Math.max(1, Math.round(v)) })} />
              <NumberInput className={cn(control, 'px-1 text-center', !counted(r.type) && 'invisible')} min={1} value={r.max} onChange={(v) => set(i, (x) => { x.max = Math.max(1, Math.round(v)) })} />
              <NumberInput className={cn(control, 'px-1 text-center')} min={0} value={r.weight} onChange={(v) => set(i, (x) => { x.weight = Math.max(0, Math.round(v)) })} />
              <span className="tnum text-[12px] font-bold text-white/70">{odds(r.weight, total)}</span>
              <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove prize" onClick={() => onChange((p) => { p.rewards.splice(i, 1) })}><Trash2 /></Button>
            </div>
          )
        })}
      </div></div>
      <Button size="sm" variant="secondary" className="mt-3" onClick={() => onChange((p) => { p.rewards.push({ type: 'item', item: '', label: 'New prize', min: 1, max: 1, weight: 10 }) })}><Plus /> Add prize</Button>
    </div>
  )
}

// ---------- settings ----------

export function AdventSettingsTab() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.adventSettings)
  const set = <K extends keyof AdventSettings>(k: K, v: AdventSettings[K]) => update((d) => { d[k] = v })
  return (
    <div>
      <Toolbar text="Changes apply to everyone as soon as you save."><DefaultsButton what="calendar settings" onReset={() => reset('adventSettings')} /></Toolbar>
      <Group title="Calendar" text="Progress belongs to the character, so a second calendar never gives a second prize.">
        <Row title="Advent calendar" text="Turn the activity on or off"><Switch checked={draft.enabled} onCheckedChange={(v) => set('enabled', v)} /></Row>
        <Row title="Item" text="Used to hold it up" wide><TextField value={draft.item} onChange={(v) => set('item', v.trim())} mono /></Row>
        <Row title="One free each" text="/advent hands every character a calendar once a year"><Switch checked={draft.freeClaim} onCheckedChange={(v) => set('freeClaim', v)} /></Row>
        <Row title="Announce the bonus" text="Tell everyone when somebody opens the last door"><Switch checked={draft.announceBonus} onCheckedChange={(v) => set('announceBonus', v)} /></Row>
      </Group>
      <Group title="Dates" text="A door opens at midnight on its day.">
        <Row title="Doors from past days" wide>
          <Segmented value={draft.catchUp} onChange={(v) => set('catchUp', v)} options={[{ value: 'always', label: 'Can open' }, { value: 'days', label: 'For a while' }, { value: 'never', label: 'Missed' }]} />
        </Row>
        {draft.catchUp === 'days' && <Row title="Days to catch up"><Stepper value={draft.catchUpDays} onChange={(v) => set('catchUpDays', v)} step={1} min={1} max={23} unit="days" /></Row>}
        {draft.catchUp !== 'never' && <Row title="Catching up ends after" text="Unopened doors stay shut from then on"><Stepper value={draft.lastDay} onChange={(v) => set('lastDay', v)} step={1} min={24} max={31} unit="Dec" /></Row>}
        <Row title="Clock" text="Hours to add to the server's clock, so doors open at your midnight"><Stepper value={draft.hourOffset} onChange={(v) => set('hourOffset', Math.round(v))} step={1} min={-23} max={23} unit="h" /></Row>
      </Group>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('adventSettings', draft)} />
    </div>
  )
}

// ---------- debug ----------

export function AdventDebug() {
  const { data, patch } = useAdmin()
  const a = data.advent
  const [day, setDay] = useState(a.debugDay ?? (a.day || 1))
  const run = async (name: string, args?: unknown) => { const r = await act<AdventLiveData>(name, args); if (r?.value) patch({ advent: r.value }) }
  return (
    <div>
      <Toolbar text="Only affects you. Prizes are real, and everyone else keeps the real date." />
      <Group title="Date" text={a.debugDay != null ? `For you it's ${a.debugDay} December.` : 'You\'re on the real date.'}>
        <Row title="Pretend it's" text="0 is before December" wide>
          <Stepper value={day} onChange={setDay} step={1} min={0} max={31} unit="Dec" />
          <Button size="sm" onClick={() => run('admin:adventDay', { day })}>Set</Button>
        </Row>
        <Row title="Real date"><Button size="sm" variant="secondary" disabled={a.debugDay == null} onClick={() => run('admin:adventDay', {})}><RotateCcw /> Go back</Button></Row>
      </Group>
      <Group title="Try it">
        <Row title="Hold it up" text="Gives you a calendar first if you have none"><Button size="sm" onClick={() => act('admin:adventTry', undefined, true)}><Eye /> Open</Button></Row>
        <Row title="Shut all your doors" text="Yours only. You can open them, and win, again"><Button size="sm" variant="secondary" onClick={async () => { await run('admin:adventReset'); toast('All your doors are shut again.', 'success') }}><RotateCcw /> Reset</Button></Row>
      </Group>
    </div>
  )
}
