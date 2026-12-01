import { useState } from 'react'
import { Copy, Gift, Plus, Star, Trash2 } from 'lucide-react'
import { cn } from '@/lib/utils'
import { GIFTS, GIFT_LABEL, type Pool, type Reward, type RewardType } from '@/lib/types'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { newId, useAdmin, useDraft } from './store'
import { Cell, Confirm, DefaultsButton, EditorHeader, ListCard, ListRow, NoOpen, NumberInput, OpenChevron, SaveBar, Segmented, SelectField, Stepper, Toolbar, Warning, control } from './fields'

const TYPES: { value: RewardType; label: string }[] = [
  { value: 'item', label: 'Item' }, { value: 'money', label: 'Money' }, { value: 'event', label: 'Event' }, { value: 'nothing', label: 'Nothing' },
]

export default function Pools() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.pools)
  const [open, setOpen] = useState<string | null>(null)
  const current = draft.find((p) => p.id === open)
  const usedBy = (id: string) => data.crackers.filter((c) => c.pool === id)
  const cols = 'minmax(0,1.3fr) 90px 150px 150px minmax(0,1fr) 72px 20px'

  const add = (copy?: Pool) => {
    const id = newId('pool')
    update((d) => { d.push(copy ? { ...structuredClone(copy), id, label: `${copy.label} copy` } : { id, label: 'New pool', crownChance: 100, crownFor: 'winner', jokeChance: 100, confettiChance: 50, minDraws: 1, maxDraws: 1, rewards: [] }) })
    if (!copy) setOpen(id)
  }

  return (
    <div>
      {current ? (
        <Editor
          key={current.id} pool={current} used={usedBy(current.id).map((c) => c.label)} onBack={() => setOpen(null)} canDelete={draft.length > 1}
          onChange={(fn) => update((d) => { const p = d.find((x) => x.id === current.id); if (p) fn(p) })}
          onDelete={() => { setOpen(null); update((d) => d.filter((p) => p.id !== current.id)) }}
        />
      ) : (
        <>
          <Toolbar text="What can be inside a cracker. Every cracker type points at one of these pools.">
            <DefaultsButton what="loot pools" onReset={() => reset('pools')} />
            <Button size="sm" onClick={() => add()}><Plus /> New pool</Button>
          </Toolbar>
          <ListCard cols={cols} head={['Pool', 'Prizes', 'Crown', 'Joke / confetti', 'Used by', '', '']} count={draft.length}>
            {draft.map((p) => (
              <ListRow key={p.id} cols={cols} onOpen={() => setOpen(p.id)}>
                <Cell title={p.label} sub={p.minDraws === p.maxDraws ? `${p.maxDraws} drawn per cracker` : `${p.minDraws}-${p.maxDraws} drawn per cracker`} />
                <span className="tnum text-[13px] font-bold">{p.rewards.length}</span>
                <Cell title={`${p.crownChance}%`} sub={p.crownFor === 'both' ? 'Both players' : 'The winner'} />
                <span className="tnum text-[12px] text-white/60">{p.jokeChance}% / {p.confettiChance}%</span>
                <span className="truncate text-[12px] text-white/45">{usedBy(p.id).map((c) => c.label).join(', ') || 'Nothing'}</span>
                <NoOpen><Button size="icon-sm" variant="ghost" title="Duplicate" onClick={() => add(p)}><Copy /></Button></NoOpen>
                <OpenChevron />
              </ListRow>
            ))}
          </ListCard>
        </>
      )}
      <SaveBar dirty={dirty} onDiscard={() => { if (open && !data.pools.some((p) => p.id === open)) setOpen(null); discard() }} onSave={() => save('pools', draft)} />
    </div>
  )
}

function Percent({ title, value, onChange }: { title: string; value: number; onChange: (v: number) => void }) {
  return (
    <div className="flex items-center justify-between gap-3 px-4 py-3">
      <span className="text-[13px] font-medium">{title}</span>
      <Stepper value={value} onChange={(v) => onChange(Math.round(v))} step={5} min={0} max={100} unit="%" />
    </div>
  )
}

