<script lang="ts">
  import BootstrapIcon from './BootstrapIcon.svelte'

  export let value: string

  const presetGlyphs: Record<string, string> = {
    'fa-solid fa-eye': 'eye',
    'fa-solid fa-crosshairs': 'crosshair',
    'fa-solid fa-bullseye': 'bullseye',
    'fa-solid fa-location-crosshairs': 'crosshair2',
    'fa-solid fa-hand-pointer': 'hand-index',
    'fa-solid fa-circle-dot': 'record-circle',
  }

  $: glyph = presetGlyphs[value] || (value.startsWith('bi bi-') ? value.slice(6) : '')
</script>

{#if glyph}<BootstrapIcon name={glyph} />{:else}<i class={value} aria-hidden="true"></i>{/if}
