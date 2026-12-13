<script lang="ts">
  import { tick } from 'svelte'
  import { fetchNui } from '../nui/bridge'
  import BootstrapIcon from '../components/BootstrapIcon.svelte'

  export let data: any
  export let preview = false
  export let position = 'center'
  export let labels = {close:'Fechar', cancel:'Cancelar', confirm:'Confirmar'}

  let values: Record<number, any> = {}
  let openSelect: number | null = null
  let selectSearch: Record<number, string> = {}

  $: if (data?.rows) {
    const next: Record<number, any> = {}
    for (const row of data.rows) next[row.index] = values[row.index] ?? initialValue(row)
    values = next
  }

  const pad = (value: number) => String(value).padStart(2, '0')

  function dateInputValue(value: unknown): string {
    if (value === true) {
      const now = new Date()
      return `${now.getFullYear()}-${pad(now.getMonth() + 1)}-${pad(now.getDate())}`
    }
    if (typeof value === 'number' || (typeof value === 'string' && /^\d{11,}$/.test(value))) {
      const date = new Date(Number(value))
      if (!Number.isNaN(date.getTime())) return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
    }
    if (typeof value === 'string' && value) {
      const parsed = new Date(value)
      if (!Number.isNaN(parsed.getTime())) return `${parsed.getFullYear()}-${pad(parsed.getMonth() + 1)}-${pad(parsed.getDate())}`
    }
    return ''
  }

  function timeInputValue(value: unknown): string {
    if (typeof value === 'number' || (typeof value === 'string' && /^\d{11,}$/.test(value))) {
      const date = new Date(Number(value))
      if (!Number.isNaN(date.getTime())) return `${pad(date.getHours())}:${pad(date.getMinutes())}`
    }
    return typeof value === 'string' ? value : ''
  }

  function initialValue(row: any): unknown {
    if (row.type === 'checkbox') return row.checked ?? row.default ?? false
    if (row.type === 'multi-select') return Array.isArray(row.default) ? [...row.default] : []
    if (row.type === 'slider') return Number(row.default ?? row.min ?? 0)
    if (row.type === 'color') return row.default ?? '#ff7a1a'
    if (row.type === 'date') return dateInputValue(row.default)
    if (row.type === 'date-range') {
      const range = Array.isArray(row.default) ? row.default : []
      return [dateInputValue(range[0]), dateInputValue(range[1])]
    }
    if (row.type === 'time') return timeInputValue(row.default)
    return row.default ?? ''
  }

  const updateValue = (index: number, value: any) => (values = { ...values, [index]: value })
  const isEmpty = (value: unknown) => value === '' || value == null || (Array.isArray(value) && (value.length === 0 || value.some((item) => item === '' || item == null)))

  function formatDate(value: string, format?: string): string {
    if (!value) return ''
    const [year, month, day] = value.split('-')
    return (format || 'DD/MM/YYYY').replace(/YYYY/g, year).replace(/MM/g, month).replace(/DD/g, day)
  }

  const dateTimestamp = (value: string) => {
    const timestamp = new Date(`${value}T00:00:00`).getTime()
    return Number.isNaN(timestamp) ? null : timestamp
  }

  const timeTimestamp = (value: string) => {
    if (!value) return null
    const [hours, minutes] = value.split(':').map(Number)
    const date = new Date()
    date.setHours(hours, minutes, 0, 0)
    return date.getTime()
  }

  function normalizeColor(value: unknown): string {
    let hex = String(value ?? '').trim().replace(/^#/, '')
    if (/^[0-9a-f]{3}$/i.test(hex)) hex = hex.split('').map(c => c + c).join('')
    return /^[0-9a-f]{6}$/i.test(hex) ? '#' + hex.toLowerCase() : ''
  }

  function outputValue(row: any): unknown {
    const value = values[row.index]
    if (row.type === 'color') return normalizeColor(value)
    if (row.type === 'number' || row.type === 'slider') return value === '' ? null : Number(value)
    if (row.type === 'date') return row.returnString ? formatDate(String(value || ''), row.format) : dateTimestamp(String(value || ''))
    if (row.type === 'date-range') {
      const range = Array.isArray(value) ? value.map(String) : ['', '']
      return row.returnString ? range.map((date) => formatDate(date, row.format)) : range.map(dateTimestamp)
    }
    if (row.type === 'time') return timeTimestamp(String(value || ''))
    return value
  }

  function submit() {
    if (preview) return
    const ordered: unknown[] = []
    for (const row of data.rows || []) {
      if (row.required && isEmpty(values[row.index])) return
      ordered.push(outputValue(row))
    }
    fetchNui('input:submit', { values: ordered, __resource: data.__resource })
  }

  function close() {
    if (preview || data.options?.allowCancel === false) return
    fetchNui('input:close', { __resource: data.__resource })
  }

  function toggleMultiSelect(index: number, value: unknown, maxSelectedValues?: number) {
    const selected = Array.isArray(values[index]) ? [...values[index]] : []
    const currentIndex = selected.findIndex((item) => String(item) === String(value))
    if (currentIndex >= 0) selected.splice(currentIndex, 1)
    else if (!maxSelectedValues || selected.length < maxSelectedValues) selected.push(value)
    updateValue(index, selected)
  }

  const isMultiSelected = (index: number, value: unknown) => (Array.isArray(values[index]) ? values[index] : []).some((item: unknown) => String(item) === String(value))
  const safeColor = (value: unknown) => /^#[0-9a-f]{6}$/i.test(String(value || '')) ? String(value) : '#ff7a1a'
  const numberStep = (row: any) => row.step ?? (typeof row.precision === 'number' && row.precision >= 0 ? 10 ** -Math.floor(row.precision) : 'any')
  const optionValue = (option: any) => option && typeof option === 'object' ? option.value : option
  const optionText = (option: any) => String(option && typeof option === 'object' ? (option.label ?? option.value ?? '') : (option ?? ''))
  const optionLabel = (row: any, value: unknown) => optionText((row.options || []).find((entry: any) => String(optionValue(entry)) === String(value)))
  const normalizeSearch = (value: unknown) => String(value ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().trim()
  const filteredSelectOptions = (row: any, queryValue: unknown) => {
    const query = normalizeSearch(queryValue)
    return query ? (row.options || []).filter((option: any) => {
      const source = option && typeof option === 'object'
        ? [option.label, option.value, option.description, option.keywords].flat().join(' ')
        : option
      return normalizeSearch(source).includes(query)
    }) : row.options || []
  }

  async function toggleSelect(index: number) {
    if (openSelect === index) {
      openSelect = null
      return
    }
    openSelect = index
    selectSearch = { ...selectSearch, [index]: '' }
    await tick()
    document.querySelector<HTMLInputElement>('[data-select-search="' + index + '"]')?.focus()
  }
</script>

<div class="input-backdrop pr-interactive" class:is-preview={preview} data-position={position}>
  <form class={`input fb-panel ${data.options?.size ? `input--${data.options.size}` : ''}`} on:submit|preventDefault={submit}>
    <header class="input__header">
      <h2 class="input__heading">{data.heading || data.title}</h2>
      {#if data.options?.allowCancel !== false}
        <button type="button" class="input__close" aria-label={labels.close} on:click={close}><BootstrapIcon name="x-lg" /></button>
      {/if}
    </header>

    <div class="input__fields">
      {#each data.rows || [] as row}
        {#if row.section}<h3 class="input__section">{row.section}</h3>{/if}
        <div class="input__field">
          {#if row.label && row.type !== 'checkbox'}<label class="input__label">{row.label}{#if row.required}<span class="input__req">*</span>{/if}</label>{/if}
          {#if row.description}<p class="input__desc">{row.description}</p>{/if}

          {#if row.type === 'select'}
            <div class:is-open={openSelect === row.index} class="input__select">
              <button type="button" class="fb-input input__select-trigger" disabled={row.disabled} on:click={() => toggleSelect(row.index)}>
                <span class:is-placeholder={!optionLabel(row, values[row.index])}>{optionLabel(row, values[row.index]) || row.placeholder || 'Selecione...'}</span>
                <span class="input__select-actions"><BootstrapIcon name="chevron-down" /></span>
              </button>
              {#if openSelect === row.index}
                <div class="input__select-panel">
                  {#if row.searchable}
                    <div class="input__select-search"><BootstrapIcon name="search" /><input data-select-search={row.index} value={selectSearch[row.index] || ''} on:input|stopPropagation={(e) => (selectSearch = { ...selectSearch, [row.index]: (e.target as HTMLInputElement).value })} on:keydown|stopPropagation={() => undefined} type="text" placeholder={row.searchPlaceholder || 'Buscar...'} autocomplete="off" /></div>
                  {/if}
                  {#each filteredSelectOptions(row, selectSearch[row.index]) as opt}
                    <button type="button" class:is-selected={String(values[row.index]) === String(optionValue(opt))} class="input__select-option" on:click={() => { updateValue(row.index, optionValue(opt)); openSelect = null }}>
                      <span>{optionText(opt)}</span>{#if String(values[row.index]) === String(optionValue(opt))}<BootstrapIcon name="check-lg" />{/if}
                    </button>
                  {/each}
                  {#if filteredSelectOptions(row, selectSearch[row.index]).length === 0}<div class="input__select-empty"><BootstrapIcon name="search" /><span>Nenhuma opcao encontrada.</span></div>{/if}
                </div>
              {/if}
            </div>
          {:else if row.type === 'multi-select' && row.tags}
            <div class:is-open={openSelect === row.index} class="input__select">
              <div class="fb-input input__tags">
                {#each (Array.isArray(values[row.index]) ? values[row.index] : []) as selected}
                  <button type="button" class="input__tag" disabled={row.disabled} aria-label={'Remover ' + (optionLabel(row, selected) || String(selected))} on:click={() => toggleMultiSelect(row.index, selected, row.maxSelectedValues)}>
                    <span>{optionLabel(row, selected) || String(selected)}</span><BootstrapIcon name="x" />
                  </button>
                {/each}
                <button type="button" class="input__tags-toggle" disabled={row.disabled} aria-label={row.label || 'Selecionar opções'} aria-expanded={openSelect === row.index} on:click={() => toggleSelect(row.index)}>
                  {#if !values[row.index]?.length}<span>{row.placeholder || 'Selecione...'}</span>{/if}<BootstrapIcon name="chevron-down" />
                </button>
              </div>
              {#if openSelect === row.index}
                <div class="input__select-panel">
                  {#if row.searchable}
                    <div class="input__select-search"><BootstrapIcon name="search" /><input data-select-search={row.index} value={selectSearch[row.index] || ''} on:input|stopPropagation={(e) => (selectSearch = { ...selectSearch, [row.index]: (e.target as HTMLInputElement).value })} on:keydown|stopPropagation={() => undefined} type="text" placeholder={row.searchPlaceholder || 'Buscar...'} autocomplete="off" /></div>
                  {/if}
                  {#each filteredSelectOptions(row, selectSearch[row.index]) as opt}
                    <button type="button" class:is-selected={isMultiSelected(row.index, optionValue(opt))} class="input__multi-option" aria-pressed={isMultiSelected(row.index, optionValue(opt))} disabled={row.disabled} on:click={() => toggleMultiSelect(row.index, optionValue(opt), row.maxSelectedValues)}>
                      <span class="input__multi-check">{#if isMultiSelected(row.index, optionValue(opt))}<BootstrapIcon name="check-lg" />{/if}</span><span>{optionText(opt)}</span>
                    </button>
                  {/each}
                  {#if filteredSelectOptions(row, selectSearch[row.index]).length === 0}<div class="input__select-empty">Nenhuma opção encontrada.</div>{/if}
                </div>
              {/if}
            </div>
          {:else if row.type === 'multi-select'}
            <div class:is-disabled={row.disabled} class="input__multi">
              {#if row.searchable}
                <div class="input__select-search"><BootstrapIcon name="search" /><input value={selectSearch[row.index] || ''} on:input|stopPropagation={(e) => (selectSearch = { ...selectSearch, [row.index]: (e.target as HTMLInputElement).value })} on:keydown|stopPropagation={() => undefined} type="text" placeholder={row.searchPlaceholder || 'Buscar...'} autocomplete="off" /></div>
              {/if}
              {#each filteredSelectOptions(row, selectSearch[row.index]) as opt}
                <button type="button" class:is-selected={isMultiSelected(row.index, optionValue(opt))} class="input__multi-option" disabled={row.disabled} on:click={() => toggleMultiSelect(row.index, optionValue(opt), row.maxSelectedValues)}>
                  <span class="input__multi-check">{#if isMultiSelected(row.index, optionValue(opt))}<BootstrapIcon name="check-lg" />{/if}</span><span>{optionText(opt)}</span>
                </button>
              {/each}
              {#if filteredSelectOptions(row, selectSearch[row.index]).length === 0}<div class="input__select-empty"><BootstrapIcon name="search" /><span>Nenhuma opcao encontrada.</span></div>{/if}
            </div>
          {:else if row.type === 'checkbox'}
            <label class="input__check"><input checked={values[row.index]} type="checkbox" disabled={row.disabled} on:change={(e) => updateValue(row.index, (e.target as HTMLInputElement).checked)} /><span class:is-on={values[row.index]} class="input__check-box"><BootstrapIcon name="check-lg" /></span><span>{row.placeholder || row.label}</span></label>
          {:else if row.type === 'textarea'}
            <textarea value={values[row.index]} on:input={(e) => updateValue(row.index, (e.target as HTMLTextAreaElement).value)} class="fb-input fb-input--area" placeholder={row.placeholder} disabled={row.disabled} minlength={row.minLength ?? (typeof row.min === 'number' ? row.min : undefined)} maxlength={row.maxLength ?? (typeof row.max === 'number' ? row.max : undefined)} rows="3" />
          {:else if row.type === 'slider'}
            <div class="input__slider"><input value={values[row.index]} on:input={(e) => updateValue(row.index, Number((e.target as HTMLInputElement).value))} type="range" disabled={row.disabled} min={row.min ?? 0} max={row.max ?? 100} step={numberStep(row)} /><output>{values[row.index]}</output></div>
          {:else if row.type === 'color'}
            <div class="input__color"><input type="color" value={safeColor(values[row.index])} disabled={row.disabled} on:change={(e) => updateValue(row.index, (e.target as HTMLInputElement).value)} on:input={(e) => updateValue(row.index, (e.target as HTMLInputElement).value)} /><input value={values[row.index]} on:input={(e) => updateValue(row.index, (e.target as HTMLInputElement).value)} class="fb-input" type="text" required={row.required} pattern={'[ ]*#?([0-9a-fA-F]{3}|[0-9a-fA-F]{6})[ ]*'} title="Use uma cor hexadecimal, por exemplo #ff7a1a." disabled={row.disabled} /></div>
          {:else if row.type === 'date-range'}
            <div class="input__date-range"><input class="fb-input" type="date" value={values[row.index]?.[0]} disabled={row.disabled} min={row.min} max={row.max} on:input={(e) => updateValue(row.index, [(e.target as HTMLInputElement).value, values[row.index]?.[1] || ''])} /><input class="fb-input" type="date" value={values[row.index]?.[1]} disabled={row.disabled} min={row.min} max={row.max} on:input={(e) => updateValue(row.index, [values[row.index]?.[0] || '', (e.target as HTMLInputElement).value])} /></div>
          {:else}
            <input value={values[row.index]} on:input={(e) => updateValue(row.index, (e.target as HTMLInputElement).value)} class="fb-input" type={row.password ? 'password' : row.type === 'number' ? 'number' : row.type === 'date' ? 'date' : row.type === 'time' ? 'time' : 'text'} placeholder={row.placeholder} disabled={row.disabled} min={row.min} max={row.max} step={row.type === 'number' ? numberStep(row) : undefined} minlength={row.minLength} maxlength={row.maxLength} />
          {/if}
        </div>
      {/each}
    </div>

    <div class="input__actions">
      {#if data.options?.allowCancel !== false}<button type="button" class="fb-btn fb-btn-secondary" on:click={close}>{labels.cancel}</button>{/if}
      <button type="submit" class="fb-btn fb-btn-primary">{labels.confirm}</button>
    </div>
  </form>
</div>

<style>
 .input__section { margin:14px 0 0; padding:12px 0 8px; border-bottom:1px solid #ffffff25; color:var(--fb-orange); font-size:15px; }
  .input__tags { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; min-height: 40px; }
  .input__tag { display: inline-flex; align-items: center; gap: 5px; max-width: 100%; border: 1px solid var(--fb-border-hover); border-radius: 5px; padding: 3px 7px; background: var(--fb-orange-subtle); color: var(--fb-text); cursor: pointer; }
  .input__tag span { overflow-wrap: anywhere; }
  .input__tags-toggle { flex: 1; display: flex; justify-content: space-between; align-items: center; gap: 8px; min-width: 25px; border: 0; background: transparent; color: var(--fb-text-muted); cursor: pointer; }

  .input-backdrop { position: absolute; inset: 0; display: flex; align-items: center; justify-content: center; padding: 18px; background: transparent; animation: fb-fade-in .2s ease; }
  .input-backdrop.is-preview[data-position='left'] { justify-content:flex-start; }
  .input-backdrop.is-preview[data-position='right'] { justify-content:flex-end; }
  .input .fb-input { background:var(--pr-input-field, var(--fb-nui-field)); }
  .input { color:var(--fb-text); width: min(460px,92vw); max-height: min(80vh,720px); display: flex; flex-direction: column; background: var(--fb-nui-surface); animation: fb-pop-in .24s cubic-bezier(.1,.8,.25,1); }
  .input--xs { width: min(340px,92vw); } .input--sm { width: min(400px,92vw); } .input--md { width: min(520px,92vw); } .input--lg { width: min(640px,92vw); } .input--xl { width: min(760px,92vw); }
  .input__header { display: flex; align-items: center; justify-content: space-between; gap: 12px; padding: 16px 18px 12px; border-bottom: 1px solid var(--fb-border); }
  .input__heading { font-family: var(--fb-font-heading); font-size: 16px; font-weight: 600; }
  .input__close { width: 30px; height: 30px; border: 1px solid var(--fb-border); border-radius: var(--fb-radius-md); background: transparent; color: var(--fb-text-muted); cursor: pointer; }
  .input__fields { overflow-y: auto; padding: 16px 18px; display: flex; flex-direction: column; gap: 14px; }
  .input__fields input, .input__fields textarea { user-select: text; -webkit-user-select: text; }
  .input__label { display: block; font-size: 13px; font-weight: 500; color: var(--fb-text-grey); margin-bottom: 6px; }
  .input__req { color: var(--fb-error); }
  .input__desc { font-size: 12px; color: var(--fb-text-muted); margin-bottom: 6px; white-space: pre-wrap; }
  .input__actions { display: flex; justify-content: flex-end; gap: 10px; padding: 14px 18px 18px; border-top: 1px solid var(--fb-border); }
  .input__check { display: flex; align-items: center; gap: 10px; min-height: 38px; padding: 8px 10px; border-radius: 7px; border: 1px solid var(--fb-border); background: var(--fb-nui-field); font-size: 13px; cursor: pointer; }
  .input__check input { display: none; }
  .input__check-box, .input__multi-check { width: 20px; height: 20px; display: grid; place-items: center; border: 1px solid var(--fb-border); border-radius: var(--fb-radius-sm); color: transparent; }
  .input__check-box.is-on, .input__multi-option.is-selected .input__multi-check { background: var(--fb-orange); border-color: var(--fb-orange); color: var(--fb-text); }
  .input__multi { display: grid; gap: 6px; padding: 6px; border: 1px solid var(--fb-border); border-radius: 7px; background: var(--fb-nui-field); }
  .input__multi-option, .input__select-option { min-height: 34px; display: flex; align-items: center; gap: 9px; padding: 7px 9px; border: 1px solid transparent; border-radius: 5px; background: transparent; color: var(--fb-text-grey); text-align: left; cursor: pointer; }
  .input__multi-option:hover, .input__multi-option.is-selected, .input__select-option:hover, .input__select-option.is-selected { border-color: var(--fb-orange-glow-light); background: var(--fb-orange-subtle); color: var(--fb-text); }
  .input__slider, .input__color, .input__date-range { display: grid; align-items: center; gap: 10px; }
  .input__slider { grid-template-columns: minmax(0,1fr) 54px; } .input__color { grid-template-columns: 44px minmax(0,1fr); } .input__date-range { grid-template-columns: repeat(2,minmax(0,1fr)); }
  .input__slider input { accent-color: var(--fb-orange); }
  .input__slider output { text-align: center; color: var(--fb-orange); font-family: var(--fb-font-mono); font-size: 12px; }
  .input__color input[type='color'] { width: 44px; height: 38px; padding: 3px; border-radius: 7px; border: 1px solid var(--fb-border); background: var(--fb-nui-field); }
  .input__select { position: relative; }
  .input__select-trigger { display: flex; align-items: center; justify-content: space-between; gap: 10px; text-align: left; cursor: pointer; }
  .input__select.is-open .input__select-trigger { border-color: var(--fb-orange); box-shadow: 0 0 10px var(--fb-orange-glow-light); }
  .input__select-trigger .is-placeholder { color: var(--fb-text-muted); }
  .input__select-panel { margin-top: 5px; max-height: 220px; overflow-y: auto; padding: 5px; border: 1px solid var(--fb-border-hover); border-radius: 7px; background: var(--fb-nui-surface); box-shadow: 0 12px 30px rgba(0,0,0,.48); }
  .input__select-search { display: grid; grid-template-columns: 16px minmax(0,1fr); align-items: center; gap: 7px; margin-bottom: 5px; padding: 7px 9px; border: 1px solid var(--fb-border); border-radius: 6px; color: var(--fb-text-grey); }
  .input__select-search input { min-width: 0; border: 0; outline: 0; background: transparent; color: var(--fb-text); }
  .input__select-empty { min-height: 40px; display: flex; align-items: center; justify-content: center; gap: 8px; color: var(--fb-text-muted); font-size: 12px; }
</style>
