export const DESIGNS = ['red', 'green', 'blue', 'candy', 'gold', 'cream'] as const
export type Design = (typeof DESIGNS)[number]
export const DESIGN_LABEL: Record<Design, string> = { red: 'Red stars', green: 'Tartan', blue: 'Snowflake', candy: 'Candy stripe', gold: 'Gold', cream: 'Holly' }
export const GIFTS = ['comb', 'top', 'dice', 'cards', 'yoyo', 'ring', 'whistle', 'gift'] as const
export const GIFT_LABEL: Record<string, string> = { comb: 'Comb', top: 'Spinning top', dice: 'Dice', cards: 'Cards', yoyo: 'Yo-yo', ring: 'Ring', whistle: 'Whistle', gift: 'Present' }

export interface Cracker { id: string; label: string; item: string; design: Design; pool: string; enabled: boolean }
export type RewardType = 'item' | 'money' | 'event' | 'nothing'
export interface Reward {
  type: RewardType; item: string; label: string; min: number; max: number; weight: number
  to: 'winner' | 'loser' | 'both'; prop: string; jackpot: boolean
}
export interface Pool {
  id: string; label: string; crownChance: number; crownFor: 'winner' | 'both'; jokeChance: number; confettiChance: number
  minDraws: number; maxDraws: number; rewards: Reward[]
}
export interface Joke { q: string; a: string }

export interface Settings {
  enabled: boolean; mode: 'tug' | 'luck'; tugWeight: number; pullMin: number; pullMax: number; cooldown: number
  crownMinutes: number; crownItem: string; allowPlacing: boolean; maxPlaced: number; maxPlacedTotal: number
  expireMinutes: number; pickup: 'owner' | 'anyone'; reach: number; announceJackpot: boolean
}

export interface PlacedCracker { id: string; label: string; design: Design; x: number; y: number; z: number; at: number; busy: boolean }
export interface Recent { at: number; winner: string; loser: string; cracker: string; design: Design; prizes: string[]; jackpot: boolean }
export interface LiveData {
  placed: PlacedCracker[]; active: { id: number; a: string; b: string; label: string }[]; held: number
  recent: Recent[]; stats: { total: number; jackpots: number }; serverTime: number
}
export interface DebugState { on: boolean; outcome: 'random' | 'win' | 'lose'; npc: 'easy' | 'normal' | 'hard'; jackpot: boolean; pay: boolean }

export interface AdminData { settings: Settings; crackers: Cracker[]; pools: Pool[]; jokes: Joke[]; live: LiveData; debug: DebugState; debugAllowed: boolean
  adventSettings: AdventSettings; adventDoors: AdventDoor[]; adventPools: AdventPool[]; advent: AdventLiveData }

// ---------- advent calendar ----------

export interface AdventSettings {
  enabled: boolean; item: string; catchUp: 'always' | 'days' | 'never'; catchUpDays: number; lastDay: number; hourOffset: number; freeClaim: boolean; announceBonus: boolean
}
export interface AdventPrize { type: RewardType; item: string; label: string; amount: number }
/** day 25 is the bonus for opening all of them */
export interface AdventDoor { day: number; type: 'prizes' | 'pool'; pool: string; draws: number; prizes: AdventPrize[]; note: string }
export interface PoolReward { type: RewardType; item: string; label: string; min: number; max: number; weight: number }
export interface AdventPool { id: string; label: string; rewards: PoolReward[] }
export interface AdventLiveData { doors: number[]; finished: number; players: number; today: number; day: number; left: number; open: number; debugDay?: number | null }
export interface AdventView { day: number; left: number; states: ('opened' | 'ready' | 'locked' | 'missed')[]; opened: number; bonus: boolean }
export interface AdventPrizeCard { day: number; prizes: { type: RewardType; item?: string; label: string; amount: number }[]; bonus?: AdventPrizeCard['prizes']; note?: string }

export interface TugState { names: { a: string; b: string }; me: 'a' | 'b'; mode: 'tug' | 'luck'; tension: number; pos: number }
export interface BarState { title: string; keys: [string, string][]; level: 'ok' | 'warn' | 'bad' }
export interface ResultPrize { type: RewardType; item?: string; label: string; amount: number; to: 'winner' | 'loser' | 'both'; prop: string; jackpot: boolean }
export interface ResultState {
  won: boolean; other: string; winner: string; prizes: ResultPrize[]; joke?: Joke; crown?: string; jackpot: boolean; item?: string; crownItem?: string; test?: boolean
}

/** Lua sends an empty table as {} - turn anything that isn't a list into one. */
export function list<T>(v: unknown): T[] {
  return Array.isArray(v) ? (v as T[]) : []
}
