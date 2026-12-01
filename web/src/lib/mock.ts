// Browser-only stand-ins for the game, so the UI can be worked on with `npm run dev`.
import type { AdminData, Reward, SnowView } from './types'
import { WARDROBE } from './wardrobe'

const r = (type: Reward['type'], item: string, label: string, min: number, max: number, weight: number, prop: string, jackpot = false, to: Reward['to'] = 'winner'): Reward =>
  ({ type, item, label, min, max, weight, to, prop, jackpot })
const now = () => Math.floor(Date.now() / 1000)

const data: AdminData = {
  settings: {
    enabled: true, mode: 'tug', tugWeight: 60, pullMin: 3500, pullMax: 6000, cooldown: 5, crownMinutes: 30, crownItem: '', allowPlacing: true,
    maxPlaced: 8, maxPlacedTotal: 250, expireMinutes: 120, pickup: 'owner', reach: 1.7, announceJackpot: true,
  },
  crackers: [
    { id: 'red', label: 'Classic cracker', item: 'cracker_red', design: 'red', pool: 'classic', enabled: true },
    { id: 'green', label: 'Tartan cracker', item: 'cracker_green', design: 'green', pool: 'classic', enabled: true },
    { id: 'candy', label: 'Candy cane cracker', item: 'cracker_candy', design: 'candy', pool: 'party', enabled: false },
    { id: 'gold', label: 'Luxury cracker', item: 'cracker_gold', design: 'gold', pool: 'luxury', enabled: true },
  ],
  pools: [
    { id: 'classic', label: 'Classic', crownChance: 100, crownFor: 'winner', jokeChance: 100, confettiChance: 35, minDraws: 1, maxDraws: 1, rewards: [
      r('item', 'cracker_comb', 'Pocket comb', 1, 1, 20, 'comb'), r('item', 'cracker_top', 'Spinning top', 1, 1, 20, 'top'),
      r('item', 'cracker_dice', 'Pair of dice', 1, 1, 20, 'dice'), r('money', 'cash', 'A few dollars', 5, 50, 10, 'gift')] },
    { id: 'party', label: 'Party', crownChance: 100, crownFor: 'both', jokeChance: 100, confettiChance: 100, minDraws: 1, maxDraws: 1, rewards: [
      r('item', 'cracker_yoyo', 'Yo-yo', 1, 1, 30, 'yoyo'), r('nothing', '', 'Nothing at all', 1, 1, 15, '')] },
    { id: 'luxury', label: 'Luxury', crownChance: 100, crownFor: 'both', jokeChance: 60, confettiChance: 100, minDraws: 1, maxDraws: 2, rewards: [
      r('money', 'cash', 'Cash envelope', 250, 1000, 55, 'gift'), r('item', 'cracker_ring', 'Ruby ring', 1, 1, 10, 'ring', true), r('money', 'cash', 'Golden ticket', 10000, 10000, 2, 'gift', true)] },
  ],
  jokes: [
    { q: 'What do you get if you cross Santa with a duck?', a: 'A Christmas quacker.' },
    { q: 'Who hides in a bakery at Christmas?', a: 'A mince spy.' },
    { q: 'What do you call Santa when he stops moving?', a: 'Santa Pause.' },
  ],
  live: {
    placed: [{ id: 'c_1', label: 'Classic cracker', design: 'red', x: 120.1, y: -1030.2, z: 29.4, at: now() - 400, busy: true }, { id: 'c_2', label: 'Luxury cracker', design: 'gold', x: 121.1, y: -1030.2, z: 29.4, at: now() - 4000, busy: false }],
    active: [{ id: 1, a: 'Jamie', b: 'Alex', label: 'Classic cracker' }], held: 2,
    recent: [
      { at: now() - 30, winner: 'Sam', loser: 'Robin', cracker: 'Luxury cracker', design: 'gold', prizes: ['Ruby ring'], jackpot: true },
      { at: now() - 300, winner: 'Jamie', loser: 'Alex', cracker: 'Classic cracker', design: 'red', prizes: ['Pair of dice'], jackpot: false },
    ], stats: { total: 47, jackpots: 2 }, serverTime: now(),
  },
  debugAllowed: true,
  adventSettings: { enabled: true, item: 'advent_calendar', catchUp: 'always', catchUpDays: 3, lastDay: 31, hourOffset: 0, freeClaim: true, announceBonus: true },
  adventDoors: Array.from({ length: 25 }, (_, i) => (i === 0 || i >= 23
    ? { day: i + 1, type: 'prizes' as const, pool: '', draws: 1, note: i === 0 ? 'It begins!' : 'Merry Christmas!', prizes: [{ type: 'item' as const, item: 'cracker_red', label: 'Classic cracker', amount: 2 }, ...(i ? [{ type: 'money' as const, item: 'cash', label: 'Christmas money', amount: 5000 }] : [])] }
    : { day: i + 1, type: 'pool' as const, pool: (i + 1) % 6 ? 'small' : 'big', draws: 1, note: '', prizes: [] })),
  adventPools: [
    { id: 'small', label: 'Small surprises', rewards: [{ type: 'item', item: 'cracker_red', label: 'Classic cracker', min: 1, max: 2, weight: 30 }, { type: 'money', item: 'cash', label: 'Pocket money', min: 50, max: 200, weight: 30 }] },
    { id: 'big', label: 'Big surprises', rewards: [{ type: 'item', item: 'cracker_gold', label: 'Luxury cracker', min: 1, max: 2, weight: 40 }] },
  ],
  advent: { doors: [41, 38, 40, 36, 33, 35, 30, 12, ...Array(16).fill(0)], finished: 0, players: 46, today: 12, day: 8, left: 18730, open: 3, debugDay: null },
  debug: { on: true, outcome: 'random', npc: 'normal', jackpot: false, pay: false },
  treeSettings: { enabled: true, baubleItem: 'tree_bauble', baublePoints: 25, dailyCap: 5000, minPoints: 100, topCount: 3, announce: true,
    top: { type: 'prizes', pool: '', draws: 1, prizes: [{ type: 'money', item: 'cash', label: 'Top giver bonus', amount: 25000 }, { type: 'item', item: 'cracker_ring', label: 'Ruby ring', amount: 1 }] } },
  treeGoals: [
    { id: 'lights', label: 'The lights', points: 5000, part: 'lights', reward: { type: 'pool', pool: 'thanks', draws: 1, prizes: [] } },
    { id: 'tinsel', label: 'The tinsel', points: 15000, part: 'tinsel', reward: { type: 'pool', pool: 'thanks', draws: 1, prizes: [] } },
    { id: 'presents', label: 'The presents', points: 30000, part: 'presents', reward: { type: 'pool', pool: 'thanks', draws: 2, prizes: [] } },
    { id: 'star', label: 'The star', points: 50000, part: 'star', reward: { type: 'prizes', pool: '', draws: 1, prizes: [{ type: 'money', item: 'cash', label: 'Christmas spirit', amount: 2500 }, { type: 'item', item: 'cracker_gold', label: 'Luxury cracker', amount: 2 }] } },
  ],
  treeDonations: [
    { id: 'cash', type: 'money', item: 'cash', label: 'Cash', unit: 100, points: 10, max: 100 },
    { id: 'bank', type: 'money', item: 'bank', label: 'Bank transfer', unit: 100, points: 10, max: 250 },
    { id: 'red', type: 'item', item: 'cracker_red', label: 'Classic cracker', unit: 1, points: 40, max: 20 },
  ],
  treePools: [{ id: 'thanks', label: 'Thank you', rewards: [{ type: 'money', item: 'cash', label: 'Thank you money', min: 250, max: 1000, weight: 40 }, { type: 'item', item: 'tree_bauble', label: 'Tree bauble', min: 1, max: 3, weight: 30 }] }],
  tree: { round: 1, total: 18450, stage: 2, ended: false, givers: 37, baubles: 64, slots: 227,
    top: [{ name: 'Holly Berry', points: 4200 }, { name: 'Nick Frost', points: 3650 }, { name: 'Ivy Green', points: 2100 }, { name: 'Robin Wren', points: 1800 }],
    recent: [{ at: now() - 40, name: 'Holly Berry', what: 'Cash x1000', points: 100 }, { at: now() - 400, name: 'Ivy Green', what: 'Classic cracker x5', points: 200 }],
    tree: { x: 215.2, y: -870.4, z: 30.1, h: 160 }, board: false, serverTime: now() },
  snowSettings: { enabled: true, snowOnly: false, metres: 30, maxEach: 2, maxTotal: 40, meltHours: 24, dress: 'builders', rewards: 2, pool: 'snow' },
  snowPools: [{ id: 'snow', label: 'Snowman', rewards: [{ type: 'money', item: 'cash', label: 'Pocket money', min: 50, max: 250, weight: 40 }, { type: 'item', item: 'tree_bauble', label: 'Tree bauble', min: 1, max: 2, weight: 30 }] }],
  snowProps: [{ id: 'hat_crown', off: false, item: 'paper_crown' }, { id: 'hat_cone', off: true, item: '' }],
  snow: { men: [{ id: 's_1', name: 'Holly Berry', stage: 3, likes: 14, x: 210, y: -860, z: 30, at: now() - 4000, worn: 7 }, { id: 's_2', name: 'Nick Frost', stage: 1, likes: 0, x: 220, y: -860, z: 30, at: now() - 60, worn: 0 }], rolling: 1, serverTime: now() },
}

