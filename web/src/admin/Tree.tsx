// The community tree's tabs.
import { useEffect, useState, type ReactNode } from 'react'
import { Gift, MapPin, Navigation, PackagePlus, Plus, RotateCcw, Trash2, TreePine, Trophy } from 'lucide-react'
import { cn } from '@/lib/utils'
import { call, nui, useNuiEvent } from '@/lib/nui'
import { TREE_PARTS, TREE_PART_LABEL, type TreeDonation, type TreeGoal, type TreeLiveData, type TreeSettings, type TreeSpot } from '@/lib/types'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Switch } from '@/components/ui/switch'
import { Empty, toast } from '@/components/common'
import ItemImage from '@/components/ItemImage'
import { act } from './prizes'
import { LootPools, RewardFields } from './Advent'
import { ago, newId, treeLive, useAdmin, useDraft } from './store'
import { Cell, Confirm, DefaultsButton, EditorHeader, Group, ListCard, ListRow, NumberInput, OpenChevron, Row, SaveBar, Segmented, SelectField, Stepper, TextField, Toolbar, Warning, control } from './fields'

const fmt = (n: number) => n.toLocaleString('en-GB')

// ---------- live ----------

// Keeps data.tree fresh while a tree tab is open.
function useTreePoll() {
  const { patch } = useAdmin()
  useEffect(() => {
    let alive = true
    const poll = async () => {
      const r = await call<TreeLiveData>('admin:treeLive')
      if (alive && r?.round) patch({ tree: treeLive(r) })
    }
    void poll()
    const timer = window.setInterval(poll, 3000)
    return () => { alive = false; window.clearInterval(timer) }
  }, [patch])
}

// The panel steps aside while you aim (client/tree.lua), then says how it went.
function usePlace() {
  const { patch } = useAdmin()
  useNuiEvent<{ ok: boolean; what: 'tree' | 'board'; cancelled?: boolean; value?: TreeLiveData; error?: string }>('treePlaced', (r) => {
    if (!r || r.cancelled) return
    if (!r.ok) return toast(r.error || "That didn't work.", 'error')
    if (r.value) patch({ tree: treeLive(r.value) })
    toast(r.what === 'tree' ? 'The tree is up.' : 'The board is up.', 'success')
  })
  return async (what: 'tree' | 'board') => {
    const r = await nui<{ ok: boolean }>('admin:treePick', { what })
    if (!r?.ok) toast("Can't place it right now.", 'error')
  }
}

export function TreeLive() {
  const { data, patch } = useAdmin()
  useTreePoll()
  const place = usePlace()
  const t = data.tree
  const run = async (name: string, args?: unknown) => { const r = await act<TreeLiveData>(name, args); if (r?.value) patch({ tree: treeLive(r.value) }); return r }
  if (!t.tree) {
    return (
      <Empty title="No tree yet" icon={<TreePine />}>
        <span className="mb-4 block">Aim at the ground where it should stand, like putting a cracker down.</span>
        <Button size="sm" onClick={() => place('tree')}><MapPin /> Place the tree</Button>
      </Empty>
    )
  }
  const goals = data.treeGoals
  const next = goals[t.stage]
  const prev = t.stage > 0 ? goals[t.stage - 1].points : 0
  const part = next ? Math.min(1, Math.max(0, (t.total - prev) / Math.max(1, next.points - prev))) : 1
  return (
    <div>
      <div className="mb-6 rounded-lg border border-white/[0.06] bg-white/[0.025] p-5">
        <div className="flex items-end justify-between gap-4">
          <div>
            <div className="text-[10px] font-extrabold tracking-[0.14em] text-white/35 uppercase">Points given</div>
            <div className="tnum mt-2 text-[30px] leading-none font-black tracking-tight">{fmt(t.total)}</div>
          </div>
          <div className="text-right text-[12.5px] text-white/55">
            {next ? <><b className="tnum text-white">{fmt(next.points - t.total)}</b> to {next.label.toLowerCase()}</> : 'Finished. Thank you, everyone!'}
          </div>
        </div>
        <div className="mt-4 h-2 overflow-hidden rounded-full bg-white/[0.07]"><div className="h-full rounded-full bg-white" style={{ width: `${part * 100}%` }} /></div>
        <div className="mt-3 text-[11.5px] text-white/40">Goal {Math.min(t.stage + 1, goals.length)} of {goals.length} · {fmt(t.givers)} {t.givers === 1 ? 'giver' : 'givers'} · {t.baubles} baubles hung</div>
      </div>
      <Group title="In the world" text="Move aims like putting a cracker down: look at the spot, scroll to turn, E to place.">
        <Spot label="Tree" icon={<TreePine className="size-4" />} at={t.tree} onPlace={() => place('tree')} onRemove={() => run('admin:treeRemove', { what: 'tree' })} />
        <Spot label="Leaderboard" icon={<MapPin className="size-4" />} at={t.board} onPlace={() => place('board')} onRemove={() => run('admin:treeRemove', { what: 'board' })} />
      </Group>
    </div>
  )
}

