<script lang="ts">
  import BootstrapIcon from '../components/BootstrapIcon.svelte'
  import NotifyStack from './NotifyStack.svelte'
  import ProgressBar from './ProgressBar.svelte'
  import RadialLayouts from './RadialLayouts.svelte'
  import { fetchNui } from '../nui/bridge'
  import { applyVisualConfig, componentTheme, type VisualConfig } from '../lib/theme'
  import { iconIsValid, tabs, sections, layoutTab, layoutOptions, positionLabel } from '../lib/studioFields'
  import { studioLanguage, studioTranslator } from '../lib/studioLocale'
  import StudioWidgetFields from './StudioWidgetFields.svelte'
  import TargetEye from './TargetEye.svelte'
  import WorldInteract from './WorldInteract.svelte'
  import BubbleNotify from './BubbleNotify.svelte'
  import TextUI from './TextUI.svelte'
  import InputDialog from './InputDialog.svelte'
  import AlertDialog from './AlertDialog.svelte'
  import MetadataPanel from './MetadataPanel.svelte'
  import SkillCheck from './SkillCheck.svelte'

  export let data: any
  export let close = () => {}
  $: language = studioLanguage(data.locale)
  $: t = studioTranslator(data.locale)
  const nativeNames: Record<string, string> = { input:'Input Dialog', alert:'Alert Dialog', metadata:'Metadata', textui:'Text UI', skill:'Skill Check' }
  const separatePalettes = ['notify','progress','context','menu','radial', ...Object.keys(nativeNames)]
  const extraColors: Record<string, [string, string, string][]> = {
    input: [['fieldColor','field background','surface']],
    textui: [['keyBackground','key background','primary'],['keyText','key text','text'],['iconColor','icon color','primary']],
    skill: [['needleColor','needle color','text']],
  }
  const paletteFields = ['primary','primaryHover','surface','text','textMuted','border','success','error','warning','info']
  const copy = (value: any) => JSON.parse(JSON.stringify(value))
  const defaults = data.defaults
  let draft = copy(data.config)
  let revision = data.revision
  let tab = 'general'
  let busy = false
  let message = ''
  let demo = 0
  let tone = 'success'
  let demoProgress = 'bar'
  let focused = 0
  let aiming = true
  let distance = 4
  let yaw = 0

  function previewTheme(node: HTMLElement, config: VisualConfig) {
    const update = (value: VisualConfig) => applyVisualConfig(value, node)
    update(config)
    return { update }
  }

  $: aimMarker = distance <= draft.target.markerDistance
  $: targetPreview = {
    visible: true,
    groups: aiming ? [{ options: [
      { label: t('interactAction'), icon: 'fa-solid fa-hand-pointer' },
      { label: t('inspect'), icon: 'fa-solid fa-circle-dot' },
    ] }] : [],
    markers: aimMarker ? [
      { id: 'idle', x: .23, y: .62 },
      { id: 'focused', x: draft.target.x / 100, y: Math.min(.86, draft.target.y / 100 + .17), targeted: aiming },
    ] : [],
  }
  $: interactPreview = {
    entries: draft.interact.showUI === false ? [] : [
      { id: 'pin', x: .17, y: .65 },
      { id: 'options', x: .33, y: .47, active: true, selected: (focused % 2) + 1, options: [
        { label: t('interactAction'), icon: 'hand-index' }, { label: t('inspect'), icon: 'search' },
      ] },
    ],
    key: 'E',
    tiltY: Math.max(-1,Math.min(1,yaw / 45 * draft.interact.perspectiveSensitivity)) * draft.interact.perspectiveMaxAngle,
  }

  function replay() {
    if (tab === 'interact') { focused = (focused + 1) % 2; yaw = yaw <= 0 ? 32 : -32 }
    else focused = 0
    demo++
  }

  $: examples = [
    { label: t('inventory'), icon: 'backpack' }, { label: t('garage'), icon: 'car-front' },
    { label: t('emotes'), icon: 'emoji-smile' }, { label: t('radio'), icon: 'broadcast' },
    { label: t('services'), icon: 'briefcase' }, { label: t('settings'), icon: 'gear' },
  ]
  $: radialExamples = {
    root: examples.map((item, index) => index === 2 ? { ...item, menu: 'emotes' } : item),
    emotes: [
      { label: t('greetings'), icon: 'hand-index', menu: 'greetings' },
      { label: t('dance'), icon: 'music-note' }, { label: t('sit'), icon: 'person' },
    ],
    greetings: [
      { label: t('wave'), icon: 'hand-index' }, { label: t('clap'), icon: 'stars' },
    ],
  }
  type PreviewMenu = 'root' | 'emotes' | 'greetings'
  let radialPath: { menuId: PreviewMenu; selectedIndex?: number }[] = [{ menuId: 'root' }]

  $: previewDepth = radialPath.length - 1
  $: previewCurrent = radialPath[previewDepth]
  $: previewParent = radialPath[previewDepth - 1]
  $: radialPreview = {
    menuId: previewCurrent.menuId,
    items: radialExamples[previewCurrent.menuId],
    depth: previewDepth,
    parent: previewParent && { ...previewParent, items: radialExamples[previewParent.menuId] },
  }

  function previewSelect(index: number) {
    const item = radialExamples[previewCurrent.menuId][index]
    if (item && 'menu' in item && item.menu) {
      radialPath = [
        ...radialPath.slice(0, -1),
        { ...previewCurrent, selectedIndex: index + 1 },
        { menuId: item.menu as PreviewMenu },
      ]
    }
  }

  function previewBack() {
    if (previewDepth > 0) radialPath = radialPath.slice(0, -1)
  }

  $: section = draft.components?.[tab] || {}
  $: independent = Object.keys(section).length > 0
  $: palette = { ...draft.palette, ...section }
  $: progressPosition = draft.layout.progressBar
  $: colorFields = tab === 'general' ? paletteFields : nativeWidget && ['metadata','textui','skill'].includes(tab)
    ? ['primary','surface','text','textMuted','border'] : ['primary','primaryHover','surface','text','textMuted','border']
  $: layoutName = layoutTab[tab]
  $: widget = Boolean(sections[tab])
  $: nativeWidget = Boolean(nativeNames[tab])
  $: invalidIcon = ['eyeIcon','markerIcon','markerTargetIcon'].some(key => !iconIsValid(draft.target[key]))

  function change(group: string, key: string, value: any) {
    if (group === 'radial' && key === 'model') radialPath = [{ menuId: 'root' }]
    const next = { ...draft[group], [key]: value }
    if (group === 'interact' && (key === 'secondaryColor' || key === 'secondaryOpacity')) {
      const suffix = key === 'secondaryColor' ? 'SecondaryColor' : 'SecondaryOpacity'
      for (const part of ['key','selected','unselected']) {
        if (next[part + suffix] === draft[group][key]) next[part + suffix] = value
      }
    }
    draft = { ...draft, [group]: next }
  }

  function setColor(key: string, value: string | number) {
    if (tab === 'general') return change('palette', key, value)
    change('components', tab, { ...section, [key]: value })
  }

  function toggleColors(checked: boolean) {
    if (checked) {
      const initial = { primary: draft.palette.primary }
      if (tab === 'skill') Object.assign(initial, { surface: draft.palette.surface, surfaceOpacity: draft.palette.surfaceOpacity, border: draft.palette.border })
      change('components', tab, initial)
    }
    else {
      delete draft.components[tab]
      draft = draft
    }
  }

  function reset() {
    draft = copy(defaults)
    radialPath = [{ menuId: 'root' }]
    message = t('defaultsLoaded')
    demo++
  }

  async function save() {
    if (busy) return
    if (invalidIcon) { tab = 'target'; message = t('invalid_target_icon'); return }
    busy = true
    message = ''
    try {
      const result = await fetchNui<any>('studio:save', {config:draft, revision})
      if (!result?.ok) {
        const errors = ['stale_config','no_permission','invalid_logo_url','timeout','save_failed','rate_limited','invalid_target_icon']
        message = t(errors.includes(result?.error) ? result.error : 'saveError')
        return
      }
      draft = copy(result.config)
      revision = result.revision
      message = t('published')
    } catch {
      message = t('communicationError')
    } finally { busy = false }
  }