export const snowView = (): SnowView => ({ id: 's_1', worn: { hat: 'top', eyes: 'coal', nose: 'carrot' }, slots: WARDROBE.map((s) => ({ ...s, props: s.props.map((p) => ({ ...p, item: p.id === 'crown' ? 'paper_crown' : undefined })) })) })

export const treeView = {
  total: 18450, stage: 2, ended: false,
  goals: data.treeGoals.map((g) => ({ label: g.label, points: g.points })),
  donations: data.treeDonations.map((d) => ({ ...d, item: d.type === 'item' ? d.item : undefined })),
  mine: { today: 600, cap: 5000 },
}

export function mockCall(name: string, args?: any): unknown {
  switch (name) {
    case 'admin:getData': return structuredClone(data)
    case 'admin:live': return { ...structuredClone(data.live), serverTime: now() }
    case 'admin:adventLive': return structuredClone(data.advent)
    case 'admin:treeLive': return { ...structuredClone(data.tree), serverTime: now() }
    case 'admin:snowLive': return { ...structuredClone(data.snow), serverTime: now() }
    case 'admin:snowRemove': data.snow.men = data.snow.men.filter((m) => m.id !== args.id); return { ok: true, value: structuredClone(data.snow) }
    case 'admin:snowClear': data.snow.men = []; return { ok: true, value: structuredClone(data.snow) }
    case 'admin:adventDay': data.advent.debugDay = args?.day ?? null; return { ok: true, value: structuredClone(data.advent) }
    case 'admin:adventReset': return { ok: true, value: structuredClone(data.advent) }
    case 'admin:save': (data as any)[args.section] = args.value; return { ok: true, value: structuredClone(args.value) }
    case 'admin:reset': return { ok: true, value: structuredClone((data as any)[args.section]) }
    case 'admin:debugSet': data.debug = { ...data.debug, ...args }; return { ok: true, value: { ...data.debug } }
    case 'admin:removePlaced': data.live.placed = data.live.placed.filter((p) => p.id !== args.id); return { ok: true, value: structuredClone(data.live) }
  }
  return { ok: true }
}