export function TreeGivers() {
  const { data } = useAdmin()
  useTreePoll()
  const t = data.tree
  const cols = 'minmax(0,1fr) minmax(0,1.3fr) 90px 80px'
  return (
    <div className="grid gap-5 lg:grid-cols-2">
      <div>
        <Toolbar text="Top givers." />
        {t.top.length === 0 ? <Empty title="Nobody yet" icon={<Trophy />}>Gifts to the tree show up here.</Empty> : (
          <ListCard cols="28px minmax(0,1fr) 90px" head={['', 'Character', 'Points']} count={t.top.length}>
            {t.top.map((r, i) => (
              <ListRow key={i} cols="28px minmax(0,1fr) 90px">
                <span className="tnum text-[12px] font-black text-white/45">{i + 1}</span>
                <Cell title={r.name} />
                <span className="tnum text-[12.5px] font-bold">{fmt(r.points)}</span>
              </ListRow>
            ))}
          </ListCard>
        )}
      </div>
      <div>
        <Toolbar text="Latest gifts, since the restart." />
        {t.recent.length === 0 ? <Empty title="No gifts yet" icon={<Gift />}>They show up here as they happen.</Empty> : (
          <ListCard cols={cols} head={['Who', 'Gave', 'Points', 'When']} count={t.recent.length}>
            {t.recent.slice(0, 10).map((r, i) => (
              <ListRow key={i} cols={cols}>
                <Cell title={r.name} />
                <span className="truncate text-[12px] text-white/65">{r.what}</span>
                <span className="tnum text-[12.5px] font-bold">+{fmt(r.points)}</span>
                <span className="text-[11.5px] text-white/40">{ago(r.at, t.serverTime)}</span>
              </ListRow>
            ))}
          </ListCard>
        )}
      </div>
    </div>
  )
}

function Spot({ label, icon, at, onPlace, onRemove }: { label: string; icon: ReactNode; at: TreeSpot | false; onPlace: () => void; onRemove: () => void }) {
  return (
    <Row icon={icon} title={label} text={at ? 'Placed' : 'Not placed'} wide>
      {at && <Button size="icon-sm" variant="ghost" aria-label="Go there" title="Go there" onClick={() => nui('admin:teleport', at)}><Navigation /></Button>}
      {at && <Button size="icon-sm" variant="ghost" aria-label="Remove" title="Remove" className="hover:text-bad" onClick={onRemove}><Trash2 /></Button>}
      <Button size="sm" onClick={onPlace}><MapPin /> {at ? 'Move' : 'Place'}</Button>
    </Row>
  )
}

// ---------- goals ----------

