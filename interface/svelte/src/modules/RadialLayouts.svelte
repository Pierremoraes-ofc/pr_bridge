<script module lang="ts">
  let nextDialId = 0
</script>

<script lang="ts">
  import { cubicIn, cubicOut, quintOut } from 'svelte/easing'
  import BootstrapIcon from '../components/BootstrapIcon.svelte'
  import { iconName } from '../lib/forgebox'

  type Model = 'arc' | 'wheel' | 'orbit'
  type Item = { label: string; icon?: string; menu?: string }
  type Layer = { resource?: string; menuId?: string; items: Item[]; selectedIndex?: number }

  export let data: Layer & { depth?: number; parent?: Layer }
  export let visual: any = {}
  export let preview = false
  export let labels = { title: 'Menu rápido', previous: 'Página anterior', next: 'Próxima página', back: 'Voltar', close: 'Fechar' }
  export let choose = (_index: number) => {}
  export let back = () => {}
  export let close = () => {}

  const limit = 8
  const sheenId = 'forge-radial-sheen-' + (++nextDialId)
  let viewKey = ''
  let page = 0
  let hovered = 0
  let dial: HTMLDivElement

  function keyFor(layer: Layer, depth: number) {
    return JSON.stringify([depth, layer.resource, layer.menuId])
  }

  $: depth = data.depth ?? 0
  $: nextKey = keyFor(data, depth)
  $: if (nextKey !== viewKey) {
    const selected = (data.selectedIndex ?? 1) - 1
    viewKey = nextKey
    page = Math.floor(selected / limit)
    hovered = selected % limit
  }
  $: pages = Math.max(1, Math.ceil(data.items.length / limit))
  $: if (page >= pages) { page = pages - 1; hovered = 0 }
  $: visible = data.items.slice(page * limit, (page + 1) * limit)
  $: if (hovered >= visible.length) hovered = 0
  $: focused = visible[hovered]
  $: heading = visible.length ? sliceAngle(hovered, visible.length, arc).middle : -90
  $: model = (visual.model || 'wheel') as Model
  $: arc = model === 'arc'
  $: orbit = model === 'orbit'
  $: height = arc ? 280 : 500
  $: cy = arc ? 233 : 250
  $: layers = getLayers(data, orbit, depth, page)
  $: effects = visual.effects !== false

  function getLayers(view: typeof data, useOrbit: boolean, level: number, currentPage: number) {
    const current = { key: keyFor(view, level), layer: view, page: currentPage, parent: false }
    if (useOrbit || !view.parent) return [current]
    const selected = (view.parent.selectedIndex ?? 1) - 1
    return [
      { key: keyFor(view.parent, level - 1), layer: view.parent, page: Math.floor(selected / limit), parent: true },
      current,
    ]
  }

  function xy(angle: number, radius: number, centerY: number) {
    const radians = angle * Math.PI / 180
    return [250 + Math.cos(radians) * radius, centerY + Math.sin(radians) * radius]
  }

  function sector(start: number, end: number, inner: number, outer: number, centerY: number) {
    const a = xy(start, outer, centerY), b = xy(end, outer, centerY)
    const c = xy(end, inner, centerY), d = xy(start, inner, centerY)
    const largeArc = end - start > 180 ? 1 : 0
    return `M${a.join(' ')} A${outer} ${outer} 0 ${largeArc} 1 ${b.join(' ')} L${c.join(' ')} A${inner} ${inner} 0 ${largeArc} 0 ${d.join(' ')} Z`
  }

  function arcLine(start: number, end: number, radius: number, centerY: number) {
    const a = xy(start, radius, centerY), b = xy(end, radius, centerY)
    return `M${a.join(' ')} A ${radius} ${radius} 0 ${end - start > 180 ? 1 : 0} 1 ${b.join(' ')}`
  }

  function sliceAngle(index: number, count: number, useArc: boolean) {
    const sweep = (useArc ? 158 : 360) / count
    const start = (useArc ? 191 : -90 - sweep / 2) + index * sweep
    return { start, end: start + sweep, middle: start + sweep / 2 }
  }

  function labelSide(x: number, y: number, centerY: number) {
    if (x < 185) return 'left'
    if (x > 315) return 'right'
    return y < centerY ? 'top' : 'bottom'
  }

  function changePage(delta: number) {
    page = (page + delta + pages) % pages
    hovered = 0
  }

  function select(index: number) {
    if (dial?.inert) return
    hovered = index
    choose(page * limit + index)
  }

  function key(event: KeyboardEvent) {
    if (preview || dial?.inert || event.defaultPrevented || !visible.length) return
    const target = event.target
    if (event.key === 'Escape' || event.key === 'F1') close()
    else if (event.key === 'Backspace' && depth > 0) back()
    else if (event.key === 'ArrowRight' || event.key === 'ArrowDown') hovered = (hovered + 1) % visible.length
    else if (event.key === 'ArrowLeft' || event.key === 'ArrowUp') hovered = (hovered - 1 + visible.length) % visible.length
    else if (event.key === 'PageDown') changePage(1)
    else if (event.key === 'PageUp') changePage(-1)
    else if (event.key === 'Enter' && (!(target instanceof HTMLButtonElement) || target.classList.contains('choice'))) select(hovered)
    else return
    event.preventDefault()
  }

  function motionEnabled(enabled: boolean) {
    return enabled && !window.matchMedia('(prefers-reduced-motion: reduce)').matches
  }

  function deploy(_node: Element, options: { enabled: boolean; model: Model }) {
    return ({ direction }: { direction: 'in' | 'out' }) => {
      const entering = direction === 'in'
      return {
        duration: motionEnabled(options.enabled) ? (entering ? 360 : 255) : 0,
        easing: entering ? quintOut : cubicIn,
        css: (t: number, u: number) => options.model === 'arc'
          ? `opacity:${t};transform:translateY(${74 * u}px) scale(${1 - .12 * u})`
          : `opacity:${t}`,
      }
    }
  }

  type LayerMotion = { enabled: boolean; model: Model; child: boolean }

  function layerIn(_node: Element, options: LayerMotion) {
    const enabled = motionEnabled(options.enabled)
    return {
      duration: enabled ? 310 : 0,
      delay: enabled && options.model === 'orbit' && options.child ? 150 : 0,
      easing: cubicOut,
      css: (t: number, u: number) => {
        if (options.model === 'orbit') return `opacity:${t};transform:scale(${1 - .7 * u})`
        if (options.model === 'arc') return `opacity:${t};transform:translateY(${18 * u}px) scale(${1 - .43 * u})`
        return `opacity:${t}`
      },
    }
  }

  function layerOut(_node: Element, options: LayerMotion) {
    return {
      duration: motionEnabled(options.enabled) ? 210 : 0,
      easing: cubicIn,
      css: (t: number, u: number) => {
        if (options.model === 'orbit') return `opacity:${t};transform:scale(${1 - .8 * u})`
        if (options.model === 'arc') return `opacity:${t};transform:translateY(${28 * u}px) scale(${1 - .2 * u})`
        return `opacity:${t};transform:scale(${1 - .12 * u})`
      },
    }
  }

