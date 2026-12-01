// Shared by every list of prizes in the panel.
import { call, nui } from '@/lib/nui'
import type { RewardType } from '@/lib/types'
import { toast } from '@/components/common'

export const TYPES: { value: RewardType; label: string }[] = [
  { value: 'item', label: 'Item' }, { value: 'money', label: 'Money' }, { value: 'event', label: 'Event' }, { value: 'nothing', label: 'Nothing' },
]

export const counted = (t: RewardType) => t === 'item' || t === 'money'
export const placeholder = (t: RewardType) => ({ item: 'item_name', money: 'account', event: 'event_name', nothing: '-' })[t]

export function changeType(p: { type: RewardType; item: string }, v: RewardType) {
  const was = p.type
  p.type = v
  if (v === 'money') p.item = 'cash'
  else if (v === 'nothing' || was === 'money') p.item = ''
}

export const unnamed = (list: { type: RewardType; item: string }[]) => list.filter((p) => p.type !== 'nothing' && !p.item).length
export const totalWeight = (list: { weight: number }[]) => list.reduce((n, r) => n + Math.max(0, r.weight), 0)
export function odds(weight: number, total: number) {
  const part = total ? Math.max(0, weight) / total : 0
  return `${(part * 100).toFixed(part > 0 && part < 0.1 ? 1 : 0)}%`
}

/** Runs an admin action. Shows what went wrong, and can close the panel when it worked. */
export async function act<T = unknown>(name: string, args?: unknown, close = false) {
  const res = await call<{ ok: boolean; error?: string; value?: T }>(name, args)
  if (!res?.ok) { toast(res?.error || 'That didn\'t work.', 'error'); return null }
  if (close) await nui('admin:close')
  return res
}
