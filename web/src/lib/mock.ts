// Browser-only stand-ins for the game, so the UI can be worked on with `npm run dev`.
import type { AdminData, Reward } from './types'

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
  debug: { on: true, outcome: 'random', npc: 'normal', jackpot: false, pay: false },
}

export function mockCall(name: string, args?: any): unknown {
  switch (name) {
    case 'admin:getData': return structuredClone(data)
    case 'admin:live': return { ...structuredClone(data.live), serverTime: now() }
    case 'admin:save': (data as any)[args.section] = args.value; return { ok: true, value: structuredClone(args.value) }
    case 'admin:reset': return { ok: true, value: structuredClone((data as any)[args.section]) }
    case 'admin:debugSet': data.debug = { ...data.debug, ...args }; return { ok: true, value: { ...data.debug } }
    case 'admin:removePlaced': data.live.placed = data.live.placed.filter((p) => p.id !== args.id); return { ok: true, value: structuredClone(data.live) }
  }
  return { ok: true }
}

export function mockNui(_event: string, _data?: unknown): unknown {
  return { ok: true }
}
