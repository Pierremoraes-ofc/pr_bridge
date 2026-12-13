<script lang="ts">
  import type { MetaItem } from '../lib/forgebox'
  import { metadataLayout } from '../lib/contextLayout'

  type Anchor = Parameters<typeof metadataLayout>[1]
  export let items: MetaItem[]
  export let image = ''
  export let theme = ''
  export let anchor: Anchor | undefined = undefined

  function dock(node: HTMLElement, options: Anchor | undefined) {
    if (options) return metadataLayout(node, options)
  }
</script>

    <div class="ctx__tooltip pr-interactive" class:is-preview={!anchor} style={theme} use:dock={anchor}>
      {#if image}<img class="ctx__meta-preview" src={image} alt="" />{/if}
      <ul class="ctx__meta">
        {#each items as m}
          <li class="ctx__meta-item">
            {#if m.image}<img class="ctx__meta-image" src={m.image} alt="" />{/if}
            <div class="ctx__meta-content"><span class="ctx__meta-label">{m.label}</span><span class="ctx__meta-value">{m.value}</span></div>
          </li>
        {/each}
      </ul>
    </div>

<style>
  .ctx__tooltip { position: absolute; z-index: 30; box-sizing: border-box; width: min(270px, calc(100vw - 24px)); height: auto; max-height: calc(100vh - 24px); padding: 10px; overflow-y: auto; overflow-x: hidden; overscroll-behavior: contain; pointer-events: auto; border-radius: var(--fb-radius-md); border: 1px solid var(--pr-metadata-border, var(--fb-orange-border)); background: var(--fb-nui-surface); box-shadow: 0 18px 48px rgba(0,0,0,.62); }
  .ctx__tooltip::-webkit-scrollbar { width: 6px; }
  .ctx__tooltip::-webkit-scrollbar-thumb { background: var(--fb-orange); border-radius: 6px; }
  .ctx__meta { margin: 0; padding: 0; list-style: none; display: grid; gap: 8px; }
  .ctx__meta-preview { display: block; width: 100%; max-height: 160px; margin-bottom: 9px; object-fit: contain; border-radius: var(--fb-radius-sm); border: 1px solid var(--fb-border); }
  .ctx__meta-item { display: flex; align-items: flex-start; gap: 8px; font-size: 11px; }
  .ctx__meta-image { width: 42px; height: 42px; flex: 0 0 42px; object-fit: cover; border-radius: var(--fb-radius-sm); border: 1px solid var(--fb-border); }
  .ctx__meta-content { min-width: 0; flex: 1; display: grid; gap: 2px; }
  .ctx__meta-label { color: var(--fb-text-muted); font-size: 10px; text-transform: uppercase; white-space: pre-wrap; overflow-wrap: anywhere; }
  .ctx__meta-value { color: var(--fb-text-grey); font-family: var(--fb-font-mono); white-space: pre-wrap; overflow-wrap: anywhere; }
  .ctx__tooltip.is-preview { position:relative;width:min(44%,270px);max-height:100%; }
</style>