export function TreeGoals() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.treeGoals)
  const [open, setOpen] = useState<string | null>(null)
  const current = draft.find((g) => g.id === open)
  const bar = <SaveBar dirty={dirty} onDiscard={() => { if (open && !data.treeGoals.some((g) => g.id === open)) setOpen(null); discard() }} onSave={() => save('treeGoals', draft)} />
  const order = draft.some((g, i) => i > 0 && g.points <= draft[i - 1].points)
  if (current) {
    const i = draft.indexOf(current)
    const set = (fn: (g: TreeGoal) => void) => update((d) => { const g = d.find((x) => x.id === current.id); if (g) fn(g) })
    return (
      <div>
        <EditorHeader back="All goals" onBack={() => setOpen(null)} title={current.label} meta={i === draft.length - 1 ? 'The last goal: it finishes the tree' : `Goal ${i + 1} of ${draft.length}`}
          onDelete={draft.length > 1 ? () => { setOpen(null); update((d) => d.filter((g) => g.id !== current.id)) } : undefined}
          badge={<span className="flex size-10 items-center justify-center rounded-md bg-white/[0.06] text-[17px] font-black">{i + 1}</span>} />
        <div className="mb-5 divide-y divide-white/[0.04] overflow-hidden rounded-lg border border-white/[0.06] bg-white/[0.025]">
          <Row title="Name" text="Shown to players and on the board" wide><TextField value={current.label} maxLength={48} onChange={(v) => set((g) => { g.label = v })} /></Row>
          <Row title="Points" text="The tree's total that reaches it"><NumberInput className={cn(control, 'w-[130px] px-2')} min={1} value={current.points} onChange={(v) => set((g) => { g.points = Math.max(1, Math.round(v)) })} /></Row>
          <Row title="Lights up" text="What appears on the tree when it's reached" wide>
            <Segmented value={current.part} onChange={(v) => set((g) => { g.part = v })} options={[...TREE_PARTS.map((p) => ({ value: p, label: TREE_PART_LABEL[p] })), { value: '' as const, label: 'Nothing' }]} />
          </Row>
        </div>
        <Toolbar text="Reward: everyone who gave at least the minimum (Settings) collects this at the tree once it's reached." />
        <RewardFields reward={current.reward} pools={data.treePools} onChange={(fn) => set((g) => fn(g.reward))} empty="No reward for this one." />
        {bar}
      </div>
    )
  }
  const cols = '36px minmax(0,1fr) 110px 110px minmax(0,1fr) 20px'
  const reward = (g: TreeGoal) => g.reward.type === 'pool' ? `${g.reward.draws} from ${data.treePools.find((p) => p.id === g.reward.pool)?.label ?? 'a missing pool'}` : g.reward.prizes.map((p) => p.label).join(', ') || 'Nothing'
  return (
    <div>
      <Toolbar text="Each goal lights the tree up a bit more. They're reached in order, and the last one finishes the tree.">
        <DefaultsButton what="goals" onReset={() => reset('treeGoals')} />
        <Button size="sm" disabled={draft.length >= 10} onClick={() => { const id = newId('goal'); update((d) => { d.push({ id, label: 'New goal', points: (d[d.length - 1]?.points ?? 0) + 10000, part: '', reward: { type: 'prizes', pool: '', draws: 1, prizes: [] } }) }); setOpen(id) }}><Plus /> New goal</Button>
      </Toolbar>
      {order && <Warning>Every goal needs more points than the one before it. Out of order ones are raised when you save.</Warning>}
      <ListCard cols={cols} head={['', 'Goal', 'Points', 'Lights up', 'Reward', '']} count={draft.length}>
        {draft.map((g, i) => (
          <ListRow key={g.id} cols={cols} onOpen={() => setOpen(g.id)}>
            <span className="tnum text-[13px] font-black text-white/45">{i + 1}</span>
            <Cell title={g.label} sub={i < data.tree.stage ? 'Reached' : undefined} />
            <span className="tnum text-[13px] font-bold">{fmt(g.points)}</span>
            <span className="text-[12px] text-white/60">{TREE_PART_LABEL[g.part]}</span>
            <span className="truncate text-[12px] text-white/45">{reward(g)}</span>
            <OpenChevron />
          </ListRow>
        ))}
      </ListCard>
      {bar}
    </div>
  )
}

// ---------- what can be given ----------

