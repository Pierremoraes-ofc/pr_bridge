<script lang="ts">
  import { onMount } from 'svelte'
  import { onNuiMessage, fetchNui, isEnvBrowser } from './nui/bridge'
  import { applyVisualConfig, componentTheme } from './lib/theme'
  import VisualStudio from './modules/VisualStudio.svelte'
  import ContextMenu from './modules/ContextMenu.svelte'
  import ListMenu from './modules/ListMenu.svelte'
  import AlertDialog from './modules/AlertDialog.svelte'
  import InputDialog from './modules/InputDialog.svelte'
  import NotifyStack from './modules/NotifyStack.svelte'
  import TextUI from './modules/TextUI.svelte'
  import ProgressBar from './modules/ProgressBar.svelte'
  import RadialMenu from './modules/RadialMenu.svelte'
  import TargetEye from './modules/TargetEye.svelte'
  import WorldInteract from './modules/WorldInteract.svelte'
  import SkillCheck from './modules/SkillCheck.svelte'
  import BubbleNotify from './modules/BubbleNotify.svelte'
  import GizmoHud from './modules/GizmoHud.svelte'

  let context: any = null
  let menu: any = null
  let alert: any = null
  let input: any = null
  let textui: any = null
  let notifies: any[] = []
  let progress: any = null
  let radial: any = null
  let target: any = { visible: false, groups: [], zones: [], markers: [] }
  let interact: any = { entries: [] }
  let skillcheck: any = null
  let bubbles: any[] = []
  let gizmo: any = null
  let visualConfig: any = {}
  let notifySequence = 0
  let studio: any = null
  $: themedNotifies = visualConfig?.notifications?.timer === false
    ? notifies.map(item => ({ ...item, showDuration:false })) : notifies

  async function closeStudio() {
    await fetchNui('studio:close')
  }

  function pushNotify(data: any) {
    notifySequence += 1
    notifies = [...notifies, { ...(data || {}), __renderId: `notify:${notifySequence}` }]
  }

  function removeNotify(renderId: string) {
    notifies = notifies.filter((n) => n.__renderId !== renderId)
  }

  function reportTextUIDebug(stage: string, data?: any) {
    if (!data?.debug) return
    void fetchNui('debug:textui', {
      stage,
      text: data.text,
      position: data.position,
      keys: data && typeof data === 'object' ? Object.keys(data) : [],
    })
  }

  function showTextUI(data: any) {
    reportTextUIDebug('message', data)
    textui = data
  }

  function hideTextUI() {
    reportTextUIDebug('hide', textui)
    textui = null
  }

  function applyTheme(data?: any) {
    visualConfig = data || {}
    applyVisualConfig(data)
  }

  onMount(() => {
    applyTheme()

    const unsubscribers = [
      onNuiMessage('theme:apply', applyTheme),
      onNuiMessage('studio:open', data => { studio = data; context = null; menu = null }),
      onNuiMessage('studio:close', () => { studio = null }),
      onNuiMessage('context:open', (data) => { menu = null; context = data }),
      onNuiMessage('context:close', () => (context = null)),
      onNuiMessage('menu:open', (data) => { context = null; menu = data }),
      onNuiMessage('menu:close', () => (menu = null)),
      onNuiMessage('alert:open', (data) => (alert = data)),
      onNuiMessage('alert:close', () => (alert = null)),
      onNuiMessage('input:open', (data) => (input = data)),
      onNuiMessage('input:close', () => (input = null)),
      onNuiMessage('notify:push', pushNotify),
      onNuiMessage('textui:show', showTextUI),
      onNuiMessage('textui:hide', hideTextUI),
      onNuiMessage('progress:show', (data) => (progress = data)),
      onNuiMessage('progress:hide', () => (progress = null)),
      onNuiMessage('radial:open', (data) => (radial = data)),
      onNuiMessage('radial:close', () => (radial = null)),
      onNuiMessage('target:visible', (data) => {
        target = { ...target, visible: data?.state === true }
        if (!data?.state) target = { visible: false, groups: [], zones: [], markers: [] }
      }),
      onNuiMessage('target:set', (data) => {
        target = { ...target, visible: true, groups: data?.groups || [], zones: data?.zones || [] }
      }),
      onNuiMessage('target:markers', (data) => {
        target = { ...target, markers: Array.isArray(data?.markers) ? data.markers : [] }
      }),
      onNuiMessage('target:left', () => {
        target = { ...target, groups: [], zones: [] }
      }),
      onNuiMessage('interact:set', (data) => (interact = { entries: Array.isArray(data?.entries) ? data.entries : [], key: String(data?.key || 'E'), tiltY: Number(data?.tiltY || 0) })),
      onNuiMessage('interact:clear', () => (interact = { entries: [] })),
      onNuiMessage('skillcheck:open', (data) => (skillcheck = data)),
      onNuiMessage('skillcheck:close', () => (skillcheck = null)),
      onNuiMessage('bubble:sync', (data) => (bubbles = Array.isArray(data?.items) ? data.items : [])),
      onNuiMessage('gizmo:update', (data) => (gizmo = data)),
      onNuiMessage('gizmo:close', () => (gizmo = null)),
    ]

    window.parent.postMessage({ action: 'ui:frame-ready' }, '*')
    void fetchNui('ui:ready')

    const onKey = (e: KeyboardEvent) => {
      if (studio) { if (e.key === 'Escape') void closeStudio(); return }
      if (menu && !input && !alert) return
      if (e.key !== 'Escape') return

      if (input) {
        if (input.options?.allowCancel === false) return
        fetchNui('input:close', { __resource: input.__resource })
        return
      }
      if (alert) {
        fetchNui('alert:close', { __resource: alert.__resource })
        return
      }
      if (context) {
        if (context.hasParent) {
          fetchNui('context:back', { __resource: context.__resource })
        } else if (context.canClose !== false) {
          fetchNui('context:close', { __resource: context.__resource })
        }
      }
    }

    window.addEventListener('keydown', onKey)
    unsubscribers.push(() => window.removeEventListener('keydown', onKey))

    if (isEnvBrowser()) {
      ;(window as any).__prUiDebug = {
        openStudio: (data: any) => { studio = data },
        openNotify: () => {
          pushNotify({ id: Date.now(), title: 'Forgebox UI', description: 'Notificacao Svelte ativa.', type: 'success', duration: 5000 })
        },
        openTextUI: () => (textui = { text: '[E] Interagir com o veiculo', position: 'right-center' }),
        closeTextUI: () => (textui = null),
      }
    }

    return () => unsubscribers.forEach((off) => off())
  })