</script>

<svelte:window on:keydown={key} />
<section class="layouts" class:preview class:arc class:orbit class:wheel={model === 'wheel'} class:animate={effects}
  data-position={arc ? 'bottom' : visual.position || 'center'}
  style="--radial-size:{visual.size || 500}px;--preview-size:{(visual.size || 500) / 720 * 92}%"
  aria-label={labels.title}>
  <div class="dial" bind:this={dial} style="aspect-ratio:500/{height};--center-y:{cy / height * 100}%"
    style:--radial-sheen={'url(#' + sheenId + ')'}
    transition:deploy|global={{ enabled: effects, model }}
    on:outrostart={() => { if (effects) dial?.classList.add('closing') }}
    on:introstart={() => dial?.classList.remove('closing')}>
    {#if orbit}<div class="orbit-shade" aria-hidden="true"></div>{/if}
    <svg class="track-svg" viewBox="0 0 500 {height}" aria-hidden="true">
      <defs>
        <radialGradient id={sheenId} gradientUnits="userSpaceOnUse" cx="250" cy={cy} r="226">
          <stop offset="29%" stop-color="var(--fb-orange-subtle)" />
          <stop offset="80%" stop-color="var(--fb-orange-border)" />
          <stop offset="100%" stop-color="var(--fb-orange-strong)" />
        </radialGradient>
      </defs>
      {#if arc}
        <path class="track" d={arcLine(190, 350, 231, cy)} />
        <path class="scale" d={arcLine(190, 350, 235, cy)} />
      {:else if !orbit || visual.ring !== false}
        <circle class="track" cx="250" cy={cy} r="226" />
        <circle class="scale" cx="250" cy={cy} r="233" />
      {/if}
      {#if effects && !orbit && focused}
        <g class="track-cursor" style:transform={'rotate(' + heading + 'deg)'} style:transform-origin={'250px ' + cy + 'px'}>
          <path d={'M488 ' + (cy - 4) + ' L493 ' + cy + ' L488 ' + (cy + 4) + ' Z'} />
        </g>
      {/if}
    </svg>

    {#each layers as ring (ring.key)}
      {@const ringItems = ring.layer.items.slice(ring.page * limit, (ring.page + 1) * limit)}
      {@const active = ring.parent ? (ring.layer.selectedIndex ?? 0) - 1 - ring.page * limit : hovered}
      <div class="layer" class:parent={ring.parent} aria-hidden={ring.parent ? 'true' : undefined}>
        <div class="layer-content"
          in:layerIn={{ enabled: effects && (depth > 0 || orbit), model, child: depth > 0 }}
          out:layerOut={{ enabled: effects, model, child: depth > 0 }}>
          <svg class="layer-svg" viewBox="0 0 500 {height}" aria-hidden="true">
            {#each ringItems as _, index}
              {@const angle = sliceAngle(index, ringItems.length, arc)}
              {@const point = xy(angle.middle, 171, cy)}
              {#if orbit}
                <line class="spoke" class:hot={index === active} pathLength="1" x1="250" y1={cy} x2={point[0]} y2={point[1]} />
              {:else}
                <g class="segment" style:--order={index} style:transform-origin={'250px ' + cy + 'px'}>
                <path class="sector" class:hot={index === active} role="presentation"
                  d={sector(angle.start + 2, angle.end - 2, 127, 218, cy)}
                  on:mouseenter={() => { if (!ring.parent) hovered = index }}
                  on:click={() => { if (!ring.parent) select(index) }} />
                {#if effects && !ring.parent && index === active}
                  <path class="active-edge" pathLength="1" d={arcLine(angle.start + 3, angle.end - 3, arc ? 124 : 223, cy)} />
                {/if}
                </g>
              {/if}
            {/each}
          </svg>
          {#each ringItems as item, index}
            {@const angle = sliceAngle(index, ringItems.length, arc)}
            {@const point = xy(angle.middle, orbit ? 171 : 172, cy)}
            <button type="button" class="choice" class:hot={index === active} disabled={ring.parent}
              style="--x:{point[0] / 5}%;--y:{point[1] / height * 100}%;--launch-x:{(250 - point[0]) / 5}cqw;--launch-y:{(cy - point[1]) / 5}cqw;--order:{index}"
              aria-label={item.label} title={item.label}
              on:mouseenter={() => hovered = index} on:focus={() => hovered = index} on:click={() => select(index)}>
              <span class="choice-icon"><BootstrapIcon name={iconName(item.icon || 'circle')} /></span>
              {#if visual.labels !== false && !ring.parent}
                <span class="choice-label" data-side={orbit ? labelSide(point[0], point[1], cy) : undefined}>{item.label}</span>
              {/if}
              {#if item.menu && !ring.parent}<span class="choice-submenu" aria-hidden="true"></span>{/if}
            </button>
          {/each}
        </div>
      </div>
    {/each}

    {#if orbit && focused && effects}
      <svg class="orbit-feedback" viewBox="0 0 500 500" aria-hidden="true">
        <path class="active-edge" pathLength="1" d={arcLine(heading - 24, heading + 24, 69, cy)} />
      </svg>
    {/if}

    <div class="hub">
      {#key focused}
        <span class="hub-icon"><BootstrapIcon name={iconName(focused?.icon || 'grid')} /></span>
      {/key}
      <strong title={focused?.label}>{focused?.label || labels.title}</strong>
      <div class="controls">
        {#if pages > 1}
          <button type="button" aria-label={labels.previous} title={labels.previous} on:click={() => changePage(-1)}>‹</button>
          <small>{page + 1}/{pages}</small>
          <button type="button" aria-label={labels.next} title={labels.next} on:click={() => changePage(1)}>›</button>
        {/if}
      </div>
      {#if depth > 0 || !preview}
        <div class="controls">
          {#if depth > 0}<button type="button" aria-label={labels.back} title={labels.back} on:click={back}><BootstrapIcon name="arrow-left" /></button>{/if}
          {#if !preview}<button type="button" aria-label={labels.close} title={labels.close} on:click={close}><BootstrapIcon name="x-lg" /></button>{/if}
        </div>
      {/if}
    </div>
  </div>
</section>

<style>
  .layouts {
    position: fixed;
    inset: 0;
    display: grid;
    place-items: center;
    pointer-events: none;
    color: var(--fb-text);
    font-family: var(--fb-font-body);
  }
  .layouts[data-position="top"] { align-items: start; padding-top: 3vh; }
  .layouts[data-position="bottom"] { align-items: end; padding-bottom: 3vh; }
  .layouts[data-position="left"] { justify-items: start; padding-left: 4vw; }
  .layouts[data-position="right"] { justify-items: end; padding-right: 4vw; }
  .layouts.arc[data-position="bottom"] { padding-bottom: min(1.5vh, 16px); }
  .layouts.preview { position: absolute; padding: 0; }
  .layouts.preview.arc[data-position="bottom"] { padding-bottom: 5px; }
  .dial {
    position: relative;
    width: min(var(--radial-size), 76vw, 84vh);
    transform-origin: 50% var(--center-y);
    container-type: inline-size;
    isolation: isolate;
  }
  .arc .dial { width: min(var(--radial-size), 92vw, 128vh); }
  .preview .dial { width: min(var(--preview-size), 400px, 43vh); max-width: 86%; }
  .preview.arc .dial { max-width: 95%; }
  .orbit:not(.preview) .dial { width: min(var(--radial-size), 72vw, 82vh); }

  .layer, .layer-content, .layer-svg, .track-svg, .orbit-shade { position: absolute; inset: 0; }
  .layer-svg, .track-svg { width: 100%; height: 100%; overflow: visible; }
  .layer, .layer-content { transform-origin: 50% var(--center-y); }
  .animate .layer { transition: transform .23s cubic-bezier(.22,.75,.24,1), opacity .23s; }
  .layer.parent { transform: scale(.54); opacity: .84; }
  .track, .scale { fill: none; stroke: color-mix(in srgb, var(--fb-text) 19%, transparent); }
  .scale { stroke-dasharray: 1 9; stroke-width: 2; }
  .sector {
    fill: var(--fb-nui-surface);
    stroke: color-mix(in srgb, var(--fb-border) 75%, var(--fb-text) 25%);
    stroke-width: 1.35;
    stroke-linejoin: round;
    cursor: pointer;
    pointer-events: fill;
  }
  .parent .sector { pointer-events: none; }
  .sector.hot {
    fill: color-mix(in srgb, var(--fb-orange) 27%, var(--fb-nui-surface));
    stroke: var(--fb-orange);
    stroke-width: 2;
  }

  .choice, .controls button { color: inherit; }
  .orbit .choice, .controls button { pointer-events: auto; cursor: pointer; }
  .parent .choice { pointer-events: none; }
  .choice {
    position: absolute;
    left: var(--x);
    top: var(--y);
    translate: -50% -50%;
    display: grid;
    place-items: center;
    gap: 3px;
    width: 17%;
    min-height: 10%;
    padding: 2px;
    background: transparent;
    border: 1px solid transparent;
  }
  .arc .choice { width: 13%; }
  .choice-icon { display: grid; place-items: center; font-size: clamp(12px, 4.5cqw, 29px); }
  .choice-label {
    font-size: clamp(8px, 2.35cqw, 14px);
    font-weight: 600;
    white-space: nowrap;
    max-width: 100%;
    overflow: hidden;
    text-overflow: ellipsis;
    text-shadow: 0 1px 4px #000, 0 2px 6px #000;
  }
  .choice.hot { color: var(--fb-orange); }
  .choice-submenu {
    position: absolute;
    top: -1px;
    right: 13%;
    width: 4px;
    height: 4px;
    border: solid currentColor;
    border-width: 1px 1px 0 0;
    rotate: 45deg;
    opacity: .8;
  }
  .parent .choice-icon { font-size: clamp(15px, 5.9cqw, 38px); }

  .orbit-shade {
    inset: -8%;
    background: radial-gradient(ellipse, #02050aab 12%, #02050a70 40%, #02050a20 64%, transparent 74%);
    filter: blur(10px);
  }
  .spoke { stroke: var(--fb-orange); stroke-width: 1.25; opacity: 0; transition: opacity .16s; }
  .spoke.hot { opacity:.68; }
  .dial:global(.closing) .spoke { opacity:.3; }
  .track-cursor { fill:var(--fb-orange); opacity:.85; filter:drop-shadow(0 0 4px var(--fb-orange-glow)); }
  .orbit-feedback { position:absolute;inset:0;width:100%;height:100%;pointer-events:none;z-index:2; }
  .orbit .choice, .hub {
    background:
      radial-gradient(ellipse at 30% 0%, color-mix(in srgb, var(--fb-text) 17%, transparent), transparent 64%),
      linear-gradient(158deg, var(--fb-nui-surface), var(--fb-nui-field));
    border: 1px solid color-mix(in srgb, var(--fb-text) 21%, var(--fb-border));
    box-shadow: inset 0 1px 0 #ffffff24, inset 0 -3px 7px #0005, 0 5px 15px #0007;
  }
  .orbit .choice {
    width: 13%;
    aspect-ratio: 1;
    min-height: 0;
    padding: 0;
    border-radius: 50%;
  }
  .orbit .choice.hot {
    background:
      radial-gradient(ellipse at 30% 2%, color-mix(in srgb, var(--fb-orange) 52%, #fff2), transparent 65%),
      linear-gradient(160deg, var(--fb-orange-subtle), var(--fb-nui-field));
    border-color: var(--fb-orange);
    scale: 1.09;
  }
  .orbit .choice-submenu { top: 19%; right: 20%; }
  .orbit .choice-label { position: absolute; max-width: max(140%, 20cqw); pointer-events: none; }
  .orbit .choice-label[data-side="left"] { right: calc(100% + 6px); }
  .orbit .choice-label[data-side="right"] { left: calc(100% + 6px); }
  .orbit .choice-label[data-side="top"] { bottom: calc(100% + 6px); }
  .orbit .choice-label[data-side="bottom"] { top: calc(100% + 6px); }

  .hub {
    position: absolute;
    top: var(--center-y);
    left: 50%;
    translate: -50% -50%;
    width: 22%;
    aspect-ratio: 1;
    border-radius: 50%;
    display: grid;
    align-content: center;
    justify-items: center;
    gap: 3px;
    text-align: center;
  }
  .orbit .hub { width: 27%; }
  .arc .hub { width: 25%; aspect-ratio: 1.55; border-radius: 15px; }
  .hub > strong {
    font-size: clamp(9px, 2.45cqw, 15px);
    max-width: 88%;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }
  .hub-icon { color: var(--fb-orange); font-size: clamp(12px, 3.8cqw, 24px); }
  .controls { display: flex; align-items: center; gap: 3px; }
  .controls:empty { display: none; }
  .controls button {
    display: grid;
    place-items: center;
    min-width: clamp(16px, 4.7cqw, 29px);
    height: clamp(15px, 4.4cqw, 25px);
    padding: 0 3px;
    font-size: clamp(9px, 2.4cqw, 14px);
    background: var(--fb-nui-field);
    border: 1px solid var(--fb-border);
    border-radius: 5px;
  }
  .controls small { font-size: clamp(8px, 2cqw, 12px); }
  .controls button:hover, .controls button:focus-visible { border-color: var(--fb-orange); }
  .choice:focus-visible { outline: 1px solid var(--fb-orange); outline-offset: 2px; }

  .animate .choice { transition: scale .18s, color .18s, box-shadow .18s, border-color .18s; }
  .animate .sector { transition: fill .18s, stroke .18s; }
  .animate .choice.hot { filter: drop-shadow(0 0 6px var(--fb-orange-glow)); }
  .animate .sector.hot {
    fill: var(--radial-sheen);
    filter: drop-shadow(0 0 6px var(--fb-orange-glow));
  }
  .layer-content:global([inert]) .sector, .layer-content:global([inert]) .choice { pointer-events:none; }
  .wheel.animate .segment, .wheel.animate .choice {
    animation: wheel-show 250ms cubic-bezier(.16,.85,.32,1) both;
    animation-delay: calc(var(--order) * 21ms);
  }
  .wheel.animate .dial:global(.closing) .segment, .wheel.animate .dial:global(.closing) .choice {
    animation: wheel-show 190ms ease-in both reverse;
    animation-delay: calc(var(--order) * 5ms);
  }
  .arc.animate .segment {
    animation: fan-open 280ms cubic-bezier(.16,.85,.32,1) both;
    animation-delay: calc(var(--order) * 13ms);
  }
  @keyframes wheel-show {
    from { opacity:0; scale:.82; }
    to { opacity:1; scale:1; }
  }
  @keyframes fan-open {
    from { opacity:0; transform:translateY(25px) scale(.9); }
    to { opacity:1; transform:translateY(0) scale(1); }
  }
  .active-edge {
    fill: none;
    stroke: var(--fb-orange);
    stroke-linecap: round;
    stroke-width: 2.5;
    pointer-events: none;
    filter: drop-shadow(0 0 3px var(--fb-orange));
  }
  .animate .spoke, .animate .active-edge {
    stroke-dasharray: 1;
    animation: draw-edge .23s ease-out both;
  }
  .wheel .active-edge { stroke-dasharray: .38 .035 .585; }
  .animate.wheel .active-edge { animation-duration: .32s; }
  .animate .hub-icon { animation: icon-arrive .18s cubic-bezier(.2,.75,.25,1.35) both; }

  .animate.orbit .choice {
    animation: orbit-arrive .32s cubic-bezier(.16,.85,.32,1) both;
    animation-delay: calc(var(--order) * 18ms);
  }
  .animate.orbit .dial:global(.closing) .choice {
    animation: orbit-arrive .22s ease-in both reverse;
    animation-delay:0ms;
  }
  .animate.orbit .choice.hot::after {
    content: '';
    position: absolute;
    inset: -3px;
    border-radius: inherit;
    border: 1px solid var(--fb-orange);
    animation: orbit-pulse .35s ease-out both;
    pointer-events: none;
  }
  .animate.arc .choice-icon {
    animation: fan-arrive .23s cubic-bezier(.17,.75,.26,1) both;
    animation-delay: calc(var(--order) * 16ms);
  }
  @keyframes draw-edge {
    from { stroke-dashoffset: 1; opacity: .3; }
    to { stroke-dashoffset: 0; }
  }
  @keyframes icon-arrive {
    from { opacity: .35; transform: scale(.72); }
    to { opacity: 1; transform: scale(1); }
  }
  @keyframes orbit-arrive {
    from { opacity: 0; transform: translate(calc(var(--launch-x) * .9), calc(var(--launch-y) * .9)) scale(.56); }
    to { opacity: 1; transform: translate(0, 0) scale(1); }
  }
  @keyframes orbit-pulse {
    from { opacity: .8; scale: .9; }
    to { opacity: 0; scale: 1.24; }
  }
  @keyframes fan-arrive {
    from { opacity: 0; transform: translateY(8px) scale(.8); }
    to { opacity: 1; transform: translateY(0) scale(1); }
  }
  @media (prefers-reduced-motion: reduce) {
    .animate .layer, .animate .choice, .animate .sector, .spoke { transition: none; }
    .animate .spoke, .animate .active-edge, .animate .hub-icon, .animate.orbit .choice,
    .animate.orbit .choice.hot::after, .animate.arc .choice-icon { animation: none; }
    .wheel.animate .segment, .wheel.animate .choice, .arc.animate .segment,
    .wheel.animate .dial:global(.closing) .segment, .wheel.animate .dial:global(.closing) .choice,
    .animate.orbit .dial:global(.closing) .choice { animation:none; }
  }
</style>