export function TreeDonations() {
  const { data, save, reset } = useAdmin()
  const { draft, dirty, update, discard } = useDraft(data.treeDonations)
  const set = (i: number, fn: (d: TreeDonation) => void) => update((all) => fn(all[i]))
  const cols = '36px 96px minmax(0,1fr) minmax(0,1fr) 88px 80px 72px 32px'
  const missing = draft.filter((d) => !d.item).length
  return (
    <div>
      <Toolbar text="Every unit given is worth its points, and one gift is at most the max. Money goes out of the economy. Nothing the tree rewards can be on this list.">
        <DefaultsButton what="donations" onReset={() => reset('treeDonations')} />
      </Toolbar>
      {missing > 0 && <Warning>{missing} {missing === 1 ? 'row has' : 'rows have'} no item or account yet and won't be saved.</Warning>}
      <div className="overflow-x-auto rounded-lg border border-white/[0.06] bg-black/20"><div className="min-w-[860px]">
        <div className="grid items-center gap-2 border-b border-white/[0.06] px-3 py-2 text-[9.5px] font-extrabold tracking-[0.12em] text-white/35 uppercase" style={{ gridTemplateColumns: cols }}>
          <span /><span>Gives</span><span>Item / account</span><span>Label</span><span>Unit</span><span>Points</span><span>Max</span><span />
        </div>
        {draft.length === 0 && <div className="px-4 py-6 text-center text-[11.5px] text-white/35">Nothing can be given yet.</div>}
        {draft.map((d, i) => (
          <div key={d.id} className="grid items-center gap-2 border-b border-white/[0.04] px-3 py-2 last:border-0" style={{ gridTemplateColumns: cols }}>
            <ItemImage item={d.item} type={d.type} label={d.label} className="size-9" />
            <SelectField value={d.type} options={[{ value: 'item', label: 'Item' }, { value: 'money', label: 'Money' }]} onChange={(v) => set(i, (x) => { x.type = v as TreeDonation['type']; if (v === 'money') { x.item = 'cash'; x.unit = 100 } else { x.item = ''; x.unit = 1 } })} />
            <Input className={cn(control, 'px-2 font-mono text-[11.5px] font-medium')} value={d.item} placeholder={d.type === 'money' ? 'account' : 'item_name'} onChange={(e) => set(i, (x) => { x.item = e.target.value.trim() })} />
            <Input className={cn(control, 'px-2')} value={d.label} maxLength={48} onChange={(e) => set(i, (x) => { x.label = e.target.value })} />
            <NumberInput className={cn(control, 'px-1 text-center')} min={1} value={d.unit} onChange={(v) => set(i, (x) => { x.unit = Math.max(1, Math.round(v)) })} />
            <NumberInput className={cn(control, 'px-1 text-center')} min={1} value={d.points} onChange={(v) => set(i, (x) => { x.points = Math.max(1, Math.round(v)) })} />
            <NumberInput className={cn(control, 'px-1 text-center')} min={1} value={d.max} onChange={(v) => set(i, (x) => { x.max = Math.max(1, Math.round(v)) })} />
            <Button size="icon-sm" variant="ghost" className="hover:text-bad" aria-label="Remove" onClick={() => update((all) => { all.splice(i, 1) })}><Trash2 /></Button>
          </div>
        ))}
      </div></div>
      <p className="mt-2 text-[11px] text-white/35">Unit: how much one counts as ($100 of money, 1 item). {draft[0] && `Now: ${draft[0].label} gives ${draft[0].points} points per ${draft[0].type === 'money' ? '$' : ''}${fmt(draft[0].unit)}${draft[0].type === 'item' ? ' item' : ''}.`}</p>
      <Button size="sm" variant="secondary" className="mt-3" disabled={draft.length >= 30} onClick={() => update((all) => { all.push({ id: newId('give'), type: 'item', item: '', label: 'New gift', unit: 1, points: 10, max: 10 }) })}><Plus /> Add</Button>
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('treeDonations', draft)} />
    </div>
  )
}

// ---------- loot pools ----------

export function TreePools() {
  const { data } = useAdmin()
  const usedBy = (id: string) => [
    ...data.treeGoals.filter((g) => g.reward.type === 'pool' && g.reward.pool === id).map((g) => g.label),
    ...(data.treeSettings.top.type === 'pool' && data.treeSettings.top.pool === id ? ['the top bonus'] : []),
  ]
  return <LootPools section="treePools" usedBy={usedBy} what="tree loot pools" text="For tree rewards that are random. These belong to the tree; crackers and the calendar have their own." empty="No pools. Rewards can still be set prizes." />
}

// ---------- settings ----------

