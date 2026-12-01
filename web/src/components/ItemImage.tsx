import { useEffect, useState, useSyncExternalStore } from 'react'
import { cn } from '@/lib/utils'
import { candidates, imageSource, subscribeImages } from '@/lib/images'

/** An item's own inventory picture. Money tries its account, then the usual money items. A letter when there's none. */
export default function ItemImage({ item, type = 'item', label, className }: { item?: string; type?: string; label?: string; className?: string }) {
  const source = useSyncExternalStore(subscribeImages, imageSource)
  const urls = candidates(source, item, type)
  const key = urls.join('|')
  const [failed, setFailed] = useState(0)
  useEffect(() => setFailed(0), [key])
  const url = urls[failed]
  if (!url) {
    return (
      <span aria-hidden="true" className={cn('flex items-center justify-center rounded-[5px] bg-white/[0.05] text-[13px] font-black text-white/35 uppercase', className)}>
        {type === 'money' ? '$' : type === 'nothing' ? '' : (label || item || '?').slice(0, 1)}
      </span>
    )
  }
  return <img key={url} src={url} alt="" draggable={false} className={cn('object-contain', className)} onError={() => setFailed((n) => n + 1)} />
}