function Editor({ pool, used, onBack, onChange, onDelete, canDelete }: {
  pool: Pool; used: string[]; onBack: () => void; canDelete: boolean; onChange: (fn: (p: Pool) => void) => void; onDelete: () => void
}) {
  const [remove, setRemove] = useState<number | null>(null)
  const total = pool.rewards.reduce((n, r) => n + Math.max(0, r.weight), 0)
  const set = (i: number, fn: (r: Reward) => void) => onChange((p) => fn(p.rewards[i]))
  const cols = '138px 92px minmax(0,1fr) minmax(0,1fr) 62px 62px 96px 62px 54px 30px 30px'
  const missing = pool.rewards.filter((r) => r.type !== 'nothing' && !r.item).length

  return (
    <div>
      <EditorHeader
        back="All pools" onBack={onBack} title={pool.label} meta={used.length ? `Used by ${used.join(', ')}` : 'Not used by any cracker yet'}
        onDelete={canDelete ? onDelete : undefined} deleteText="Crackers using it fall back to the first pool in the list."
        badge={<span className="flex size-10 items-center justify-center rounded-md bg-white/[0.06] text-white/60"><Gift className="size-5" /></span>}
      >
        <Input className={cn(control, 'w-[200px]')} value={pool.label} maxLength={48} aria-label="Pool name" onChange={(e) => onChange((p) => { p.label = e.target.value })} />
      </EditorHeader>

      <div className="mb-5 grid grid-cols-1 overflow-hidden rounded-lg border border-white/[0.06] bg-white/[0.025] lg:grid-cols-2 [&>*]:border-b [&>*]:border-white/[0.04]">
        <Percent title="Paper crown" value={pool.crownChance} onChange={(v) => onChange((p) => { p.crownChance = v })} />
        <div className="flex items-center justify-between gap-3 px-4 py-3">
          <span className="text-[13px] font-medium">Crown goes to</span>
          <Segmented value={pool.crownFor} onChange={(v) => onChange((p) => { p.crownFor = v })} options={[{ value: 'winner', label: 'Winner' }, { value: 'both', label: 'Both' }]} />
        </div>
        <Percent title="Joke" value={pool.jokeChance} onChange={(v) => onChange((p) => { p.jokeChance = v })} />
        <Percent title="Big confetti burst" value={pool.confettiChance} onChange={(v) => onChange((p) => { p.confettiChance = v })} />
        <div className="flex items-center justify-between gap-3 px-4 py-3">
          <span className="text-[13px] font-medium">Prizes drawn, at least</span>
          <Stepper value={pool.minDraws} onChange={(v) => onChange((p) => { p.minDraws = v; p.maxDraws = Math.max(v, p.maxDraws) })} step={1} min={0} max={5} />
        </div>
        <div className="flex items-center justify-between gap-3 px-4 py-3">
          <span className="text-[13px] font-medium">Prizes drawn, at most</span>
          <Stepper value={pool.maxDraws} onChange={(v) => onChange((p) => { p.maxDraws = v; p.minDraws = Math.min(v, p.minDraws) })} step={1} min={0} max={5} />
        </div>
      </div>

      {missing > 0 && <Warning>{missing} {missing === 1 ? 'prize has' : 'prizes have'} no name yet and won't be saved.</Warning>}
      {pool.rewards.length > 0 && total === 0 && <Warning>Every weight is 0, so nothing can be drawn.</Warning>}

      <div className="overflow-x-auto rounded-lg border border-white/[0.06] bg-black/20">
        <div className="min-w-[960px]">
          <div className="grid items-center gap-2 border-b border-white/[0.06] px-3 py-2 text-[9.5px] font-extrabold tracking-[0.12em] text-white/35 uppercase" style={{ gridTemplateColumns: cols }}>
            <span>Toy</span><span>Gives</span><span>Name</span><span>Label</span><span>Min</span><span>Max</span><span>Goes to</span><span>Weight</span><span>Odds</span><span title="Jackpot">JP</span><span />
          </div>
          {pool.rewards.length === 0 && <div className="px-4 py-6 text-center text-[11.5px] text-white/35">No prizes yet. Without any it's just the bang, the crown and the joke.</div>}
          {pool.rewards.map((r, i) => {
            const counted = r.type === 'item' || r.type === 'money'
            return (
              <div key={i} className="grid items-center gap-2 border-b border-white/[0.04] px-3 py-2 last:border-0" style={{ gridTemplateColumns: cols }}>
                <SelectField value={r.prop || 'none'} onChange={(v) => set(i, (x) => { x.prop = v === 'none' ? '' : v })}
                  options={[{ value: 'none', label: 'None' }, ...GIFTS.map((g) => ({ value: g, label: <span className="flex items-center gap-1.5"><img src={`./props/gift_${g}.webp`} alt="" className="size-5 object-contain" />{GIFT_LABEL[g]}</span> }))]} />
                <SelectField value={r.type} options={TYPES} onChange={(v) => set(i, (x) => {
                  const was = x.type
                  x.type = v as RewardType
                  if (v === 'money') x.item = 'cash'
                  else if (v === 'nothing' || was === 'money') x.item = ''
                })} />
                <Input className={cn(control, 'px-2 font-mono text-[11.5px] font-medium')} value={r.item} disabled={r.type === 'nothing'}
                  placeholder={r.type === 'money' ? 'account' : r.type === 'event' ? 'event_name' : r.type === 'nothing' ? '-' : 'item_name'}
                  onChange={(e) => set(i, (x) => { x.item = e.target.value.trim() })} />
                <Input className={cn(control, 'px-2')} value={r.label} maxLength={48} onChange={(e) => set(i, (x) => { x.label = e.target.value })} />
                <NumberInput className={cn(control, 'px-1 text-center', !counted && 'invisible')} min={1} value={r.min} onChange={(v) => set(i, (x) => { x.min = Math.max(1, Math.round(v)) })} />
                <NumberInput className={cn(control, 'px-1 text-center', !counted && 'invisible')} min={1} value={r.max} onChange={(v) => set(i, (x) => { x.max = Math.max(1, Math.round(v)) })} />
                <SelectField value={r.to} onChange={(v) => set(i, (x) => { x.to = v as Reward['to'] })} options={[{ value: 'winner', label: 'Winner' }, { value: 'loser', label: 'Loser' }, { value: 'both', label: 'Both' }]} />
                <NumberInput className={cn(control, 'px-1 text-center')} min={0} value={r.weight} onChange={(v) => set(i, (x) => { x.weight = Math.max(0, Math.round(v)) })} />
                <span className="tnum text-[12px] font-bold text-white/70">{total ? ((Math.max(0, r.weight) / total) * 100).toFixed(r.weight / total < 0.1 ? 1 : 0) : 0}%</span>
                <button type="button" aria-label="Jackpot" aria-pressed={r.jackpot} title="Jackpot: fanfare, extra confetti and an announcement" onClick={() => set(i, (x) => { x.jackpot = !x.jackpot })}
                  className={cn('flex size-7 items-center justify-center rounded-md transition hover:bg-white/[0.07]', r.jackpot ? 'text-warn' : 'text-white/20 hover:text-white/60')}><Star className={cn('size-4', r.jackpot && 'fill-current')} /></button>
                <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove prize" onClick={() => setRemove(i)}><Trash2 /></Button>
              </div>
            )
          })}
        </div>
      </div>
      <div className="mt-3 flex items-center justify-between gap-4">
        <Button size="sm" variant="secondary" onClick={() => onChange((p) => { p.rewards.push({ type: 'item', item: '', label: 'New prize', min: 1, max: 1, weight: 10, to: 'winner', prop: 'gift', jackpot: false }) })}><Plus /> Add prize</Button>
        <span className="text-right text-[11px] text-white/35">
          {pool.rewards.some((r) => r.type === 'event') ? 'Events fire bakery_christmascrackers:reward:<name> on the server.' : 'Odds are for the first draw. A cracker never holds the same prize twice.'}
        </span>
      </div>
      <Confirm open={remove !== null} onOpenChange={(v) => { if (!v) setRemove(null) }} title={`Remove ${remove !== null ? pool.rewards[remove]?.label || 'this prize' : ''}?`} text="It's taken out when you save." confirm="Remove"
        onConfirm={() => { const i = remove; if (i !== null) onChange((p) => { p.rewards.splice(i, 1) }) }} />
    </div>
  )
}