</script>

<div class="pr-root">
  {#if context}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.context)}><ContextMenu data={context} {visualConfig} />
  </div>{/if}
  {#if menu}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.menu)}>{#key menu}<ListMenu data={{
    ...menu, position: menu.positionExplicit === false ? 'top-' + (visualConfig?.layout?.registerMenu || 'left') : menu.position,
    visualStyle: visualConfig?.menus?.list,
  }} blocked={!!(input || alert || skillcheck || studio)} />{/key}</div>{/if}
  {#if alert}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.alert)}><AlertDialog data={alert} /></div>{/if}
  {#if input}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.input)}><InputDialog data={input} /></div>{/if}
  <div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.notify)}><NotifyStack items={themedNotifies} position={visualConfig?.layout?.notify || 'top-right'} on:remove={(event) => removeNotify(event.detail)} /></div>
  {#if textui}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.textui)}><TextUI data={textui} /></div>{/if}
  {#if progress}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.progress)}>{#key progress}
    <ProgressBar data={{...progress,position:progress.position || visualConfig?.layout?.progressBar}} visual={visualConfig.progress || {}} />
  {/key}</div>{/if}
  {#if radial && !studio}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.radial)}>
    <RadialMenu data={radial} visual={visualConfig.radial || {}} />
  </div>{/if}
  {#if studio}<VisualStudio data={studio} close={closeStudio} />{/if}
  <TargetEye data={target} eyeIcon={visualConfig?.target?.eyeIcon || 'fa-solid fa-eye'} visual={visualConfig?.target || {}} />
  <WorldInteract data={interact} visual={visualConfig?.interact || {}} />
  {#if skillcheck}<div class="scope" style={componentTheme(visualConfig.palette,visualConfig.components?.skill)}><SkillCheck data={skillcheck} /></div>{/if}
  <BubbleNotify items={bubbles} />
  {#if gizmo}<GizmoHud data={gizmo} />{/if}
</div>

<style>
  .scope { display: contents; }

  .pr-root {
    position: relative;
    width: 100%;
    height: 100%;
    pointer-events: none;
    background: transparent !important;
  }

  .pr-root :global(.pr-interactive) {
    pointer-events: auto;
  }
</style>