</script>

<div class="overlay">
  <section class="studio pr-interactive" lang={language} dir={language === 'ar' || language === 'he' ? 'rtl' : 'ltr'} aria-label={t('studio')}>
    <header class="heading">
      <div class="mark"><BootstrapIcon name="palette" /></div>
      <h1>{t('studio')}</h1>
      <button type="button" class="quiet" disabled={busy} on:click={close}>{t('close')} <kbd>Esc</kbd></button>
    </header>

    <nav aria-label={t('components')}>
      {#each tabs as id}
        <button type="button" class:active={tab===id} aria-pressed={tab===id} on:click={() => { tab=id; focused=0; yaw=0; demo++ }}>{nativeNames[id] || t(id)}{#if id === 'skill' && t(id).toLowerCase() !== nativeNames[id].toLowerCase()} <span class="api-label">/ {t(id)}</span>{/if}</button>
      {/each}
    </nav>

    <div class="desk">
      <div class="fields">
        {#if widget}
          {#key tab}
            <StudioWidgetFields widget={tab} options={draft[tab]} catalog={data.catalog} {t} {change} />
          {/key}
        {:else}
          {#if tab==='general'}
            <label>{t('logoUrl')}<input type="url" value={draft.branding.logoUrl} placeholder="https://" on:change={e=>change('branding','logoUrl',e.currentTarget.value)} /></label>
          {:else if separatePalettes.includes(tab)}
            <label class="check"><input type="checkbox" checked={independent} on:change={e=>toggleColors(e.currentTarget.checked)} /> {t('independent')}</label>
          {/if}
          {#if tab === 'general' || (separatePalettes.includes(tab) && independent)}
            <div class="field-grid colors">
              {#each colorFields as key}
                <label>{t(key)}<input type="color" value={palette[key]} on:input={e=>setColor(key,e.currentTarget.value)} /></label>
              {/each}
              {#each extraColors[tab] || [] as [key, label, fallback]}
                <label>{t(label)}<input type="color" value={section[key] || palette[fallback]} on:input={e=>setColor(key,e.currentTarget.value)} /></label>
              {/each}
            </div>
            <label>{t('background opacity')} <output>{Math.round(palette.surfaceOpacity*100)}%</output>
              <input type="range" min=".15" max="1" step=".01" value={palette.surfaceOpacity} on:input={e=>setColor('surfaceOpacity',e.currentTarget.valueAsNumber)} />
            </label>
          {/if}
          {#if layoutName}
            <label>{t('position')}<select value={draft.layout[layoutName]} on:change={e=>{change('layout',layoutName,e.currentTarget.value);demo++}}>
              {#each layoutOptions[layoutName] as pos}<option value={pos}>{positionLabel(t,pos)}</option>{/each}
            </select></label>
          {/if}
          {#if nativeWidget}<p class="hint">{t(tab + 'Help')}</p>{/if}
          {#if tab === 'context' || tab === 'menu'}
            {@const key = tab === 'context' ? 'context' : 'list'}
            <label>{t('model')}<select value={draft.menus[key]} on:change={e=>change('menus',key,e.currentTarget.value)}>
              <option value="cards">{t('cards')}</option><option value="compact">{t('compact')}</option>
            </select></label>
          {/if}
          {#if tab === 'notify'}
            <label class="check"><input type="checkbox" checked={draft.notifications.timer} on:change={e=>{change('notifications','timer',e.currentTarget.checked);demo++}} /> {t('durationTimer')}</label>
            <label>{t('testType')}<select bind:value={tone} on:change={()=>demo++}><option value="success">{t('success')}</option><option value="info">{t('info')}</option><option value="warning">{t('warning')}</option><option value="error">{t('error')}</option></select></label>
          {:else if tab === 'progress'}
            <label>{t('format')}<select value={draft.progress.style} on:change={e=>change('progress','style',e.currentTarget.value)}><option value="script">{t('script')}</option><option value="bar">{t('bar')}</option><option value="circle">{t('circle')}</option></select></label>
            {#if draft.progress.style==='script'}<label>{t('previewFormat')}<select bind:value={demoProgress} on:change={()=>demo++}><option value="bar">{t('bar')}</option><option value="circle">{t('circle')}</option></select></label>{/if}
            {#each [['width','bar width',240,960],['height','bar height',4,40],['diameter','circle diameter',70,260]] as [key,label,min,max]}
              <label>{t(String(label))} <output>{draft.progress[key]} px</output><input type="range" {min} {max} value={draft.progress[key]} on:input={e=>change('progress',String(key),e.currentTarget.valueAsNumber)} /></label>
            {/each}
            <div class="field-grid">
              {#each [['percent','percentage'],['label','action name'],['cancelHint','cancel hint'],['decoration','decoration'],['continuous','continuous bar']] as [key,label]}
                <label class="check"><input type="checkbox" checked={draft.progress[key]} on:change={e=>change('progress',key,e.currentTarget.checked)} /> {t(label)}</label>
              {/each}
            </div>
          {:else if tab === 'radial'}
            <label>{t('model')}<select value={draft.radial.model} on:change={e=>change('radial','model',e.currentTarget.value)}>
              <option value="wheel">{t('wheel')}</option><option value="arc">{t('arc')}</option><option value="orbit">{t('orbit')}</option><option value="classic">{t('classic')}</option>
            </select></label>
            {#if draft.radial.model === 'arc'}
              <label>{t('position')} <input value={positionLabel(t,'bottom-center')} disabled /></label>
            {:else}
              <label>{t('position')}<select value={draft.radial.position} on:change={e=>change('radial','position',e.currentTarget.value)}>
                {#each ['center','top','bottom','left','right'] as pos}<option value={pos}>{positionLabel(t,pos)}</option>{/each}
              </select></label>
            {/if}
            <label>{t('size')} <output>{draft.radial.size} px</output><input type="range" min="300" max="720" step="5" value={draft.radial.size} on:input={e=>change('radial','size',e.currentTarget.valueAsNumber)} /></label>
            <label class="check"><input type="checkbox" checked={draft.radial.labels} on:change={e=>change('radial','labels',e.currentTarget.checked)} /> {t('radialLabels')}</label>
            {#if draft.radial.model === 'orbit'}
              <label class="check"><input type="checkbox" checked={draft.radial.ring !== false} on:change={e=>change('radial','ring',e.currentTarget.checked)} /> {t('outerRing')}</label>
            {/if}
            <label class="check"><input type="checkbox" checked={draft.radial.effects} on:change={e=>change('radial','effects',e.currentTarget.checked)} /> {t('effects')}</label>
          {/if}
        {/if}
      </div>

      <div class="preview-area">
        <div class="preview-heading"><h2>{t('preview')}</h2><button type="button" class="quiet" on:click={replay}>{t('replay')}</button></div>
        {#if tab === 'target'}
          <div class="preview-controls">
            <label class="check"><input type="checkbox" bind:checked={aiming} /> {t('aiming')}</label>
            <label>{t('preview distance')} <output>{distance} m</output><input type="range" min="1" max="25" step="1" bind:value={distance} /></label>
          </div>
        {:else if tab === 'interact' && draft.interact.perspectiveEnabled}
          <div class="preview-controls">
            <label>{t('camera angle')} <output>{yaw}°</output><input type="range" min="-90" max="90" step="1" bind:value={yaw} /></label>
          </div>
        {/if}
        <div class="stage" use:previewTheme={{ ...draft, palette }}
          style:--studio-perspective-smoothing={draft.interact.perspectiveSmoothing + 'ms'}>
          {#if tab==='radial' && draft.radial.model !== 'classic'}
            {#key demo}<RadialLayouts data={radialPreview} visual={draft.radial} labels={{ title: t('radial'), previous: t('previousPage'), next: t('nextPage'), back: t('back'), close: t('close') }} preview choose={previewSelect} back={previewBack} />{/key}
          {:else if tab==='progress'}
            {#key demo}<ProgressBar data={{label:t('preparing'),duration:7000,style:demoProgress,position:progressPosition,canCancel:true,cancelLabel:t('cancel') + ' · Backspace'}} visual={draft.progress} preview />{/key}
          {:else if tab==='notify'}
            {#key demo}<NotifyStack position={draft.layout.notify} items={[{__renderId:'example',title:t('notify'),description:t('completed'),type:tone,duration:12000,showDuration:draft.notifications.timer}]} />{/key}
          {:else if tab === 'target'}
            {#key demo}<TargetEye data={targetPreview} eyeIcon={draft.target.eyeIcon} visual={draft.target} preview />{/key}
          {:else if tab === 'interact'}
            {#if draft.interact.showUI}
              <WorldInteract data={interactPreview} visual={draft.interact} preview />
            {:else}<p class="preview-empty">{t('hidden')}</p>{/if}
          {:else if tab === 'bubble'}
            {#key demo}<BubbleNotify items={[{id:'studio',title:t('bubble'),text:t('nearbyMessage'),icon:'chat-square',x:42,y:62}]} preview />{/key}
          {:else if nativeWidget}
            <div class="preview-theme" style={componentTheme(draft.palette,section)}>
              {#key demo}
                {#if tab === 'input'}
                  <InputDialog preview position={draft.layout.inputDialog} labels={{close:t('close'),cancel:t('cancel'),confirm:t('confirmAction')}}
                    data={{title:nativeNames.input, rows:[{index:1,label:t('name'),type:'input',placeholder:t('name')}]}} />
                {:else if tab === 'alert'}
                  <AlertDialog preview position={draft.layout.alertDialog}
                    data={{title:nativeNames.alert,content:t('nearbyMessage'),labels:{cancel:t('cancel'),confirm:t('confirmAction')}}} />
                {:else if tab === 'metadata'}
                  <div class="metadata-preview" class:on-left={draft.layout.metadata === 'left'}>
                    <div class="metadata-source" style={componentTheme(draft.palette,draft.components?.context)}>
                      <BootstrapIcon name="backpack" /> {t('inventory')}
                    </div>
                    <MetadataPanel items={[{label:t('name'),value:t('inventory')},{label:t('action'),value:t('inspect')}]} />
                  </div>
                {:else if tab === 'textui'}
                  <TextUI preview data={{text:'[E] ' + t('interactAction'),icon:'hand-index',position:draft.layout.showTextUI}} />
                {:else}
                  <SkillCheck preview data={{label:nativeNames.skill,position:draft.layout.skillCheck,keys:['e']}} />
                {/if}
              {/key}
            </div>
          {:else}
            <div class="mock" class:list={tab==='menu' ? draft.menus.list==='compact' : tab==='context' && draft.menus.context==='compact'} class:classic={tab==='radial'}
              class:left={draft.layout[layoutName]==='left'}>
              <strong>{t(tab==='general' ? 'menu' : tab)}</strong>
              {#each examples.slice(0,4) as item,index}
                <button class:chosen={focused===index} type="button" on:mouseenter={()=>focused=index} on:focus={()=>focused=index} on:click={()=>focused=index}>
                  <BootstrapIcon name={item.icon}/><span>{item.label}{#if tab==='context'}<small>{t('openOptions')}</small>{/if}</span>
                </button>
              {/each}
            </div>
          {/if}
        </div>
      </div>
    </div>
    <footer>
      <button class="quiet" type="button" disabled={busy} on:click={reset}>{t('restore')}</button>
      <p role="status">{message}</p>
      <button class="quiet" type="button" disabled={busy} on:click={close}>{t('discard')}</button>
      <button class="save" type="button" disabled={busy} on:click={save}>{busy?t('saving'):t('save')}</button>
    </footer>
  </section>
</div>

<style>
  .overlay{position:fixed;inset:0;display:grid;place-items:center;background:#080a10a8;pointer-events:auto;z-index:20000}
  .studio{--editor-accent:var(--fb-orange);display:flex;flex-direction:column;width:min(1000px,94vw);max-height:90vh;background:#11141b;color:#f3f5f9;border:1px solid #353b48;border-radius:15px;box-shadow:0 24px 80px #000b;font:14px var(--fb-font-body);overflow:hidden}
  .heading{display:flex;gap:12px;align-items:center;padding:17px 21px;border-bottom:1px solid #2a2f39}
  .heading h1{font-size:21px;margin:0;flex:1}.mark{display:grid;place-items:center;width:36px;height:36px;background:var(--fb-orange-subtle);color:var(--editor-accent);border-radius:9px;font-size:18px}
  button{cursor:pointer;font:inherit;color:inherit}.quiet{background:#191e28;border:1px solid #353b48;border-radius:7px;padding:7px 10px}.quiet:hover,nav button:hover{border-color:var(--editor-accent)}
  kbd{font-size:10px;margin-left:5px;color:#aab2c2}
  nav{display:flex;gap:6px;flex-wrap:wrap;padding:9px 14px;border-bottom:1px solid #2a2f39;overflow:auto}
  nav button{white-space:nowrap;padding:7px 10px;border:1px solid transparent;color:#c4ccdb;background:transparent;border-radius:6px}
  nav button.active{border-color:var(--editor-accent);background:var(--fb-orange-subtle);color:#fff}
  .desk{display:grid;grid-template-columns:minmax(245px,.82fr) 1.18fr;min-height:0;overflow:auto}
  .fields,.preview-area{padding:17px;min-width:0}.fields{border-right:1px solid #2a2f39;max-height:63vh;overflow:auto}
  label{display:block;margin:0 0 13px;font-size:12px;color:#d9e0ee}
  label output{float:right;color:#aab2c2}
  select,input:not([type=checkbox]){display:block;width:100%;box-sizing:border-box;margin-top:5px;border:1px solid #3a4150;background:#181d27;border-radius:6px;color:#fff;padding:6px;font:inherit}
  input[type=color]{height:29px;padding:2px}input[type=range]{accent-color:var(--editor-accent);padding:0}
  .check{display:flex;align-items:center;gap:7px;min-height:24px}.check input{accent-color:var(--editor-accent)}
  .field-grid{display:grid;grid-template-columns:1fr 1fr;gap:0 12px}
  .preview-heading{display:flex;align-items:center;justify-content:space-between;margin-bottom:10px}.preview-heading h2{margin:0;font-size:14px}
  .stage{position:relative;isolation:isolate;contain:layout paint;container-type:size;overflow:hidden;height:clamp(220px,48vh,470px);border:1px solid #353b48;border-radius:10px;background:linear-gradient(#ffffff0a 1px,transparent 1px),linear-gradient(90deg,#ffffff0a 1px,transparent 1px),radial-gradient(ellipse at 65% 35%,#233044,#0e1118);background-size:24px 24px,24px 24px,100% 100%}
  .mock{position:absolute;top:14%;right:9%;width:min(70%,285px);display:grid;gap:6px;color:var(--fb-text)}
  .mock.left{left:9%;right:auto}.mock>strong,.mock button{background:var(--fb-nui-surface);border:1px solid var(--fb-border);border-radius:8px;padding:9px;text-align:left}
  .mock button{display:flex;align-items:center;gap:8px}.mock button.chosen{border-color:var(--fb-orange);box-shadow:inset 3px 0 var(--fb-orange)}
  .mock button :global(svg){color:var(--fb-orange)}.mock small{display:block;color:var(--fb-text-grey);margin-top:3px}
  .mock.list{gap:2px}.mock.list>strong,.mock.list button{border-radius:2px}.mock.list button.chosen{background:color-mix(in srgb,var(--fb-orange) 25%,var(--fb-nui-surface))}
  .mock.classic{width:160px;right:15%}.mock.classic button:nth-child(3),.mock.classic button:nth-child(4){transform:translateX(16px)}
  footer{display:flex;align-items:center;gap:10px;padding:13px 17px;border-top:1px solid #2a2f39}
  footer p{margin:0;flex:1;font-size:12px;color:#c5cfdf}.save{background:var(--editor-accent);color:#15100e;border:0;border-radius:7px;padding:8px 14px;font-weight:700}
  button:disabled{opacity:.55;cursor:default}
  @media(max-width:680px){.desk{grid-template-columns:1fr}.fields{max-height:34vh}.stage{height:250px}.preview-area,.fields{padding:10px}}
  .hint,.preview-empty{color:#aab2c2;font-size:12px;line-height:1.5}
  .preview-empty{position:absolute;inset:0;display:grid;place-items:center;margin:0}
  .preview-controls{display:flex;align-items:center;gap:16px}.preview-controls label{flex:1}
  .api-label{color:#aab2c2}
  .preview-theme{display:contents}
  .metadata-preview{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;gap:10px}
  .metadata-preview.on-left{flex-direction:row-reverse}
  .metadata-source{display:flex;align-items:center;gap:7px;width:min(40%,180px);padding:12px;
    color:var(--fb-text);background:var(--fb-nui-surface);border:1px solid var(--fb-orange-border);border-radius:var(--fb-radius-md)}
  .metadata-source :global(svg){color:var(--fb-orange)}
</style>