export function TreeSettingsTab() {
  const { data, save, reset, patch } = useAdmin()
  const [fresh, setFresh] = useState(false)
  const { draft, dirty, update, discard } = useDraft(data.treeSettings)
  const set = <K extends keyof TreeSettings>(k: K, v: TreeSettings[K]) => update((d) => { d[k] = v })
  return (
    <div>
      <Toolbar text="Changes apply to everyone as soon as you save."><DefaultsButton what="tree settings" onReset={() => reset('treeSettings')} /></Toolbar>
      <Group title="Tree">
        <Row title="Christmas tree" text="Turn the activity on or off. Off, it isn't shown at all"><Switch checked={draft.enabled} onCheckedChange={(v) => set('enabled', v)} /></Row>
        <Row title="Announce goals" text="Tell everyone when a goal is reached"><Switch checked={draft.announce} onCheckedChange={(v) => set('announce', v)} /></Row>
        <Row title="Daily limit" text="Most points one character can give a day (0 = no limit)"><Stepper value={draft.dailyCap} onChange={(v) => set('dailyCap', Math.max(0, Math.round(v)))} step={500} min={0} max={100000000} /></Row>
      </Group>
      <Group title="Baubles" text="Using one near the tree hangs it. Win them from crackers and the calendar by adding the item to their loot pools.">
        <Row title="Item" text="Empty = no baubles" wide><TextField value={draft.baubleItem} onChange={(v) => set('baubleItem', v.trim())} mono /></Row>
        <Row title="Points for hanging one" text="They don't count towards the daily limit"><Stepper value={draft.baublePoints} onChange={(v) => set('baublePoints', Math.max(0, Math.round(v)))} step={5} min={0} max={100000} /></Row>
      </Group>
      <Group title="Rewards" text="Collected at the tree, so nobody misses out by being offline.">
        <Row title="Minimum to collect" text="Points a character needs for the goals' rewards"><Stepper value={draft.minPoints} onChange={(v) => set('minPoints', Math.max(0, Math.round(v)))} step={50} min={0} max={100000000} /></Row>
        <Row title="Top givers" text="This many get the top bonus once the tree is finished (0 = none)"><Stepper value={draft.topCount} onChange={(v) => set('topCount', Math.round(v))} step={1} min={0} max={25} /></Row>
      </Group>
      <Group title="Tools" text="These act straight away, no saving needed.">
        <Row title="Give me baubles" text="Five, to try hanging them"><Button size="sm" variant="secondary" onClick={async () => { if (await act('admin:treeGive')) toast('Five baubles were added to your inventory.', 'success') }}><PackagePlus /> Give</Button></Row>
        <Row title="Start a new tree" text="Points, baubles and the leaderboard start again"><Button size="sm" variant="ghost" className="hover:text-bad" onClick={() => setFresh(true)}><RotateCcw /> Start again</Button></Row>
      </Group>
      <Confirm open={fresh} onOpenChange={setFresh} title="Start a new tree?" confirm="Start again"
        text="Points, baubles and the leaderboard start from nothing. Rewards from this tree that nobody collected can't be collected any more."
        onConfirm={async () => { const r = await act<TreeLiveData>('admin:treeNew'); if (r?.value) { patch({ tree: treeLive(r.value) }); toast('A fresh tree. Merry Christmas!', 'success') } }} />
      {draft.topCount > 0 && (
        <>
          <Toolbar text="The top bonus, on top of the goals' rewards." />
          <RewardFields reward={draft.top} pools={data.treePools} onChange={(fn) => update((d) => fn(d.top))} empty="No bonus yet." />
        </>
      )}
      <SaveBar dirty={dirty} onDiscard={discard} onSave={() => save('treeSettings', draft)} />
    </div>
  )
}

// ---------- debug ----------

export function TreeDebug() {
  const { data, patch } = useAdmin()
  const [points, setPoints] = useState(1000)
  const [stage, setStage] = useState(data.tree.stage)
  const run = async (name: string, args?: unknown) => { const r = await act<TreeLiveData>(name, args); if (r?.value) patch({ tree: treeLive(r.value) }) }
  return (
    <div>
      <Toolbar text="Changes the real tree, for everyone. Points added here count as yours, so you can collect the rewards." />
      <Group title="Points">
        <Row title="Add points" wide>
          <Stepper value={points} onChange={setPoints} step={500} min={1} max={10000000} />
          <Button size="sm" onClick={() => run('admin:treeAdd', { points })}><Plus /> Add</Button>
        </Row>
        <Row title="Jump to a goal" text="0 is the bare tree. Going back lowers the points to that goal's" wide>
          <Stepper value={stage} onChange={setStage} step={1} min={0} max={data.treeGoals.length} />
          <Button size="sm" variant="secondary" onClick={() => run('admin:treeStage', { stage })}>Set</Button>
        </Row>
      </Group>
    </div>
  )
}

