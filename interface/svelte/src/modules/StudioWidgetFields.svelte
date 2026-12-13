
<script lang="ts">
  import BootstrapIcon from '../components/BootstrapIcon.svelte'
  import TargetIcon from '../components/TargetIcon.svelte'
  import { fieldChoices, fieldLabels, fieldUnit, iconIsValid, sections, styleGlyphs } from '../lib/studioFields'

  export let widget: string
  export let options: Record<string, any>
  export let catalog: any
  export let t: (key: string) => string
  export let change: (group: string, key: string, value: any) => void

  const iconFields = ['eyeIcon', 'markerIcon', 'markerTargetIcon']
  const sectionHints: Record<string, string> = {
    'target:options':'targetBackgroundHelp', 'target:behavior':'worldHelp',
    'interact:secondary':'secondaryHelp', 'interact:clean':'cleanHelp',
    'interact:perspective':'perspectiveHelp', 'interact:behavior':'worldHelp',
  }

  function updateNumber(key: string, input: HTMLInputElement) {
    if (!Number.isFinite(input.valueAsNumber)) return
    const pct = key.endsWith('Opacity') || key === 'backgroundFade'
    const value = input.valueAsNumber / (pct ? 100 : 1)
    const [min, max] = catalog.ranges[widget][key]
    const bounded = Math.max(min, Math.min(max, key === 'wallRayFlags' ? Math.round(value) : value))
    change(widget, key, bounded)
    input.value = String(Number((bounded * (pct ? 100 : 1)).toFixed(4)))
  }
</script>

{#each sections[widget] as [heading, keys]}
  <fieldset>
    <legend>{t(heading)}</legend>
    {#if sectionHints[widget + ':' + heading]}<p class="hint">{t(sectionHints[widget + ':' + heading])}</p>{/if}
    <div class="fields-grid">
      {#each keys as key}
        {@const value = options[key]}
        {@const label = t(fieldLabels[key] || key)}
        {@const items = catalog?.[fieldChoices[key]] || []}
        {#if iconFields.includes(key)}
          <div class="full">
            <span class="field-name">{label}</span>
            <div class="swatches" role="group" aria-label={label}>
              {#each items as icon}
                <button type="button" title={icon} aria-label={icon} aria-pressed={value === icon} on:click={() => change(widget,key,icon)}>
                  <TargetIcon value={icon} />
                </button>
              {/each}
            </div>
            <label>{t('customIcon')}
              <input type="text" maxlength="96" aria-invalid={!iconIsValid(value)} value={value} placeholder="bi bi-stars"
                on:input={e => change(widget,key,e.currentTarget.value)} />
              {#if !iconIsValid(value)}<small class="error">{t('invalid_target_icon')}</small>{/if}
            </label>
          </div>
        {:else if key === 'style'}
          <div class="full">
            <span class="field-name">{label}</span>
            <div class="swatches models" role="group" aria-label={label}>
              {#each items as style}
                <button type="button" aria-pressed={value === style} on:click={() => change(widget,key,style)}>
                  <BootstrapIcon name={styleGlyphs[style] || 'circle'} /><span>{t(style)}</span>
                </button>
              {/each}
            </div>
          </div>
        {:else if fieldChoices[key]}
          <label>{label}
            <select value={value} on:change={e => change(widget,key,e.currentTarget.value)}>
              {#each items as option}<option value={option}>{t(option)}</option>{/each}
            </select>
          </label>
        {:else if typeof value === 'boolean'}
          <label class="check"><input type="checkbox" checked={value} on:change={e => change(widget,key,e.currentTarget.checked)} /> {label}</label>
        {:else if typeof value === 'number'}
          {@const range = catalog?.ranges?.[widget]?.[key]}
          {@const factor = key.endsWith('Opacity') || key === 'backgroundFade' ? 100 : 1}
          <label>{label}
            <span class="number">
              <input type="number" step={factor === 100 || key === 'wallRayFlags' ? 1 : 'any'} value={Number((value * factor).toFixed(4))}
                min={range?.[0] * factor} max={range?.[1] * factor} on:change={e => updateNumber(key,e.currentTarget)} />
              {#if fieldUnit(key)}<span>{fieldUnit(key)}</span>{/if}
            </span>
          </label>
        {:else if typeof value === 'string'}
          <label>{label}
            <span class="color">
              <input type="color" value={value} on:input={e => change(widget,key,e.currentTarget.value)} />
              <span>{value}</span>
            </span>
          </label>
        {/if}
      {/each}
    </div>
  </fieldset>
{/each}
{#if widget === 'target'}<p class="hint icon-help">{t('iconHelp')}</p>{/if}

<style>
  fieldset{min-width:0;margin:0 0 17px;padding:12px;border:1px solid #353b48;border-radius:8px}
  legend{padding:0 5px;color:#f1f4fa;font-size:13px;font-weight:700}
  .fields-grid{display:grid;grid-template-columns:1fr 1fr;align-items:start;gap:11px}
  label,.field-name{display:block;font-size:12px;color:#d9e0ee}
  select,input:not([type=checkbox]){display:block;width:100%;min-width:0;box-sizing:border-box;margin-top:5px;border:1px solid #3a4150;background:#181d27;border-radius:6px;color:#fff;padding:6px;font:inherit}
  .check{display:flex;align-items:center;gap:7px;min-height:27px}.check input{accent-color:var(--editor-accent)}
  .full{grid-column:1/-1}
  .swatches{display:flex;flex-wrap:wrap;gap:5px;margin:6px 0 8px}
  .swatches button{display:inline-flex;justify-content:center;align-items:center;gap:5px;min-height:30px;min-width:32px;padding:5px 7px;background:#191e28;border:1px solid #383f4e;border-radius:6px;color:#e9eef6;cursor:pointer}
  .swatches button[aria-pressed=true]{border-color:var(--editor-accent);color:var(--editor-accent);background:var(--fb-orange-subtle)}
  .swatches button:hover{border-color:var(--editor-accent)}
  .models button{font:500 11px var(--fb-font-body)}
  .number,.color{display:flex;align-items:center;gap:6px}
  .number span,.color span{color:#aab2c2;margin-top:4px;font-size:11px;white-space:nowrap}
  .color input{width:34px!important;height:29px;padding:2px!important}
  .error{display:block;color:#ffacac;margin-top:5px}
  .hint{font-size:12px;line-height:1.45;color:#aab2c2;margin:0 0 13px}.icon-help{margin-top:5px}
</style>
